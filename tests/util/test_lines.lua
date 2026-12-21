local lines = require('deepdive.util.lines')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

T['joins chunks into complete lines'] = function()
  local got = {}
  local buf = lines.new(function(l)
    got[#got + 1] = l
  end)
  buf:push('ab')
  buf:push('c\nde')
  buf:push('f\n\ng')
  eq(got, { 'abc', 'def' })
  buf:flush()
  eq(got, { 'abc', 'def', 'g' })
end

T['strips carriage returns'] = function()
  local got = {}
  local buf = lines.new(function(l)
    got[#got + 1] = l
  end)
  buf:push('x\r\n')
  eq(got, { 'x' })
end

return T
