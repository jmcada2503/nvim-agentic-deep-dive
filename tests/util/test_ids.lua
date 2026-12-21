local ids = require('deepdive.util.ids')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

local function fixed_rand()
  return 0
end

T['dive id is a slug of the description plus a suffix'] = function()
  eq(ids.dive_id('Place an Order!  (checkout)', fixed_rand), 'place-an-order-checkout-aaaa')
end

T['dive id slug is capped at 40 chars'] = function()
  local id = ids.dive_id(string.rep('word ', 20), fixed_rand)
  eq(#id <= 40 + 5, true)
  eq(id:sub(-5), '-aaaa')
end

T['dive id falls back when the description has no letters'] = function()
  eq(ids.dive_id('???', fixed_rand), 'dive-aaaa')
end

return T
