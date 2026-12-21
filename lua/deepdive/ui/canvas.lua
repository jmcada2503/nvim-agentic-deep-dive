--- Canvas: what a view renders to (lines, highlight marks, per-line meta). Pure; the painter
--- applies it to a buffer.
local M = {}

---@class deepdive.Mark
---@field row integer 0-based
---@field col integer 0-based byte column
---@field end_col integer exclusive
---@field hl string

---@class deepdive.Canvas
---@field lines string[]
---@field marks deepdive.Mark[]
---@field meta table<integer, table> per 1-based line number
local Canvas = {}
Canvas.__index = Canvas

---@return deepdive.Canvas
function M.new()
  return setmetatable({ lines = {}, marks = {}, meta = {} }, Canvas)
end

--- Appends a line made of `{ text, hl? }` segments.
---@param segments { [1]: string, [2]: string? }[]
---@param meta? table
function Canvas:line(segments, meta)
  local row = #self.lines
  local parts, col = {}, 0
  for _, seg in ipairs(segments) do
    local text, hl = seg[1], seg[2]
    if hl and #text > 0 then
      self.marks[#self.marks + 1] = { row = row, col = col, end_col = col + #text, hl = hl }
    end
    parts[#parts + 1] = text
    col = col + #text
  end
  self.lines[row + 1] = table.concat(parts)
  self.meta[row + 1] = meta
end

function Canvas:blank()
  self:line({})
end

return M
