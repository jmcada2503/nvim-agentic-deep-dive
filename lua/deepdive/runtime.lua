--- The running plugin: config, ctx, manager, actions and panel, built once (lazily, so the
--- plugin works without setup()).
local config = require('deepdive.config')
local context = require('deepdive.context')

local M = {}

---@class deepdive.Runtime
---@field ctx deepdive.Ctx
---@field manager deepdive.Manager
---@field actions deepdive.Actions
---@field panel deepdive.Panel

---@type deepdive.Runtime|nil
local current

---@param opts? table user options
---@return deepdive.Runtime|nil
---@return deepdive.Err|nil
function M.setup(opts)
  local cfg, e = config.resolve(opts)
  if not cfg then
    return nil, e
  end
  if current then
    current.panel:close()
  end
  require('deepdive.ui.hl').setup()
  local ctx = context.build(cfg)
  local rt = {
    ctx = ctx,
    manager = require('deepdive.app.manager').new(ctx),
    actions = require('deepdive.ui.actions').registry(),
  }
  rt.panel = require('deepdive.ui.panel').new(rt)
  current = rt
  return rt
end

---@return deepdive.Runtime
function M.get()
  return current or assert(M.setup({}))
end

--- Runs the action `id` behind the one UI guard.
---@param id string
---@param args? table command args
function M.run(id, args)
  local rt = M.get()
  local action = assert(rt.actions:get(id), 'unknown action ' .. id)
  require('deepdive.ui.guard').wrap(action.run, rt.ctx)({ rt = rt, panel = rt.panel, args = args })
end

return M
