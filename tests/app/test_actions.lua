local actions = require('deepdive.app.actions')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

local function registry()
  local r = actions.new()
  r:define({ id = 'jump', desc = 'Open the Step in the editor', keys = { graph = { '<CR>', 'g' } } })
  r:define({ id = 'close', desc = 'Close the panel', keys = { graph = { 'q' } } })
  r:define({ id = 'hidden', desc = 'Not available', keys = { graph = { 'x' } } })
  return r
end

T['keymaps lists key, action and description per context'] = function()
  eq(registry():keymaps('graph'), {
    { key = '<CR>', id = 'jump', desc = 'Open the Step in the editor' },
    { key = 'g', id = 'jump', desc = 'Open the Step in the editor' },
    { key = 'q', id = 'close', desc = 'Close the panel' },
    { key = 'x', id = 'hidden', desc = 'Not available' },
  })
end

T['user overrides replace keys, and false disables an action'] = function()
  local maps = registry():keymaps('graph', { jump = { graph = { 'o' } }, hidden = false })
  eq(
    vim.tbl_map(function(m)
      return m.key .. '=' .. m.id
    end, maps),
    { 'o=jump', 'q=close' }
  )
end

T['defining the same id twice is a bug'] = function()
  local r = registry()
  MiniTest.expect.error(function()
    r:define({ id = 'jump', desc = 'again', keys = {} })
  end, 'jump')
end

T['contexts without keys are empty'] = function()
  eq(registry():keymaps('prompt'), {})
end

T['commands maps command names to the actions declaring one'] = function()
  local r = registry()
  r:define({ id = 'toggle', desc = 'Toggle', keys = {}, command = '' })
  r:define({ id = 'new', desc = 'New', keys = {}, command = 'new' })
  local cmds = r:commands()
  eq(vim.tbl_keys(cmds), vim.tbl_keys({ [''] = 1, new = 1 }))
  eq(cmds.new.id, 'new')
end

return T
