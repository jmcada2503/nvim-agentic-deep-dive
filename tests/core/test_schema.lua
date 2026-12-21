local schema = require('deepdive.core.schema')
local fixtures = require('tests.helpers.fixtures')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

local function paths(errs)
  return vim.tbl_map(function(e)
    return e.path
  end, errs or {})
end

T['check'] = MiniTest.new_set()

T['check']['accepts a valid stage output'] = function()
  local ok, errs = schema.check(schema.stage, fixtures.stage_output())
  eq(errs, nil)
  eq(ok, true)
end

T['check']['reports a missing required field with its path'] = function()
  local out = fixtures.stage_output()
  out.steps[2].title = nil
  local ok, errs = schema.check(schema.stage, out)
  eq(ok, false)
  eq(paths(errs), { '$.steps[2].title' })
end

T['check']['reports wrong types, enums and extra properties'] = function()
  local out = fixtures.stage_output()
  out.steps[1].kind = 'loop'
  out.steps[1].anchor.start_line = 'one'
  out.edges[1].extra = true
  local _, errs = schema.check(schema.stage, out)
  table.sort(errs, function(a, b)
    return a.path < b.path
  end)
  eq(paths(errs), { '$.edges[1].extra', '$.steps[1].anchor.start_line', '$.steps[1].kind' })
end

T['check']['integer rejects fractions'] = function()
  local ok = schema.check({ type = 'integer' }, 1.5)
  eq(ok, false)
end

T['check']['a non-object top level is an error, not a crash'] = function()
  local ok, errs = schema.check(schema.stage, 'nope')
  eq(ok, false)
  eq(paths(errs), { '$' })
end

T['to_json'] = MiniTest.new_set()

T['to_json']['serialises a schema Claude can use'] = function()
  local decoded = vim.json.decode(schema.to_json(schema.stage))
  eq(decoded.type, 'object')
  eq(decoded.additionalProperties, false)
  eq(vim.tbl_contains(decoded.required, 'steps'), true)
end

return T
