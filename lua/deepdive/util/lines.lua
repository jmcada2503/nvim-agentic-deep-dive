--- Turns stream chunks into complete lines (process output arrives in arbitrary chunks).
local M = {}

---@class deepdive.LineBuffer
---@field private rest string
---@field private on_line fun(line: string)
local LineBuffer = {}
LineBuffer.__index = LineBuffer

---@param on_line fun(line: string) called for every non-empty line
---@return deepdive.LineBuffer
function M.new(on_line)
  return setmetatable({ rest = '', on_line = on_line }, LineBuffer)
end

---@private
function LineBuffer:emit(line)
  line = line:gsub('\r$', '')
  if line ~= '' then
    self.on_line(line)
  end
end

---@param chunk string
function LineBuffer:push(chunk)
  local data = self.rest .. chunk
  local start = 1
  while true do
    local nl = data:find('\n', start, true)
    if not nl then
      break
    end
    self:emit(data:sub(start, nl - 1))
    start = nl + 1
  end
  self.rest = data:sub(start)
end

--- Emits the trailing partial line, if any.
function LineBuffer:flush()
  local rest = self.rest
  self.rest = ''
  self:emit(rest)
end

return M
