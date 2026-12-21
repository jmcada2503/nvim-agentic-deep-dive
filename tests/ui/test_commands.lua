local eq = MiniTest.expect.equality

local child = MiniTest.new_child_neovim()

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
      child.restart({ '-u', 'scripts/minimal_init.lua', '--noplugin' })
      child.cmd('runtime plugin/deepdive.lua')
      child.lua([[
        local dir = vim.fn.tempname()
        require('deepdive').setup({ store_dir = dir, log_file = dir .. '/deepdive.log' })
        vim.fn.mkdir(dir .. '/place-an-order-abcd', 'p')
      ]])
    end,
    post_once = child.stop,
  },
})

T['completes subcommands'] = function()
  eq(child.lua_get([[vim.fn.getcompletion('DeepDive ', 'cmdline')]]), { 'log', 'new', 'open' })
end

T['completes stored dive ids for open'] = function()
  eq(
    child.lua_get([[vim.fn.getcompletion('DeepDive open pl', 'cmdline')]]),
    { 'place-an-order-abcd' }
  )
end

T['an unknown subcommand is reported as an error'] = function()
  child.lua([[
    _G.notes = {}
    vim.notify = function(msg, level) table.insert(_G.notes, { msg, level }) end
  ]])
  child.cmd('DeepDive nope')
  eq(child.lua_get('_G.notes[1][2]'), vim.log.levels.ERROR)
end

T['invalid setup options are reported, not thrown'] = function()
  child.lua([[
    _G.notes = {}
    vim.notify = function(msg, level) table.insert(_G.notes, { msg, level }) end
    require('deepdive').setup({ panel = { width = 'wide' } })
  ]])
  eq(child.lua_get([[_G.notes[1][1]:find('panel.width', 1, true) ~= nil]]), true)
end

return T
