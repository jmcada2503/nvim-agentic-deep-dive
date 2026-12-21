--- Applies a Canvas to a buffer: rewrites text only when it changed, replaces the namespace's
--- highlight marks.
local M = {}

---@param buf integer
---@param ns integer
---@param c deepdive.Canvas
function M.paint(buf, ns, c)
  if not vim.deep_equal(vim.api.nvim_buf_get_lines(buf, 0, -1, false), c.lines) then
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, c.lines)
    vim.bo[buf].modifiable = false
  end
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, m in ipairs(c.marks) do
    vim.api.nvim_buf_set_extmark(buf, ns, m.row, m.col, { end_col = m.end_col, hl_group = m.hl })
  end
end

return M
