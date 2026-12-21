--- Minimal dive launcher: the Feature description from `vim.ui.input`, the Entry point from the
--- editor's cursor line or range. The real launcher is the Dive launcher and dive list ticket.
local M = {}

---@param range? { [1]: integer, [2]: integer } explicit line range (command range)
---@param with_entry boolean
---@return deepdive.Repo repo, deepdive.EntryPoint|nil entry
function M.capture(range, with_entry)
  local file = vim.api.nvim_buf_get_name(0)
  local is_file = file ~= '' and vim.bo.buftype == ''
  local root = (is_file and vim.fs.root(file, '.git')) or vim.fs.root(vim.fn.getcwd(), '.git')
  root = root or vim.fn.getcwd()
  local repo = { id = vim.fs.basename(root), path = root }
  if not (with_entry and is_file and vim.startswith(file, root .. '/')) then
    return repo, nil
  end
  local first, last
  if range then
    first, last = range[1], range[2]
  else
    first = vim.api.nvim_win_get_cursor(0)[1]
    last = first
  end
  return repo, { path = file:sub(#root + 2), start_line = first, end_line = last }
end

--- Captures the editor context first (before any prompt takes focus), then asks for the
--- Feature description and starts the dive.
---@param on_submit fun(args: { description: string, entry_point?: deepdive.EntryPoint, repo: deepdive.Repo })
---@param opts { range?: integer[], with_entry: boolean }
function M.run(on_submit, opts)
  local repo, entry = M.capture(opts.range, opts.with_entry)
  local where = entry and (' [%s:%d]'):format(entry.path, entry.start_line) or ''
  vim.ui.input({ prompt = 'Deep dive' .. where .. ' feature: ' }, function(text)
    if not text or vim.trim(text) == '' then
      return
    end
    on_submit({ description = vim.trim(text), entry_point = entry, repo = repo })
  end)
end

return M
