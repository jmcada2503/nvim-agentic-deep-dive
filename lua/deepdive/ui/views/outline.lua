--- Walking-skeleton view of the root Flow graph: Steps in flow order with their data in and out.
--- Pure: (view model) -> Canvas.
local canvas = require('deepdive.ui.canvas')
local hl = require('deepdive.ui.hl').group
local icons = require('deepdive.ui.icons')

local M = {}

local PHASE_HL = { new = hl.muted, building = hl.running, done = hl.ok, failed = hl.error }
local PHASE_TEXT =
  { new = 'not started', building = 'building…', done = 'done', failed = 'failed' }

---@class deepdive.OutlineView
---@field name string
---@field phase string
---@field error? { msg: string }
---@field graph? deepdive.Graph

local function edge_label(e)
  return e.when and ('%s [%s]'):format(e.shape, e.when) or e.shape
end

local function shapes(edges)
  if #edges == 0 then
    return icons.none
  end
  local seen, out = {}, {}
  for _, e in ipairs(edges) do
    local label = edge_label(e)
    if not seen[label] then
      seen[label] = true
      out[#out + 1] = label
    end
  end
  return table.concat(out, ', ')
end

---@param c deepdive.Canvas
---@param v deepdive.OutlineView
local function header(c, v)
  c:line({ { v.name, hl.title } })
  local status = PHASE_TEXT[v.phase] or v.phase
  if v.phase == 'failed' and v.error then
    status = status .. ': ' .. v.error.msg
  end
  c:line({ { (icons.phase[v.phase] or '?') .. ' ' .. status, PHASE_HL[v.phase] } })
  c:blank()
end

---@param v deepdive.OutlineView
---@return deepdive.Canvas
function M.render(v)
  local c = canvas.new()
  header(c, v)
  if not v.graph then
    return c
  end
  local width = #tostring(#v.graph.steps)
  for i, step in ipairs(v.graph:flow_order()) do
    local meta = { step = step.id }
    c:line({
      { (' %' .. width .. 'd '):format(i), hl.number },
      { (icons.kind[step.kind] or '?') .. ' ', hl.icon },
      { step.title },
      { '  ' .. step.group, hl.group },
    }, meta)
    local pad = string.rep(' ', width + 4)
    if step.condition then
      c:line({ { pad .. 'if ', hl.muted }, { step.condition } }, meta)
    end
    c:line({
      { pad .. 'in ', hl.muted },
      { shapes(v.graph:incoming(step.id)), hl.shape },
      { '  ·  out ', hl.muted },
      { shapes(v.graph:outgoing(step.id)), hl.shape },
    }, meta)
  end
  return c
end

return M
