--- Composition root: builds the `ctx` of ports that app code receives. Tests pass overrides.
local log = require('deepdive.util.log')

local M = {}

---@class deepdive.Ctx
---@field config deepdive.Config
---@field spawn deepdive.Spawn
---@field fs table
---@field store deepdive.Store
---@field adapter table
---@field notify fun(msg: string, level: integer)
---@field now fun(): integer
---@field rand fun(): number
---@field log deepdive.Log

--- The spawn port from the environment: DEEPDIVE_REPLAY=<dir> serves recorded runs,
--- DEEPDIVE_RECORD=<dir> records real ones.
---@return deepdive.Spawn
local function env_spawn()
  local spawn = require('deepdive.infra.spawn')
  local replay_dir, record_dir = vim.env.DEEPDIVE_REPLAY, vim.env.DEEPDIVE_RECORD
  if replay_dir and replay_dir ~= '' then
    return require('deepdive.infra.replay').new(replay_dir)
  end
  if record_dir and record_dir ~= '' then
    return spawn.recording(record_dir, spawn.run)
  end
  return spawn.run
end

---@param cfg deepdive.Config
---@param overrides? table ports to replace (tests)
---@return deepdive.Ctx
function M.build(cfg, overrides)
  overrides = overrides or {}
  local fs = overrides.fs or require('deepdive.infra.fs')
  local now = overrides.now or os.time
  local ctx = {
    config = cfg,
    fs = fs,
    spawn = overrides.spawn or env_spawn(),
    store = overrides.store or require('deepdive.infra.store').new(fs, cfg.store_dir),
    adapter = overrides.adapter or require('deepdive.infra.adapters.claude'),
    notify = overrides.notify or function(msg, level)
      vim.notify(msg, level, { title = 'Deep dive' })
    end,
    now = now,
    rand = overrides.rand or math.random,
    log = overrides.log or log.new(cfg.log_file, cfg.log_level, now),
  }
  return ctx
end

return M
