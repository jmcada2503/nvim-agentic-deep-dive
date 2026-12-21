-- Shared test fixtures. Paths are relative to the repo root (the test cwd).
local M = {}

M.root = vim.fn.getcwd()
M.workspace = M.root .. '/tests/fixtures/workspace'
M.runs = M.root .. '/tests/fixtures/runs'

--- A fresh copy of the valid root-stage output for the demo "place an order" flow.
---@return table
function M.stage_output()
  local text = table.concat(vim.fn.readfile(M.root .. '/tests/fixtures/stage_output.json'), '\n')
  return vim.json.decode(text, { luanil = { object = true, array = true } })
end

--- A temp dir, removed by the caller's post hook via `cleanup`.
---@return string
function M.tempdir()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, 'p')
  return dir
end

--- Copies one demo repo into a temp dir and makes it a git repo, as real repos are.
---@param name string e.g. 'orders-service'
---@return string path
function M.repo_copy(name)
  local dest = M.tempdir() .. '/' .. name
  vim.fn.system({ 'cp', '-R', M.workspace .. '/' .. name, dest })
  vim.fn.system({ 'git', '-C', dest, 'init', '-q' })
  return dest
end

return M
