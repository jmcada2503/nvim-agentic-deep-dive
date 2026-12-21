--- The Action registry (command pattern): every user action once, with its keys per context.
--- Keymaps, help, hint chips, <Plug> maps and overrides are all generated from it.
local M = {}

---@class deepdive.Action
---@field id string
---@field desc string
---@field keys table<string, string[]> default keys per context ('graph', 'pane', 'prompt', ...)
---@field command? string `:DeepDive` subcommand name ('' for the bare command)
---@field complete? fun(rt: table): string[] argument completion for the subcommand
---@field run? fun(ctx: table)
---@field available? fun(ctx: table): boolean

---@class deepdive.Keymap
---@field key string
---@field id string
---@field desc string

---@class deepdive.Actions
---@field private list deepdive.Action[]
---@field private by_id table<string, deepdive.Action>
local Actions = {}
Actions.__index = Actions

---@return deepdive.Actions
function M.new()
  return setmetatable({ list = {}, by_id = {} }, Actions)
end

---@param action deepdive.Action
function Actions:define(action)
  assert(not self.by_id[action.id], 'action defined twice: ' .. action.id)
  self.list[#self.list + 1] = action
  self.by_id[action.id] = action
end

---@param id string
---@return deepdive.Action|nil
function Actions:get(id)
  return self.by_id[id]
end

--- Actions that declare a `:DeepDive` subcommand, by command name.
---@return table<string, deepdive.Action>
function Actions:commands()
  local out = {}
  for _, a in ipairs(self.list) do
    if a.command then
      out[a.command] = a
    end
  end
  return out
end

--- Keymaps of one context in definition order. `overrides[id]` replaces an action's keys
--- (`{ [context] = keys }`) or disables it (`false`).
---@param context string
---@param overrides? table<string, table<string, string[]>|false>
---@return deepdive.Keymap[]
function Actions:keymaps(context, overrides)
  overrides = overrides or {}
  local maps = {}
  for _, a in ipairs(self.list) do
    local over = overrides[a.id]
    if over ~= false then
      local keys = (over and over[context]) or a.keys[context] or {}
      for _, key in ipairs(keys) do
        maps[#maps + 1] = { key = key, id = a.id, desc = a.desc }
      end
    end
  end
  return maps
end

return M
