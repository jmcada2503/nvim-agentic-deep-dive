--- Options: defaults merged with the user's, validated once into a frozen-by-convention table.
local err = require('deepdive.util.err')

local M = {}

M.log_levels = { 'debug', 'info', 'warn', 'error' }

---@class deepdive.Config
---@field agent { binary: string, model?: string }
---@field store_dir string
---@field log_file string
---@field log_level 'debug'|'info'|'warn'|'error'
---@field panel { width: integer }

---@return deepdive.Config
function M.defaults()
  return {
    agent = { binary = 'claude' },
    store_dir = vim.fn.stdpath('data') .. '/deepdive',
    log_file = vim.fn.stdpath('log') .. '/deepdive.log',
    log_level = 'warn',
    panel = { width = 60 },
  }
end

--- Expected type per option; a table nests, a list is an enum, a `?` suffix is optional.
local SPEC = {
  agent = { binary = 'string', model = 'string?' },
  store_dir = 'string',
  log_file = 'string',
  log_level = M.log_levels,
  panel = { width = 'number' },
}

local function validate(spec, value, path)
  if vim.islist(spec) then
    if not vim.tbl_contains(spec, value) then
      return ('%s must be one of %s'):format(path, table.concat(spec, ', '))
    end
    return nil
  end
  if type(spec) == 'string' then
    local want, optional = spec:gsub('%?$', '')
    if value == nil and optional > 0 then
      return nil
    end
    if type(value) ~= want then
      return ('%s must be a %s, got %s'):format(path, want, type(value))
    end
    return nil
  end
  if type(value) ~= 'table' then
    return ('%s must be a table'):format(path)
  end
  for key, v in pairs(value) do
    if spec[key] == nil then
      return ('unknown option %s'):format(path == '' and key or (path .. '.' .. key))
    end
    local problem = validate(spec[key], v, path == '' and key or (path .. '.' .. key))
    if problem then
      return problem
    end
  end
  return nil
end

--- Merges `opts` over the defaults and validates the result.
---@param opts? table
---@return deepdive.Config|nil
---@return deepdive.Err|nil
function M.resolve(opts)
  local cfg = vim.tbl_deep_extend('force', M.defaults(), opts or {})
  local problem = validate(SPEC, cfg, '')
  if problem then
    return nil, err.new(err.kind.config, 'deepdive: ' .. problem)
  end
  return cfg
end

return M
