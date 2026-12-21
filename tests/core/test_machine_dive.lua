local machine = require('deepdive.core.machine.dive')
local enums = require('deepdive.core.enums')
local fixtures = require('tests.helpers.fixtures')
local eq = MiniTest.expect.equality

local E, FX, P = enums.event, enums.effect, enums.phase

local T = MiniTest.new_set()

local function types(effects)
  return vim.tbl_map(function(e)
    return e.type
  end, effects)
end

T['start persists and spawns the builder run'] = function()
  local s, fx = machine.step(machine.new(), { type = E.start })
  eq(s.phase, P.building)
  eq(types(fx), { FX.persist, FX.spawn_run })
  eq(fx[2].role, enums.role.builder)
end

T['a valid stage output applies the stage and finishes'] = function()
  local s = machine.step(machine.new(), { type = E.start })
  local out = fixtures.stage_output()
  local s2, fx = machine.step(s, { type = E.run_done, output = out })
  eq(s2.phase, P.done)
  eq(types(fx), { FX.apply_stage, FX.persist })
  eq(fx[1].output, out)
end

T['an invalid stage output fails the dive with schema errors'] = function()
  local s = machine.step(machine.new(), { type = E.start })
  local out = fixtures.stage_output()
  out.steps = nil
  local s2, fx = machine.step(s, { type = E.run_done, output = out })
  eq(s2.phase, P.failed)
  eq(s2.error.kind, 'schema')
  eq(s2.error.data.errors[1].path, '$.steps')
  eq(types(fx), { FX.persist, FX.notify })
end

T['a failed run fails the dive with the run error'] = function()
  local s = machine.step(machine.new(), { type = E.start })
  local s2, fx = machine.step(s, {
    type = E.run_failed,
    err = { kind = 'agent', msg = 'not logged in' },
  })
  eq(s2.phase, P.failed)
  eq(s2.error.msg, 'not logged in')
  eq(types(fx), { FX.persist, FX.notify })
  eq(fx[2].level, 'warn')
end

T['events that do not apply in the current phase change nothing'] = function()
  local s0 = machine.new()
  local s1, fx = machine.step(s0, { type = E.run_done, output = {} })
  eq(s1, s0)
  eq(fx, {})
end

T['step never mutates the given state'] = function()
  local s0 = machine.new()
  local copy = vim.deepcopy(s0)
  machine.step(s0, { type = E.start })
  eq(s0, copy)
end

return T
