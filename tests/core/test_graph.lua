local graph = require('deepdive.core.graph')
local fixtures = require('tests.helpers.fixtures')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

local function ids(list)
  return vim.tbl_map(function(s)
    return s.id
  end, list)
end

local function g(steps, edges)
  return graph.new({ steps = steps, edges = edges, shapes = {} })
end

local function step(id)
  return { id = id, title = id, kind = 'action' }
end

T['flow order follows edges from the entry steps'] = function()
  local gr = graph.new(fixtures.stage_output())
  eq(
    ids(gr:flow_order()),
    { 'validate-request', 'create-pending-order', 'charge-approved', 'confirm-order', 'fail-order' }
  )
end

T['flow order is stable under declaration order and survives loops'] = function()
  local gr = g({ step('c'), step('a'), step('b') }, {
    { from = 'a', to = 'b' },
    { from = 'b', to = 'c' },
    { from = 'c', to = 'b' }, -- loop back edge
  })
  eq(ids(gr:flow_order()), { 'a', 'b', 'c' })
end

T['flow order includes disconnected steps in declaration order'] = function()
  local gr = g({ step('x'), step('a'), step('b') }, { { from = 'a', to = 'b' } })
  eq(ids(gr:flow_order()), { 'x', 'a', 'b' })
end

T['incoming and outgoing edges'] = function()
  local gr = graph.new(fixtures.stage_output())
  local out = gr:outgoing('charge-approved')
  eq(#out, 2)
  eq(out[1].to, 'confirm-order')
  eq(gr:incoming('charge-approved')[1].shape, 'Order')
  eq(gr:incoming('validate-request'), {})
end

T['step and shape lookup'] = function()
  local gr = graph.new(fixtures.stage_output())
  eq(gr:step('fail-order').title, 'Fail the order')
  eq(gr:shape('Order').name, 'Order')
  eq(gr:step('nope'), nil)
end

T['to_data round-trips through new'] = function()
  local data = graph.new(fixtures.stage_output()):to_data()
  eq(data.schema_version, 1)
  eq(graph.new(data):to_data(), data)
end

return T
