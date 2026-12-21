local manager = require('deepdive.app.manager')
local enums = require('deepdive.core.enums')
local H = require('tests.helpers.ctx')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

local ARGS = {
  description = 'Place an order',
  repo = { id = 'orders-service', path = '/work/orders-service' },
}

T['start_dive creates, binds and starts a dive'] = function()
  local m = manager.new(H.new())
  local bound = {}
  m.bus:on('dive_bound', function(d)
    bound[#bound + 1] = d:id()
  end)
  local d = m:start_dive(ARGS)
  eq(m:bound(), d)
  eq(bound, { d:id() })
  eq(d:phase(), enums.phase.building)
  H.wait(function()
    return d:phase() == enums.phase.done
  end)
  eq(d:phase(), enums.phase.done)
end

T['open loads a stored dive once and binds it'] = function()
  local ctx = H.new()
  local first = manager.new(ctx):start_dive(ARGS)
  H.wait(function()
    return first:phase() == enums.phase.done
  end)
  local m = manager.new(ctx)
  local d = assert(m:open(first:id()))
  eq(m:bound(), d)
  eq(m:open(first:id()), d)
end

T['open of an unknown dive returns an error and keeps the binding'] = function()
  local m = manager.new(H.new())
  local d, e = m:open('nope')
  eq(d, nil)
  eq(e.kind, 'io')
  eq(m:bound(), nil)
end

return T
