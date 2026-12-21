--- The `spawn` port: runs a command, streams stdout lines, reports exit. Callbacks always run on
--- the main loop, so callers may touch state and UI directly.
local lines = require('deepdive.util.lines')
local json = require('deepdive.util.json')

local M = {}

---@class deepdive.SpawnCallbacks
---@field on_line fun(line: string)
---@field on_exit fun(code: integer, signal: integer, stderr: string)

---@class deepdive.SpawnHandle
---@field kill fun(signal?: string)

---@alias deepdive.Spawn fun(cmd: deepdive.Command, cb: deepdive.SpawnCallbacks): deepdive.SpawnHandle

--- Real implementation over `vim.system`.
---@type deepdive.Spawn
function M.run(cmd, cb)
  local buf = lines.new(function(l)
    vim.schedule(function()
      cb.on_line(l)
    end)
  end)
  local ok, proc = pcall(vim.system, cmd.argv, {
    cwd = cmd.cwd,
    env = cmd.env,
    clear_env = cmd.clear_env,
    stdin = cmd.stdin,
    text = true,
    stdout = function(_, data)
      if data then
        buf:push(data)
      else
        buf:flush()
      end
    end,
  }, function(out)
    vim.schedule(function()
      cb.on_exit(out.code, out.signal, out.stderr or '')
    end)
  end)
  if not ok then -- e.g. binary not found
    vim.schedule(function()
      cb.on_exit(127, 0, tostring(proc))
    end)
    return { kill = function() end }
  end
  return {
    kill = function(signal)
      proc:kill(signal or 'sigterm')
    end,
  }
end

---@param dir string
---@param n integer
---@return string jsonl, string meta
function M.record_paths(dir, n)
  local base = ('%s/%04d'):format(dir, n)
  return base .. '.jsonl', base .. '.meta.json'
end

local function write(path, text)
  local f = assert(io.open(path, 'w'))
  f:write(text)
  f:close()
end

--- Wraps `inner`, saving each run's stdout lines and argv to `dir` (DEEPDIVE_RECORD format):
--- `NNNN.jsonl` (raw lines) and `NNNN.meta.json` (argv, exit code), numbered in run order.
---@param dir string
---@param inner deepdive.Spawn
---@return deepdive.Spawn
function M.recording(dir, inner)
  vim.fn.mkdir(dir, 'p')
  local n = 0
  return function(cmd, cb)
    n = n + 1
    local id, captured = n, {}
    return inner(cmd, {
      on_line = function(l)
        captured[#captured + 1] = l
        cb.on_line(l)
      end,
      on_exit = function(code, signal, stderr)
        local jsonl, meta = M.record_paths(dir, id)
        write(jsonl, #captured > 0 and (table.concat(captured, '\n') .. '\n') or '')
        write(meta, json.encode({ argv = cmd.argv, exit_code = code, signal = signal }))
        cb.on_exit(code, signal, stderr)
      end,
    })
  end
end

return M
