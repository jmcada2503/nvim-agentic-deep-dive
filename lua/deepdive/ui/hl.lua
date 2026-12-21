--- Every highlight group, linked to standard groups so colorschemes apply. Nothing else calls
--- nvim_set_hl.
local M = {}

M.group = {
  title = 'DeepDiveTitle',
  muted = 'DeepDiveMuted',
  icon = 'DeepDiveIcon',
  number = 'DeepDiveNumber',
  group = 'DeepDiveGroup',
  shape = 'DeepDiveShape',
  ok = 'DeepDiveOk',
  running = 'DeepDiveRunning',
  error = 'DeepDiveError',
}

local LINKS = {
  DeepDiveTitle = 'Title',
  DeepDiveMuted = 'Comment',
  DeepDiveIcon = 'Special',
  DeepDiveNumber = 'Number',
  DeepDiveGroup = 'Type',
  DeepDiveShape = 'Identifier',
  DeepDiveOk = 'DiagnosticOk',
  DeepDiveRunning = 'DiagnosticWarn',
  DeepDiveError = 'DiagnosticError',
}

function M.setup()
  for name, link in pairs(LINKS) do
    vim.api.nvim_set_hl(0, name, { link = link, default = true })
  end
end

return M
