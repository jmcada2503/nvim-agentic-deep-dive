if vim.g.loaded_deepdive then
  return
end
vim.g.loaded_deepdive = true

if vim.fn.has('nvim-0.10') == 0 then
  vim.notify('Deep dive needs Neovim >= 0.10', vim.log.levels.ERROR)
  return
end

vim.api.nvim_create_user_command('DeepDive', function(o)
  require('deepdive.ui.commands').run(o)
end, {
  nargs = '*',
  range = true,
  bang = true,
  desc = 'Deep dive: toggle the panel, or new | open {id} | log',
  complete = function(arglead, cmdline)
    return require('deepdive.ui.commands').complete(arglead, cmdline)
  end,
})

vim.keymap.set('n', '<Plug>(DeepDive)', function()
  require('deepdive.runtime').run('toggle')
end, { desc = 'Deep dive: toggle the panel' })
