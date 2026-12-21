--- A `spawn` port that serves runs recorded with DEEPDIVE_RECORD, in run order. The real adapter
--- still parses the lines, so replay tests exercise the whole pipeline without the agent.
local json = require('deepdive.util.json')
local spawn = require('deepdive.infra.spawn')

local M = {}

local function read(path)
  local f = io.open(path, 'r')
  if not f then
    return nil
  end
  local text = f:read('*a')
  f:close()
  return text
end

--- The parts of argv that identify the kind of run: the binary name and the flags. Flag values
--- (schema, model) may change without re-recording.
local function signature(argv)
  local sig = { vim.fs.basename(argv[1]) }
  for i = 2, #argv do
    if argv[i]:sub(1, 1) == '-' then
      sig[#sig + 1] = argv[i]
    end
  end
  return table.concat(sig, ' ')
end

---@param dir string
---@return deepdive.Spawn
function M.new(dir)
  local n = 0
  return function(cmd, cb)
    n = n + 1
    local jsonl, meta_path = spawn.record_paths(dir, n)
    local meta_text = read(meta_path)
    if not meta_text then
      error(('replay: no recorded run %d in %s'):format(n, dir))
    end
    local meta = assert(json.decode(meta_text))
    local want, got = signature(meta.argv), signature(cmd.argv)
    if want ~= got then
      error(
        ('replay: run %d diverges from the recording\n  recorded: %s\n  actual:   %s'):format(
          n,
          want,
          got
        )
      )
    end
    local lines = vim.split(read(jsonl) or '', '\n', { trimempty = true })
    vim.schedule(function()
      for _, l in ipairs(lines) do
        cb.on_line(l)
      end
      cb.on_exit(meta.exit_code, meta.signal or 0, '')
    end)
    return { kill = function() end }
  end
end

return M
