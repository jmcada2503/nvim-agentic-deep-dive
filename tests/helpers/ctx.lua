-- Builds a ctx with test ports: replayed agent runs, a temp store, a notify spy, fixed time/ids.
local config = require('deepdive.config')
local context = require('deepdive.context')
local fixtures = require('tests.helpers.fixtures')

local M = {}

---@param opts? { runs?: string, spawn?: deepdive.Spawn, config?: table }
---@return table ctx, table notes  notes collects {msg, level} from ctx.notify
function M.new(opts)
  opts = opts or {}
  local cfg = assert(config.resolve(vim.tbl_deep_extend('force', {
    store_dir = fixtures.tempdir(),
    log_file = fixtures.tempdir() .. '/deepdive.log',
  }, opts.config or {})))
  local notes = {}
  local ctx = context.build(cfg, {
    spawn = opts.spawn
      or require('deepdive.infra.replay').new(opts.runs or (fixtures.runs .. '/walking_skeleton')),
    notify = function(msg, level)
      notes[#notes + 1] = { msg = msg, level = level }
    end,
    now = function()
      return 1700000000
    end,
    rand = function()
      return 0
    end,
  })
  return ctx, notes
end

--- Waits until `pred()` is true (async runs deliver through vim.schedule).
function M.wait(pred)
  return vim.wait(5000, pred, 10)
end

return M
