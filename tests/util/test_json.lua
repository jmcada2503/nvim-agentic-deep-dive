local json = require('deepdive.util.json')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

T['encode sorts object keys at every depth'] = function()
  local out = json.encode({ b = 1, a = { d = true, c = 'x' } })
  eq(out, '{\n  "a": {\n    "c": "x",\n    "d": true\n  },\n  "b": 1\n}\n')
end

T['encode keeps array order'] = function()
  eq(json.encode({ 3, 1, 2 }), '[\n  3,\n  1,\n  2\n]\n')
end

T['encode writes empty table as array, empty_dict as object'] = function()
  eq(json.encode({ a = {}, b = vim.empty_dict() }), '{\n  "a": [],\n  "b": {}\n}\n')
end

T['encode escapes strings'] = function()
  eq(json.encode({ s = 'a"b\nc' }), '{\n  "s": "a\\"b\\nc"\n}\n')
end

T['decode round-trips encode'] = function()
  local v = { id = 'x', steps = { { id = 's1', n = 2 } }, empty = vim.empty_dict() }
  eq(json.encode(json.decode(json.encode(v))), json.encode(v))
end

T['decode returns nil, Err on invalid input'] = function()
  local v, err = json.decode('{nope')
  eq(v, nil)
  eq(err.kind, 'parse')
end

return T
