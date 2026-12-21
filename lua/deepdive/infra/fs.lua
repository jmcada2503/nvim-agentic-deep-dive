--- The `fs` port: whole-file reads and crash-safe (temp + rename) writes.
local err = require('deepdive.util.err')

local M = {}

---@param path string
---@return string|nil text
---@return deepdive.Err|nil
function M.read(path)
  local f, e = io.open(path, 'r')
  if not f then
    return nil, err.new(err.kind.io, 'cannot read ' .. path .. ': ' .. tostring(e))
  end
  local text = f:read('*a')
  f:close()
  return text
end

---@param path string
---@return boolean
function M.exists(path)
  return vim.uv.fs_stat(path) ~= nil
end

--- Writes `text` to a temp file next to `path`, then renames it over `path`.
---@param path string
---@param text string
---@return true|nil
---@return deepdive.Err|nil
function M.write_atomic(path, text)
  local dir = vim.fs.dirname(path)
  if vim.fn.mkdir(dir, 'p') == 0 and not M.exists(dir) then
    return nil, err.new(err.kind.io, 'cannot create ' .. dir)
  end
  local tmp = ('%s.tmp.%d'):format(path, vim.uv.os_getpid())
  local f, e = io.open(tmp, 'w')
  if not f then
    return nil, err.new(err.kind.io, 'cannot write ' .. tmp .. ': ' .. tostring(e))
  end
  local ok, we = f:write(text)
  f:close()
  if not ok then
    os.remove(tmp)
    return nil, err.new(err.kind.io, 'cannot write ' .. tmp .. ': ' .. tostring(we))
  end
  local renamed, re = os.rename(tmp, path)
  if not renamed then
    os.remove(tmp)
    return nil, err.new(err.kind.io, 'cannot rename to ' .. path .. ': ' .. tostring(re))
  end
  return true
end

return M
