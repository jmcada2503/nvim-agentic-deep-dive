--- Public API. Optional: the plugin works with zero config.
local M = {}

--- Configures Deep dive. Invalid options are reported and the previous setup stays.
---@param opts? table see `deepdive.config`
function M.setup(opts)
  local rt, e = require('deepdive.runtime').setup(opts)
  if not rt then
    vim.notify(
      e and e.msg or 'deepdive: invalid setup',
      vim.log.levels.ERROR,
      { title = 'Deep dive' }
    )
  end
end

return M
