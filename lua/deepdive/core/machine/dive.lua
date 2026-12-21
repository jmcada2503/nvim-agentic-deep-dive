--- The Deep dive state machine (ADR 0003): `step(state, event) -> new_state, effects`.
--- Walking skeleton: one builder stage, schema-checked, no Critic yet.
local enums = require('deepdive.core.enums')
local schema = require('deepdive.core.schema')
local err = require('deepdive.util.err')

local E, FX, P = enums.event, enums.effect, enums.phase

local M = {}

---@class deepdive.DiveState
---@field phase string one of enums.phase
---@field error? deepdive.Err

---@return deepdive.DiveState
function M.new()
  return { phase = P.new }
end

local function with(state, changes)
  return vim.tbl_extend('force', vim.deepcopy(state), changes)
end

local function failed(state, error)
  return with(state, { phase = P.failed, error = error }),
    {
      { type = FX.persist },
      { type = FX.notify, level = 'warn', msg = 'Deep dive failed: ' .. error.msg },
    }
end

local handlers = {
  [P.new] = {
    [E.start] = function(state)
      return with(state, { phase = P.building }),
        {
          { type = FX.persist },
          { type = FX.spawn_run, role = enums.role.builder },
        }
    end,
  },
  [P.building] = {
    [E.run_done] = function(state, ev)
      local ok, errs = schema.check(schema.stage, ev.output)
      if not ok then
        return failed(
          state,
          err.new(err.kind.schema, 'the agent output does not match the schema', { errors = errs })
        )
      end
      return with(state, { phase = P.done }),
        {
          { type = FX.apply_stage, output = ev.output },
          { type = FX.persist },
        }
    end,
    [E.run_failed] = function(state, ev)
      return failed(state, ev.err)
    end,
  },
}

--- Pure transition. Events that do not apply in the current phase return the same state and no
--- effects.
---@param state deepdive.DiveState
---@param event { type: string }
---@return deepdive.DiveState
---@return table[] effects
function M.step(state, event)
  local handler = (handlers[state.phase] or {})[event.type]
  if not handler then
    return state, {}
  end
  return handler(state, event)
end

return M
