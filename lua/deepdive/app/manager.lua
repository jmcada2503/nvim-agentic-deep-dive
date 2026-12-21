--- Keeps the loaded Deep dives and which one the panel is bound to. Emits `dive_bound` on its
--- global bus.
local bus = require('deepdive.util.bus')
local dive = require('deepdive.app.dive')

local M = {}

---@class deepdive.Manager
---@field bus deepdive.Bus global events: dive_bound
---@field private ctx deepdive.Ctx
---@field private dives table<string, deepdive.Dive>
---@field private _bound deepdive.Dive|nil
local Manager = {}
Manager.__index = Manager

---@param ctx deepdive.Ctx
---@return deepdive.Manager
function M.new(ctx)
  return setmetatable({
    ctx = ctx,
    dives = {},
    bus = bus.new({
      on_error = function(msg)
        ctx.log.error('manager subscriber failed: %s', msg)
      end,
    }),
  }, Manager)
end

---@return deepdive.Dive|nil
function Manager:bound()
  return self._bound
end

---@private
function Manager:bind(d)
  self.dives[d:id()] = d
  self._bound = d
  self.bus:emit('dive_bound', d)
end

--- Creates a dive, binds the panel to it and starts it.
---@param args { description: string, entry_point?: deepdive.EntryPoint, repo: deepdive.Repo }
---@return deepdive.Dive
function Manager:start_dive(args)
  local d = dive.create(self.ctx, args)
  self:bind(d)
  d:start()
  return d
end

--- Loads a stored dive (once) and binds the panel to it.
---@param id string
---@return deepdive.Dive|nil
---@return deepdive.Err|nil
function Manager:open(id)
  local d = self.dives[id] ---@type deepdive.Dive|nil
  if not d then
    local e
    d, e = dive.load(self.ctx, id)
    if not d then
      return nil, e
    end
  end
  self:bind(d)
  return d
end

return M
