local log = require('deepdive.util.log')
local fixtures = require('tests.helpers.fixtures')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

T['writes entries at or above the level, with time and level'] = function()
  local path = fixtures.tempdir() .. '/sub/deepdive.log'
  local l = log.new(path, 'warn', function()
    return 0
  end)
  l.info('hidden %d', 1)
  l.warn('shown %d', 2)
  l.error('also %s', 'shown')
  eq(vim.fn.readfile(path), {
    '1970-01-01T00:00:00Z [warn] shown 2',
    '1970-01-01T00:00:00Z [error] also shown',
  })
end

return T
