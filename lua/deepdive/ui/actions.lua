--- The plugin's user actions, defined once. Panel keymaps and `:DeepDive` subcommands are both
--- generated from this registry.
local actions = require('deepdive.app.actions')
local launcher = require('deepdive.ui.launcher')

local M = {}

---@class deepdive.UiCtx
---@field rt table runtime: ctx, manager, panel
---@field panel deepdive.Panel
---@field args? { fargs: string[], range: integer, line1: integer, line2: integer, bang: boolean }

local function new_dive(ui)
  local a = ui.args or { range = 0 }
  launcher.run(function(dive_args)
    ui.rt.manager:start_dive(dive_args)
    ui.panel:open()
  end, {
    range = a.range > 0 and { a.line1, a.line2 } or nil,
    with_entry = not a.bang,
  })
end

---@return deepdive.Actions
function M.registry()
  local r = actions.new()
  r:define({
    id = 'toggle',
    desc = 'Toggle the panel (or start a dive when none is open)',
    keys = {},
    command = '',
    run = function(ui)
      if ui.rt.manager:bound() then
        ui.panel:toggle()
      else
        new_dive(ui)
      end
    end,
  })
  r:define({
    id = 'new',
    desc = 'Start a Deep dive (the cursor line or range is the Entry point; ! for none)',
    keys = {},
    command = 'new',
    run = new_dive,
  })
  r:define({
    id = 'open',
    desc = 'Open a stored Deep dive by id',
    keys = {},
    command = 'open',
    complete = function(rt)
      local dir = rt.ctx.config.store_dir
      return vim.fn.isdirectory(dir) == 1 and vim.fn.readdir(dir) or {}
    end,
    run = function(ui)
      local id = ui.args and ui.args.fargs[1]
      if not id then
        error('usage: :DeepDive open {id}', 0)
      end
      local d, e = ui.rt.manager:open(id)
      if not d then
        ui.rt.ctx.notify('Deep dive: ' .. e.msg, vim.log.levels.ERROR)
        return
      end
      ui.panel:open()
    end,
  })
  r:define({
    id = 'log',
    desc = 'Open the Deep dive log',
    keys = {},
    command = 'log',
    run = function(ui)
      vim.cmd.split(vim.fn.fnameescape(ui.rt.ctx.log.path))
    end,
  })
  r:define({
    id = 'jump',
    desc = 'Open the Step under the cursor in the editor',
    keys = { graph = { '<CR>' } },
    run = function(ui)
      ui.panel:jump()
    end,
  })
  r:define({
    id = 'close',
    desc = 'Close the panel',
    keys = { graph = { 'q' } },
    run = function(ui)
      ui.panel:close()
    end,
  })
  return r
end

return M
