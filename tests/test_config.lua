local config = require('deepdive.config')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

T['zero config resolves to defaults'] = function()
  local cfg = config.resolve(nil)
  eq(cfg.agent.binary, 'claude')
  eq(cfg.store_dir, vim.fn.stdpath('data') .. '/deepdive')
  eq(cfg.log_level, 'warn')
  eq(cfg.panel.width, 60)
end

T['user options override defaults deeply'] = function()
  local cfg = config.resolve({ agent = { model = 'opus' } })
  eq(cfg.agent.model, 'opus')
  eq(cfg.agent.binary, 'claude')
end

T['invalid options return a config error naming the option'] = function()
  local cfg, e = config.resolve({ panel = { width = 'wide' } })
  eq(cfg, nil)
  eq(e.kind, 'config')
  eq(e.msg:find('panel.width', 1, true) ~= nil, true)
end

T['unknown options are rejected'] = function()
  local _, e = config.resolve({ agnet = {} })
  eq(e.msg:find('agnet', 1, true) ~= nil, true)
end

T['log level must be a known level'] = function()
  local _, e = config.resolve({ log_level = 'loud' })
  eq(e.kind, 'config')
end

return T
