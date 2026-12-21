--- Minimal in-process event bus (observer). Subscriptions return a handle with `off()`.
local M = {}

---@class deepdive.Bus
---@field private subs table<string, table<integer, fun(payload: any)>>
---@field private next_id integer
---@field private on_error fun(msg: string)
local Bus = {}
Bus.__index = Bus

---@class deepdive.BusHandle
---@field off fun(self: deepdive.BusHandle)

---@param opts? { on_error?: fun(msg: string) }
---@return deepdive.Bus
function M.new(opts)
  opts = opts or {}
  return setmetatable({
    subs = {},
    next_id = 0,
    on_error = opts.on_error or function(msg)
      error(msg, 0)
    end,
  }, Bus)
end

---@param name string
---@param fn fun(payload: any)
---@return deepdive.BusHandle
function Bus:on(name, fn)
  self.next_id = self.next_id + 1
  local id = self.next_id
  self.subs[name] = self.subs[name] or {}
  self.subs[name][id] = fn
  return {
    off = function()
      if self.subs[name] then
        self.subs[name][id] = nil
      end
    end,
  }
end

--- Calls every subscriber of `name` in subscription order. A failing subscriber is reported
--- through `on_error` after the others ran.
---@param name string
---@param payload? any
function Bus:emit(name, payload)
  local subs = self.subs[name]
  if not subs then
    return
  end
  local ids = vim.tbl_keys(subs)
  table.sort(ids)
  local failures = {}
  for _, id in ipairs(ids) do
    local fn = subs[id]
    if fn then
      local ok, e = xpcall(fn, debug.traceback, payload)
      if not ok then
        failures[#failures + 1] = e
      end
    end
  end
  for _, e in ipairs(failures) do
    self.on_error(e)
  end
end

return M
