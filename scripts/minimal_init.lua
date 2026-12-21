vim.opt.rtp:prepend(vim.fn.getcwd())
vim.opt.rtp:append(vim.fn.getcwd() .. '/deps/mini.test')
if os.getenv('COVERAGE') == '1' then
  package.path = vim.fn.getcwd() .. '/deps/luacov/src/?.lua;' .. package.path
  require('luacov')
  vim.api.nvim_create_autocmd('VimLeavePre', {
    callback = function()
      require('luacov.runner').shutdown()
    end,
  })
end
if #vim.api.nvim_list_uis() == 0 then
  require('mini.test').setup()
end

--- Runs all tests (or one file) and exits non-zero on any error, including load errors,
--- which would otherwise leave headless nvim waiting.
---@param file? string
function _G.run_tests(file)
  local ok, err = pcall(function()
    if file and file ~= '' then
      MiniTest.run_file(file)
    else
      MiniTest.run()
    end
  end)
  if not ok then
    io.stderr:write(tostring(err) .. '\n')
    vim.cmd('cquit 1')
  end
end
