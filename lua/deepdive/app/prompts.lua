--- Loads the shipped `prompts/*.md` templates and renders them.
local template = require('deepdive.util.template')

local M = {}

local PROMPTS_DIR = vim.fs.dirname(vim.fs.dirname(debug.getinfo(1, 'S').source:sub(2)))
  .. '/prompts'

---@param fs table the fs port
---@param name string e.g. 'builder'
---@param vars table<string, any>
---@return { text: string, version: string }|nil
---@return deepdive.Err|nil
function M.render(fs, name, vars)
  local raw, e = fs.read(PROMPTS_DIR .. '/' .. name .. '.md')
  if not raw then
    return nil, e
  end
  local meta, body = template.front_matter(raw)
  return { text = template.render(body, vars), version = meta.version or '0' }
end

return M
