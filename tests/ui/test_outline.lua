local outline = require('deepdive.ui.views.outline')
local graph = require('deepdive.core.graph')
local fixtures = require('tests.helpers.fixtures')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

local function view(over)
  return vim.tbl_extend('force', {
    name = 'Place an order',
    phase = 'done',
    graph = graph.new(fixtures.stage_output()),
  }, over or {})
end

local function find(c, text)
  for i, l in ipairs(c.lines) do
    if l:find(text, 1, true) then
      return i, l
    end
  end
end

T['shows the dive name and phase'] = function()
  local c = outline.render(view({ graph = nil, phase = 'building' }))
  eq(c.lines[1]:find('Place an order', 1, true) ~= nil, true)
  eq(find(c, 'building') ~= nil, true)
end

T['a failed dive shows its error'] = function()
  local c =
    outline.render(view({ graph = nil, phase = 'failed', error = { msg = 'not logged in' } }))
  eq(find(c, 'not logged in') ~= nil, true)
end

T['lists steps in flow order with number, kind icon, title and group'] = function()
  local c = outline.render(view())
  local i1 = find(c, 'Validate the order request')
  local i5 = find(c, 'Fail the order')
  eq(i1 < i5, true)
  local _, line = find(c, 'Charge approved?')
  eq(line:find('3', 1, true) ~= nil, true)
  eq(line:find(require('deepdive.ui.icons').kind.decision, 1, true) ~= nil, true)
  eq(line:find('orders-service', 1, true) ~= nil, true)
end

T['each step line carries the step id in meta, and shows its data in and out'] = function()
  local c = outline.render(view())
  local i = find(c, 'Create the pending order')
  eq(c.meta[i], { step = 'create-pending-order' })
  local _, io_line = find(c, 'in PlaceOrderInput')
  eq(io_line:find('out Order', 1, true) ~= nil, true)
end

T['a decision step shows its condition and branch labels'] = function()
  local c = outline.render(view())
  eq(find(c, 'charge.status === "approved"') ~= nil, true)
  eq(find(c, 'ChargeResult [approved]') ~= nil, true)
end

return T
