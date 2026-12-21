local dive = require('deepdive.app.dive')
local enums = require('deepdive.core.enums')
local spawn = require('deepdive.infra.spawn')
local fixtures = require('tests.helpers.fixtures')
local H = require('tests.helpers.ctx')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

local REPO = { id = 'orders-service', path = '/work/orders-service' }

local function new_dive(ctx, over)
  return dive.create(
    ctx,
    vim.tbl_extend('force', {
      description = 'Place an order',
      entry_point = { path = 'src/routes/orders.ts', start_line = 8, end_line = 15 },
      repo = REPO,
    }, over or {})
  )
end

T['create builds the dive identity without running anything'] = function()
  local ctx = H.new()
  local d = new_dive(ctx)
  eq(d:id(), 'place-an-order-aaaa')
  eq(d:phase(), enums.phase.new)
  eq(d:meta().repos, { REPO })
  eq(d:meta().created_at, 1700000000)
  eq(d:graph(), nil)
end

T['start runs the builder and ends done with the graph stored'] = function()
  local ctx = H.new()
  local d = new_dive(ctx)
  local phases, graph_changes = {}, 0
  d.bus:on(enums.dive_event.phase_changed, function(p)
    phases[#phases + 1] = p
  end)
  d.bus:on(enums.dive_event.graph_changed, function()
    graph_changes = graph_changes + 1
  end)
  d:start()
  H.wait(function()
    return d:phase() == enums.phase.done
  end)
  eq(phases, { 'building', 'done' })
  eq(graph_changes, 1)
  eq(#d:graph().steps, 5)
  local stored = ctx.store:load(d:id())
  eq(stored.meta.machine.phase, 'done')
  eq(#stored.graph.steps, 5)
end

T['the builder prompt carries the Feature description and Entry point'] = function()
  local seen
  local ctx = H.new({
    spawn = function(cmd, cb)
      seen = cmd
      return require('deepdive.infra.replay').new(fixtures.runs .. '/walking_skeleton')(cmd, cb)
    end,
  })
  new_dive(ctx):start()
  eq(seen.stdin:find('Place an order', 1, true) ~= nil, true)
  eq(seen.stdin:find('src/routes/orders.ts:8-15', 1, true) ~= nil, true)
  eq(seen.cwd, REPO.path)
end

T['a failed agent run fails the dive and warns once'] = function()
  local dir = fixtures.tempdir()
  local rec = spawn.recording(dir, spawn.run)
  local done = false
  rec({
    argv = {
      'sh',
      '-c',
      [[echo '{"type":"result","subtype":"success","is_error":true,"result":"Please run /login"}']],
    },
    stdin = '',
  }, {
    on_line = function() end,
    on_exit = function()
      done = true
    end,
  })
  H.wait(function()
    return done
  end)
  -- Point the recorded argv at what the claude adapter builds, so the replay accepts it.
  local meta = vim.json.decode(table.concat(vim.fn.readfile(dir .. '/0001.meta.json'), '\n'))
  meta.argv = vim.json.decode(
    table.concat(vim.fn.readfile(fixtures.runs .. '/walking_skeleton/0001.meta.json'), '\n')
  ).argv
  vim.fn.writefile({ vim.json.encode(meta) }, dir .. '/0001.meta.json')

  local ctx, notes = H.new({ runs = dir })
  local d = new_dive(ctx)
  d:start()
  H.wait(function()
    return d:phase() == enums.phase.failed
  end)
  eq(d:meta().machine.error.data.reason, 'auth')
  eq(#notes, 1)
  eq(notes[1].level, vim.log.levels.WARN)
  eq(ctx.store:load(d:id()).meta.machine.phase, 'failed')
end

T['load restores a stored dive with its graph'] = function()
  local ctx = H.new()
  local d = new_dive(ctx)
  d:start()
  H.wait(function()
    return d:phase() == enums.phase.done
  end)
  local again = assert(dive.load(ctx, d:id()))
  eq(again:phase(), enums.phase.done)
  eq(#again:graph().steps, 5)
end

return T
