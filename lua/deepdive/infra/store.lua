--- Repository for Deep dives on disk: `<root>/<dive-id>/{dive.json, graph.json}`.
local json = require('deepdive.util.json')

local M = {}

---@class deepdive.Store
---@field private fs table the fs port
---@field private root string
local Store = {}
Store.__index = Store

---@param fs table the fs port (read, write_atomic, exists)
---@param root string usually stdpath('data')/deepdive
---@return deepdive.Store
function M.new(fs, root)
  return setmetatable({ fs = fs, root = root }, Store)
end

---@param id string
---@return string
function Store:dir(id)
  return self.root .. '/' .. id
end

---@param meta deepdive.DiveMeta
---@return true|nil, deepdive.Err|nil
function Store:save_meta(meta)
  return self.fs.write_atomic(self:dir(meta.id) .. '/dive.json', json.encode(meta))
end

---@param id string
---@param graph table Graph:to_data()
---@return true|nil, deepdive.Err|nil
function Store:save_graph(id, graph)
  return self.fs.write_atomic(self:dir(id) .. '/graph.json', json.encode(graph))
end

---@param id string
---@return { meta: deepdive.DiveMeta, graph: table|nil }|nil
---@return deepdive.Err|nil
function Store:load(id)
  local text, e = self.fs.read(self:dir(id) .. '/dive.json')
  if not text then
    return nil, e
  end
  local meta, pe = json.decode(text)
  if not meta then
    return nil, pe
  end
  local graph
  local gpath = self:dir(id) .. '/graph.json'
  if self.fs.exists(gpath) then
    local gtext, ge = self.fs.read(gpath)
    if not gtext then
      return nil, ge
    end
    local decoded, gpe = json.decode(gtext)
    if not decoded then
      return nil, gpe
    end
    graph = decoded
  end
  return { meta = meta, graph = graph }
end

return M
