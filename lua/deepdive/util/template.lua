--- `{{placeholder}}` templates with optional `---` front matter (flat `key: value` lines).
local M = {}

--- Replaces every `{{name}}`; a placeholder without a value is a bug, so it errors.
---@param s string
---@param vars table<string, any>
---@return string
function M.render(s, vars)
  return (
    s:gsub('{{%s*([%w_]+)%s*}}', function(name)
      local v = vars[name]
      if v == nil then
        error('template: missing value for {{' .. name .. '}}', 2)
      end
      return tostring(v)
    end)
  )
end

---@param s string
---@return table<string, string> meta
---@return string body
function M.front_matter(s)
  local head, body = s:match('^%-%-%-\n(.-)\n%-%-%-\n(.*)$')
  if not head then
    return {}, s
  end
  local meta = {}
  for line in head:gmatch('[^\n]+') do
    local k, v = line:match('^%s*([%w_]+)%s*:%s*(.-)%s*$')
    if k then
      meta[k] = v
    end
  end
  return meta, body
end

return M
