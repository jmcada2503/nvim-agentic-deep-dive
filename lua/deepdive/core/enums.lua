--- Names of events, effects, phases and roles: use these, never bare strings.
local M = {}

local function enum(list)
  local t = {}
  for _, name in ipairs(list) do
    t[name] = name
  end
  return setmetatable(t, {
    __index = function(_, k)
      error('unknown enum value: ' .. tostring(k), 2)
    end,
  })
end

--- Events fed to the dive state machine.
M.event = enum({ 'start', 'run_done', 'run_failed' })

--- Effects the dive state machine asks the runner to execute.
M.effect = enum({ 'persist', 'spawn_run', 'apply_stage', 'notify' })

--- Phases of a Deep dive.
M.phase = enum({ 'new', 'building', 'done', 'failed' })

--- Roles of an Agent run.
M.role = enum({ 'builder' })

--- Domain events emitted on a Dive's bus.
M.dive_event = enum({ 'phase_changed', 'graph_changed' })

return M
