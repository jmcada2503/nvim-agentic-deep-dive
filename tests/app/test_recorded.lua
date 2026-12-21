-- Replays a real recorded Claude run (see CONTRIBUTING.md) and checks structure only.
local dive = require('deepdive.app.dive')
local enums = require('deepdive.core.enums')
local fixtures = require('tests.helpers.fixtures')
local H = require('tests.helpers.ctx')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

local RUNS = fixtures.runs .. '/real_skeleton'

T['a real recorded root stage builds a done dive with existing Anchors'] = function()
  if vim.fn.isdirectory(RUNS) == 0 then
    MiniTest.skip('no real recording yet: ' .. RUNS)
  end
  local repo = fixtures.repo_copy('orders-service')
  local ctx = H.new({ runs = RUNS })
  local d = dive.create(ctx, {
    description = 'Place an order',
    entry_point = { path = 'src/routes/orders.ts', start_line = 9, end_line = 9 },
    repo = { id = 'orders-service', path = repo },
  })
  d:start()
  H.wait(function()
    return d:phase() ~= enums.phase.building
  end)
  eq(d:phase(), enums.phase.done)
  eq(#d:graph().steps > 0, true)
  for _, s in ipairs(d:graph().steps) do
    eq({ s.id, vim.fn.filereadable(repo .. '/' .. s.anchor.path) }, { s.id, 1 })
  end
end

return T
