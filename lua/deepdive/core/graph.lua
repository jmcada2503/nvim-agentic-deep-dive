--- The Flow graph model and its queries. Pure: built from stage output or stored data.
local M = {}

M.SCHEMA_VERSION = 1

---@class deepdive.Graph
---@field steps deepdive.Step[] in declaration order
---@field edges deepdive.FlowEdge[]
---@field shapes deepdive.DataShape[]
---@field package by_id table<string, deepdive.Step>
---@field package shape_by_id table<string, deepdive.DataShape>
---@field package index table<string, integer> declaration index per Step id
local Graph = {}
Graph.__index = Graph

--- Builds a graph from stage output or from `to_data()` output.
---@param data { steps: deepdive.Step[], edges: deepdive.FlowEdge[], shapes: deepdive.DataShape[] }
---@return deepdive.Graph
function M.new(data)
  local self = setmetatable({
    steps = data.steps or {},
    edges = data.edges or {},
    shapes = data.shapes or {},
    by_id = {},
    shape_by_id = {},
    index = {},
  }, Graph)
  self:reindex()
  return self
end

---@package
function Graph:reindex()
  for i, s in ipairs(self.steps) do
    self.by_id[s.id] = s
    self.index[s.id] = i
  end
  for _, sh in ipairs(self.shapes) do
    self.shape_by_id[sh.id] = sh
  end
end

---@param id string
---@return deepdive.Step|nil
function Graph:step(id)
  return self.by_id[id]
end

---@param id string
---@return deepdive.DataShape|nil
function Graph:shape(id)
  return self.shape_by_id[id]
end

---@param id string
---@return deepdive.FlowEdge[]
function Graph:outgoing(id)
  return vim.tbl_filter(function(e)
    return e.from == id
  end, self.edges)
end

---@param id string
---@return deepdive.FlowEdge[]
function Graph:incoming(id)
  return vim.tbl_filter(function(e)
    return e.to == id
  end, self.edges)
end

--- Edges that close a loop (point back to a Step still on the DFS path).
---@private
---@return table<deepdive.FlowEdge, true>
function Graph:back_edges()
  local back, state = {}, {}
  local function visit(id)
    state[id] = 'active'
    for _, e in ipairs(self:outgoing(id)) do
      if state[e.to] == 'active' then
        back[e] = true
      elseif state[e.to] == nil and self.by_id[e.to] then
        visit(e.to)
      end
    end
    state[id] = 'done'
  end
  for _, s in ipairs(self.steps) do
    if #self:incoming(s.id) == 0 and not state[s.id] then
      visit(s.id)
    end
  end
  for _, s in ipairs(self.steps) do
    if not state[s.id] then
      visit(s.id)
    end
  end
  return back
end

--- Steps in flow order: topological over forward edges, ties broken by declaration order.
---@return deepdive.Step[]
function Graph:flow_order()
  local back = self:back_edges()
  local indeg = {}
  for _, s in ipairs(self.steps) do
    indeg[s.id] = 0
  end
  for _, e in ipairs(self.edges) do
    if not back[e] and indeg[e.to] then
      indeg[e.to] = indeg[e.to] + 1
    end
  end
  local order, done = {}, {}
  while #order < #self.steps do
    local next_step
    for _, s in ipairs(self.steps) do
      if not done[s.id] and indeg[s.id] == 0 then
        next_step = s
        break
      end
    end
    if not next_step then -- unreachable cycle remnant: take the earliest declared
      for _, s in ipairs(self.steps) do
        if not done[s.id] then
          next_step = s
          break
        end
      end
    end
    done[next_step.id] = true
    order[#order + 1] = next_step
    for _, e in ipairs(self:outgoing(next_step.id)) do
      if not back[e] and indeg[e.to] then
        indeg[e.to] = indeg[e.to] - 1
      end
    end
  end
  return order
end

--- Plain data for the store (`graph.json`).
---@return table
function Graph:to_data()
  return {
    schema_version = M.SCHEMA_VERSION,
    steps = self.steps,
    edges = self.edges,
    shapes = self.shapes,
  }
end

return M
