local canvas = require('deepdive.ui.canvas')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

T['lines are built from segments with highlight marks in byte columns'] = function()
  local c = canvas.new()
  c:line({ { '◆ ', 'Icon' }, { 'Title', 'Bold' }, { ' plain' } })
  c:line({ { 'second' } }, { step = 'a' })
  eq(c.lines, { '◆ Title plain', 'second' })
  eq(c.marks, {
    { row = 0, col = 0, end_col = #'◆ ', hl = 'Icon' },
    { row = 0, col = #'◆ ', end_col = #'◆ Title', hl = 'Bold' },
  })
  eq(c.meta[2], { step = 'a' })
  eq(c.meta[1], nil)
end

T['blank adds an empty line'] = function()
  local c = canvas.new()
  c:blank()
  eq(c.lines, { '' })
end

return T
