-- End to end in a child nvim: launcher -> replayed agent run -> store -> panel -> jump.
local fixtures = require('tests.helpers.fixtures')
local eq = MiniTest.expect.equality

local child = MiniTest.new_child_neovim()

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
      child.restart({ '-u', 'scripts/minimal_init.lua', '--noplugin' })
      child.cmd('runtime plugin/deepdive.lua')
      child.lua([[
        _G.panel_win = function()
          for _, w in ipairs(vim.api.nvim_list_wins()) do
            if vim.bo[vim.api.nvim_win_get_buf(w)].filetype == 'deepdive' then
              return w
            end
          end
        end
        _G.panel_lines = function()
          local w = _G.panel_win()
          return w and vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(w), 0, -1, false) or {}
        end
        _G.panel_has = function(text)
          return vim.wait(5000, function()
            return table.concat(_G.panel_lines(), '\n'):find(text, 1, true) ~= nil
          end, 20)
        end
      ]])
    end,
    post_once = child.stop,
  },
})

local STORE

local function start_dive()
  STORE = fixtures.tempdir()
  child.lua(
    [[
    local repo, store, runs = ...
    vim.env.DEEPDIVE_REPLAY = runs
    require('deepdive').setup({ store_dir = store, log_file = store .. '/deepdive.log' })
    vim.ui.input = function(_, cb) cb('Place an order') end
    vim.cmd.cd(repo)
    vim.cmd.edit('src/routes/orders.ts')
    vim.api.nvim_win_set_cursor(0, { 9, 0 })
    vim.cmd('DeepDive new')
  ]],
    { fixtures.repo_copy('orders-service'), STORE, fixtures.runs .. '/walking_skeleton' }
  )
  eq(child.lua_get([[_G.panel_has('Fail the order')]]), true)
end

T[':DeepDive new opens a right-side panel that shows the built graph'] = function()
  start_dive()
  local lines = child.lua_get('_G.panel_lines()')
  eq(lines[1], 'Place an order')
  eq(lines[2]:find('done', 1, true) ~= nil, true)
  eq(child.lua_get('vim.api.nvim_win_get_position(_G.panel_win())[2] > 0'), true)
  eq(child.lua_get('vim.api.nvim_win_get_width(_G.panel_win())'), 60)
end

T['the cursor line becomes the Entry point of the stored dive'] = function()
  start_dive()
  local id = child.lua_get([[vim.fn.readdir(...)[1] ]], { STORE })
  local meta =
    vim.json.decode(table.concat(vim.fn.readfile(STORE .. '/' .. id .. '/dive.json'), '\n'))
  eq(meta.entry_point, { path = 'src/routes/orders.ts', start_line = 9, end_line = 9 })
  eq(meta.repos[1].id, 'orders-service')
end

T['enter on a Step opens its Anchor in the editor'] = function()
  start_dive()
  child.lua([[
    vim.api.nvim_set_current_win(_G.panel_win())
    for i, l in ipairs(_G.panel_lines()) do
      if l:find('Create the pending order', 1, true) then
        vim.api.nvim_win_set_cursor(0, { i, 0 })
      end
    end
  ]])
  child.type_keys('<CR>')
  eq(child.lua_get('vim.bo.filetype ~= "deepdive"'), true)
  eq(vim.endswith(child.lua_get('vim.api.nvim_buf_get_name(0)'), 'src/orders/placeOrder.ts'), true)
  eq(child.lua_get('vim.api.nvim_win_get_cursor(0)[1]'), 23)
  eq(child.lua_get('_G.panel_win() ~= nil'), true)
end

T['q closes the panel and :DeepDive reopens the bound dive'] = function()
  start_dive()
  child.lua('vim.api.nvim_set_current_win(_G.panel_win())')
  child.type_keys('q')
  eq(child.lua_get('_G.panel_win()'), vim.NIL)
  child.cmd('DeepDive')
  eq(child.lua_get([[_G.panel_has('Fail the order')]]), true)
end

return T
