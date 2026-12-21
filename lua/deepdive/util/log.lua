--- File logger. The UI never prints logs; `:DeepDive log` opens the file.
local M = {}

local RANK = { debug = 1, info = 2, warn = 3, error = 4 }

---@class deepdive.Log
---@field debug fun(fmt: string, ...)
---@field info fun(fmt: string, ...)
---@field warn fun(fmt: string, ...)
---@field error fun(fmt: string, ...)
---@field path string

---@param path string
---@param level 'debug'|'info'|'warn'|'error'
---@param now? fun(): integer
---@return deepdive.Log
function M.new(path, level, now)
  now = now or os.time
  ---@type table<string, any>
  local logger = { path = path }
  for name, rank in pairs(RANK) do
    logger[name] = function(fmt, ...)
      if rank < RANK[level] then
        return
      end
      local ok, msg = pcall(string.format, fmt, ...)
      local line = ('%s [%s] %s\n'):format(
        os.date('!%Y-%m-%dT%H:%M:%SZ', now()),
        name,
        ok and msg or fmt
      )
      vim.fn.mkdir(vim.fs.dirname(path), 'p')
      local f = io.open(path, 'a')
      if f then
        f:write(line)
        f:close()
      end
    end
  end
  return logger
end

return M
