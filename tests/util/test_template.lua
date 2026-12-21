local template = require('deepdive.util.template')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

T['fills placeholders'] = function()
  eq(template.render('Hi {{name}}, {{ what }}.', { name = 'Ana', what = 'go' }), 'Hi Ana, go.')
end

T['errors on a missing placeholder value'] = function()
  MiniTest.expect.error(function()
    template.render('{{missing}}', {})
  end, 'missing')
end

T['splits front matter from the body'] = function()
  local meta, body = template.front_matter('---\nversion: 3\nrole: builder\n---\nBody {{x}}\n')
  eq(meta, { version = '3', role = 'builder' })
  eq(body, 'Body {{x}}\n')
end

T['no front matter returns empty meta'] = function()
  local meta, body = template.front_matter('Body')
  eq(meta, {})
  eq(body, 'Body')
end

return T
