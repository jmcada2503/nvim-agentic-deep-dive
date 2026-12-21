--- `:DeepDive [subcommand]`, generated from the actions that declare a `command`.
local runtime = require('deepdive.runtime')

local M = {}

---@param o table nvim user command opts
function M.run(o)
  local rt = runtime.get()
  local fargs = vim.deepcopy(o.fargs)
  local name = table.remove(fargs, 1) or ''
  local action = rt.actions:commands()[name]
  if not action then
    rt.ctx.notify('Deep dive: unknown subcommand ' .. name, vim.log.levels.ERROR)
    return
  end
  runtime.run(action.id, {
    fargs = fargs,
    range = o.range,
    line1 = o.line1,
    line2 = o.line2,
    bang = o.bang,
  })
end

---@param arglead string
---@param cmdline string
---@return string[]
function M.complete(arglead, cmdline)
  local rt = runtime.get()
  local cmds = rt.actions:commands()
  local words = vim.split(cmdline, '%s+', { trimempty = true })
  local typing_first = #words == 1 or (#words == 2 and not cmdline:match('%s$'))
  local candidates
  if typing_first then
    candidates = vim.tbl_filter(function(n)
      return n ~= ''
    end, vim.tbl_keys(cmds))
  else
    local a = cmds[words[2]]
    candidates = a and a.complete and a.complete(rt) or {}
  end
  table.sort(candidates)
  return vim.tbl_filter(function(c)
    return vim.startswith(c, arglead)
  end, candidates)
end

return M
