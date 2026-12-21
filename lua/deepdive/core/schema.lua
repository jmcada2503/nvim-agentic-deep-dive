--- One source for agent output schemas: serialised for `--json-schema` and checked by our own
--- JSON-Schema subset (type, required, enum, properties, items, additionalProperties).
local M = {}

local function str(desc)
  return { type = 'string', description = desc }
end

local function int(desc)
  return { type = 'integer', description = desc }
end

local function object(properties, required)
  return {
    type = 'object',
    properties = properties,
    required = required,
    additionalProperties = false,
  }
end

local function array(items)
  return { type = 'array', items = items }
end

M.anchor = object({
  repo = str('Repository id the file belongs to.'),
  path = str('File path relative to the repository root.'),
  start_line = int('First line, 1-based.'),
  end_line = int('Last line, inclusive.'),
  symbol = str('Function, class or symbol defined or called in the range.'),
  snippet = str('The first line of the range, verbatim.'),
}, { 'repo', 'path', 'start_line', 'end_line', 'snippet' })

M.step = object({
  id = str('Stable id, unique in the graph (kebab-case).'),
  title = str('Short title, a few words.'),
  summary = str('1-3 plain sentences on what this Step does to the data in this feature.'),
  group = str('Repository or service name.'),
  kind = { type = 'string', enum = { 'action', 'decision', 'boundary' } },
  condition = str('Decision steps only: the condition that chooses the next Step.'),
  anchor = M.anchor,
}, { 'id', 'title', 'summary', 'group', 'kind', 'anchor' })

M.edge = object({
  from = str('Source Step id.'),
  to = str('Target Step id.'),
  shape = str('Id of the Data shape carried, or an inline type.'),
  when = str('Only on edges leaving a Decision step: the branch taken.'),
}, { 'from', 'to', 'shape' })

M.shape = object({
  id = str('Unique id of the Data shape.'),
  name = str('Name as written in the code.'),
  fields = array(object({
    name = str(),
    type = str(),
    note = str(),
  }, { 'name', 'type' })),
  anchor = M.anchor,
}, { 'id', 'name', 'fields' })

--- Output of one stage: the root Flow graph (walking skeleton: no Composite expansion yet).
M.stage = object({
  status = { type = 'string', enum = { 'done' } },
  steps = array(M.step),
  edges = array(M.edge),
  shapes = array(M.shape),
}, { 'status', 'steps', 'edges', 'shapes' })

local TYPE_CHECKS = {
  object = function(v)
    return type(v) == 'table' and (next(v) == nil or not vim.islist(v))
  end,
  array = function(v)
    return type(v) == 'table' and vim.islist(v)
  end,
  string = function(v)
    return type(v) == 'string'
  end,
  integer = function(v)
    return type(v) == 'number' and v == math.floor(v)
  end,
  number = function(v)
    return type(v) == 'number'
  end,
  boolean = function(v)
    return type(v) == 'boolean'
  end,
}

local function check(s, v, path, errs)
  local function fail(msg)
    errs[#errs + 1] = { path = path, msg = msg }
  end
  if s.type and not TYPE_CHECKS[s.type](v) then
    return fail(('expected %s, got %s'):format(s.type, type(v)))
  end
  if s.enum and not vim.tbl_contains(s.enum, v) then
    return fail(('expected one of %s'):format(table.concat(s.enum, ', ')))
  end
  if s.type == 'object' then
    for _, key in ipairs(s.required or {}) do
      if v[key] == nil then
        errs[#errs + 1] = { path = path .. '.' .. key, msg = 'required' }
      end
    end
    for key, value in pairs(v) do
      local sub = s.properties and s.properties[key]
      if sub then
        check(sub, value, path .. '.' .. key, errs)
      elseif s.additionalProperties == false then
        errs[#errs + 1] = { path = path .. '.' .. key, msg = 'unexpected property' }
      end
    end
  elseif s.type == 'array' and s.items then
    for i, item in ipairs(v) do
      check(s.items, item, ('%s[%d]'):format(path, i), errs)
    end
  end
end

---@class deepdive.SchemaError
---@field path string JSONPath-like location, e.g. `$.steps[2].title`
---@field msg string

--- Checks `value` against schema `s`.
---@param s table
---@param value any
---@return boolean ok
---@return deepdive.SchemaError[]|nil errors
function M.check(s, value)
  local errs = {}
  check(s, value, '$', errs)
  if #errs > 0 then
    return false, errs
  end
  return true, nil
end

---@param s table
---@return string
function M.to_json(s)
  return vim.json.encode(s)
end

return M
