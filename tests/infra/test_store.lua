local fs = require('deepdive.infra.fs')
local store = require('deepdive.infra.store')
local fixtures = require('tests.helpers.fixtures')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

T['fs'] = MiniTest.new_set()

T['fs']['write_atomic creates parents and leaves no temp file'] = function()
  local dir = fixtures.tempdir()
  local path = dir .. '/a/b/x.json'
  eq(fs.write_atomic(path, 'hello'), true)
  eq(fs.read(path), 'hello')
  eq(vim.fn.readdir(dir .. '/a/b'), { 'x.json' })
end

T['fs']['read of a missing file returns an io error'] = function()
  local v, e = fs.read(fixtures.tempdir() .. '/missing')
  eq(v, nil)
  eq(e.kind, 'io')
end

T['store'] = MiniTest.new_set()

local function meta(id)
  return {
    schema_version = 1,
    id = id,
    name = 'Place an order',
    feature_description = 'Place an order',
    repos = { { id = 'orders-service', path = '/tmp/orders-service' } },
    machine = { phase = 'done' },
    created_at = 1,
  }
end

T['store']['saves and loads a dive with its graph'] = function()
  local s = store.new(fs, fixtures.tempdir())
  local graph = { schema_version = 1, steps = { { id = 'a' } }, edges = {}, shapes = {} }
  eq(s:save_meta(meta('d1')), true)
  eq(s:save_graph('d1', graph), true)
  local loaded = s:load('d1')
  eq(loaded.meta, meta('d1'))
  eq(loaded.graph, graph)
end

T['store']['a dive without a graph loads with graph = nil'] = function()
  local s = store.new(fs, fixtures.tempdir())
  s:save_meta(meta('d2'))
  eq(s:load('d2').graph, nil)
end

T['store']['loading an unknown dive is an io error'] = function()
  local v, e = store.new(fs, fixtures.tempdir()):load('nope')
  eq(v, nil)
  eq(e.kind, 'io')
end

T['store']['files are stable, human-readable JSON'] = function()
  local root = fixtures.tempdir()
  store.new(fs, root):save_meta(meta('d3'))
  local text = fs.read(root .. '/d3/dive.json')
  eq(text:sub(1, 2), '{\n')
  eq(text:find('"created_at": 1') ~= nil, true)
end

return T
