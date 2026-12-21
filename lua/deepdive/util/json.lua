--- JSON with stable key order and two-space indentation, so stored files diff cleanly.
local err = require('deepdive.util.err')

local M = {}

local empty_dict_mt = getmetatable(vim.empty_dict())

local function is_array(t)
  if next(t) == nil then
    return getmetatable(t) ~= empty_dict_mt
  end
  return vim.islist(t)
end

local function encode(v, indent, out)
  local tv = type(v)
  if tv ~= 'table' then
    out[#out + 1] = vim.json.encode(v)
    return
  end
  local pad = string.rep('  ', indent + 1)
  if is_array(v) then
    if #v == 0 then
      out[#out + 1] = '[]'
      return
    end
    out[#out + 1] = '[\n'
    for i, item in ipairs(v) do
      out[#out + 1] = pad
      encode(item, indent + 1, out)
      out[#out + 1] = i < #v and ',\n' or '\n'
    end
    out[#out + 1] = string.rep('  ', indent) .. ']'
    return
  end
  local keys = vim.tbl_keys(v)
  if #keys == 0 then
    out[#out + 1] = '{}'
    return
  end
  table.sort(keys)
  out[#out + 1] = '{\n'
  for i, k in ipairs(keys) do
    out[#out + 1] = pad .. vim.json.encode(tostring(k)) .. ': '
    encode(v[k], indent + 1, out)
    out[#out + 1] = i < #keys and ',\n' or '\n'
  end
  out[#out + 1] = string.rep('  ', indent) .. '}'
end

--- Encodes `v` as pretty JSON with sorted keys and a trailing newline.
--- An empty table is an array; use `vim.empty_dict()` for an empty object.
---@param v any
---@return string
function M.encode(v)
  local out = {}
  encode(v, 0, out)
  out[#out + 1] = '\n'
  return table.concat(out)
end

--- Decodes JSON; `null` becomes `nil`.
---@param s string
---@return any|nil value
---@return deepdive.Err|nil
function M.decode(s)
  local ok, v = pcall(vim.json.decode, s, { luanil = { object = true, array = true } })
  if not ok then
    return nil, err.new(err.kind.parse, 'invalid JSON: ' .. tostring(v))
  end
  return v
end

return M
