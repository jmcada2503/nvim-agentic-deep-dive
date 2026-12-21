local spawn = require('deepdive.infra.spawn')
local replay = require('deepdive.infra.replay')
local fixtures = require('tests.helpers.fixtures')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

local function sh(script)
  return { argv = { 'sh', '-c', script }, stdin = '', cwd = vim.fn.getcwd() }
end

--- Runs `cmd` through `run` and waits for exit; returns lines, exit code, and whether every
--- callback ran on the main loop.
local function collect(run, cmd)
  local lines, code, fast = {}, nil, false
  run(cmd, {
    on_line = function(l)
      fast = fast or vim.in_fast_event()
      lines[#lines + 1] = l
    end,
    on_exit = function(c)
      fast = fast or vim.in_fast_event()
      code = c
    end,
  })
  vim.wait(5000, function()
    return code ~= nil
  end, 10)
  return lines, code, fast
end

T['spawn delivers lines then exit, on the main loop'] = function()
  local lines, code, fast = collect(spawn.run, sh('printf "a\\nb"; exit 3'))
  eq(lines, { 'a', 'b' })
  eq(code, 3)
  eq(fast, false)
end

T['spawn passes stdin'] = function()
  local cmd = sh('cat')
  cmd.stdin = 'from stdin\n'
  local lines = collect(spawn.run, cmd)
  eq(lines, { 'from stdin' })
end

T['spawn kill stops the process'] = function()
  local signal
  local h = spawn.run(sh('sleep 10'), {
    on_line = function() end,
    on_exit = function(_, sig)
      signal = sig
    end,
  })
  h.kill()
  vim.wait(5000, function()
    return signal ~= nil
  end, 10)
  eq(signal, 15)
end

T['a recording replays the same lines and exit code in order'] = function()
  local dir = fixtures.tempdir()
  local rec = spawn.recording(dir, spawn.run)
  collect(rec, sh('echo one; exit 0'))
  collect(rec, sh('echo two; echo three; exit 2'))
  eq(vim.fn.filereadable(dir .. '/0001.jsonl'), 1)
  eq(vim.fn.filereadable(dir .. '/0002.meta.json'), 1)

  local play = replay.new(dir)
  local l1, c1 = collect(play, sh('echo one; exit 0'))
  local l2, c2 = collect(play, sh('echo two; echo three; exit 2'))
  eq({ l1, c1, l2, c2 }, { { 'one' }, 0, { 'two', 'three' }, 2 })
end

T['replay fails when a run is requested beyond the recording'] = function()
  local dir = fixtures.tempdir()
  collect(spawn.recording(dir, spawn.run), sh('echo one'))
  local play = replay.new(dir)
  collect(play, sh('echo one'))
  MiniTest.expect.error(function()
    play(sh('echo one'), { on_line = function() end, on_exit = function() end })
  end, 'no recorded run 2')
end

T['replay fails when the run order diverges from the recording'] = function()
  local dir = fixtures.tempdir()
  collect(spawn.recording(dir, spawn.run), { argv = { 'sh', '-c', 'echo one' }, stdin = '' })
  MiniTest.expect.error(function()
    replay.new(dir)({ argv = { 'sh', '--other', 'echo one' }, stdin = '' }, {
      on_line = function() end,
      on_exit = function() end,
    })
  end, 'diverges')
end

return T
