local bus = require('deepdive.util.bus')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

T['delivers events to subscribers of that name only'] = function()
  local b = bus.new()
  local got = {}
  b:on('a', function(payload)
    got[#got + 1] = 'a:' .. payload
  end)
  b:on('b', function(payload)
    got[#got + 1] = 'b:' .. payload
  end)
  b:emit('a', 1)
  eq(got, { 'a:1' })
end

T['unsubscribed handle stops delivery'] = function()
  local b = bus.new()
  local n = 0
  local h = b:on('a', function()
    n = n + 1
  end)
  b:emit('a')
  h:off()
  b:emit('a')
  eq(n, 1)
end

T['a failing subscriber does not stop the others'] = function()
  local b = bus.new({ on_error = function() end })
  local n = 0
  b:on('a', function()
    error('boom')
  end)
  b:on('a', function()
    n = n + 1
  end)
  b:emit('a')
  eq(n, 1)
end

return T
