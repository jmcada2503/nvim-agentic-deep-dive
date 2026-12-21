--- The one guard around every UI entry point (action, command, autocmd): a crash is logged with
--- its traceback and shown as a single error line.
local M = {}

---@param fn function
---@param ctx deepdive.Ctx
---@return function
function M.wrap(fn, ctx)
  return function(...)
    local ok, e = xpcall(fn, debug.traceback, ...)
    if not ok then
      ctx.log.error('%s', e)
      local first = tostring(e):match('^[^\n]*')
      ctx.notify('Deep dive: ' .. first .. ' (see :DeepDive log)', vim.log.levels.ERROR)
    end
  end
end

return M
