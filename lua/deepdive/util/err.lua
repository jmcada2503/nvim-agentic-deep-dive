--- Typed errors for expected failures. Functions return `nil, Err`; bugs use `error()`.
local M = {}

---@alias deepdive.ErrKind
---| 'parse'    malformed input (JSON, stream line)
---| 'schema'   value does not match a schema
---| 'io'       file system failure
---| 'agent'    the agent run failed (see data.reason)
---| 'config'   invalid user configuration
---| 'input'    invalid user input

---@class deepdive.Err
---@field kind deepdive.ErrKind
---@field msg string
---@field data? table

--- Enum of error kinds, so call sites never use bare strings.
M.kind = {
  parse = 'parse',
  schema = 'schema',
  io = 'io',
  agent = 'agent',
  config = 'config',
  input = 'input',
}

---@param kind deepdive.ErrKind
---@param msg string
---@param data? table
---@return deepdive.Err
function M.new(kind, msg, data)
  assert(M.kind[kind], 'unknown error kind: ' .. tostring(kind))
  return { kind = kind, msg = msg, data = data }
end

return M
