--- The Dive aggregate: owns one Deep dive's state, feeds events to the pure state machine and
--- runs the effects it returns (ADR 0003). The only writer of its own state.
local bus = require('deepdive.util.bus')
local enums = require('deepdive.core.enums')
local graph = require('deepdive.core.graph')
local ids = require('deepdive.util.ids')
local machine = require('deepdive.core.machine.dive')
local prompts = require('deepdive.app.prompts')
local schema = require('deepdive.core.schema')

local E, FX, DE = enums.event, enums.effect, enums.dive_event

local M = {}

M.SCHEMA_VERSION = 1

local NOTIFY_LEVEL = {
  info = vim.log.levels.INFO,
  warn = vim.log.levels.WARN,
  error = vim.log.levels.ERROR,
}

---@class deepdive.Dive
---@field bus deepdive.Bus domain events (enums.dive_event)
---@field private ctx deepdive.Ctx
---@field private _meta deepdive.DiveMeta
---@field private _graph deepdive.Graph|nil
local Dive = {}
Dive.__index = Dive

local function new(ctx, meta, graph_data)
  local self = setmetatable({
    ctx = ctx,
    _meta = meta,
    _graph = graph_data and graph.new(graph_data) or nil,
  }, Dive)
  self.bus = bus.new({
    on_error = function(msg)
      ctx.log.error('dive %s subscriber failed: %s', meta.id, msg)
    end,
  })
  return self
end

---@param ctx deepdive.Ctx
---@param args { description: string, entry_point?: deepdive.EntryPoint, repo: deepdive.Repo }
---@return deepdive.Dive
function M.create(ctx, args)
  return new(ctx, {
    schema_version = M.SCHEMA_VERSION,
    id = ids.dive_id(args.description, ctx.rand),
    name = args.description,
    feature_description = args.description,
    entry_point = args.entry_point,
    repos = { args.repo },
    machine = machine.new(),
    created_at = ctx.now(),
  })
end

---@param ctx deepdive.Ctx
---@param id string
---@return deepdive.Dive|nil
---@return deepdive.Err|nil
function M.load(ctx, id)
  local stored, e = ctx.store:load(id)
  if not stored then
    return nil, e
  end
  return new(ctx, stored.meta, stored.graph)
end

---@return string
function Dive:id()
  return self._meta.id
end

---@return string one of enums.phase
function Dive:phase()
  return self._meta.machine.phase
end

--- Read-only view of the dive's metadata; never mutate it.
---@return deepdive.DiveMeta
function Dive:meta()
  return self._meta
end

---@return deepdive.Graph|nil
function Dive:graph()
  return self._graph
end

---@param repo_id string
---@return deepdive.Repo|nil
function Dive:repo(repo_id)
  for _, r in ipairs(self._meta.repos) do
    if r.id == repo_id then
      return r
    end
  end
end

function Dive:start()
  self:dispatch({ type = E.start })
end

---@param event table
function Dive:dispatch(event)
  local before = self:phase()
  local state, effects = machine.step(self._meta.machine, event)
  self._meta.machine = state
  for _, fx in ipairs(effects) do
    self:run_effect(fx)
  end
  if self:phase() ~= before then
    self.bus:emit(DE.phase_changed, self:phase())
  end
end

local function format_entry(ep)
  if not ep then
    return 'none'
  end
  return ('%s:%d-%d'):format(ep.path, ep.start_line, ep.end_line)
end

---@private
function Dive:persist()
  local ok, e = self.ctx.store:save_meta(self._meta)
  if ok and self._graph then
    ok, e = self.ctx.store:save_graph(self:id(), self._graph:to_data())
  end
  if not ok then
    self.ctx.log.error('persist %s: %s', self:id(), e and e.msg or '?')
    self.ctx.notify(
      'Deep dive: could not save ' .. self:id() .. ' (see :DeepDive log)',
      vim.log.levels.ERROR
    )
  end
end

---@private
function Dive:spawn_run(role)
  local repo = self._meta.repos[1]
  local prompt, pe = prompts.render(self.ctx.fs, role, {
    feature_description = self._meta.feature_description,
    entry_point = format_entry(self._meta.entry_point),
    repo_id = repo.id,
  })
  if not prompt then
    return self:dispatch({ type = E.run_failed, err = pe })
  end
  local adapter = self.ctx.adapter
  local cmd = adapter.build({
    role = role,
    prompt = prompt.text,
    schema = schema.stage,
    cwd = repo.path,
    add_dirs = {},
    model = self.ctx.config.agent.model,
  }, { binary = self.ctx.config.agent.binary })
  self.ctx.log.info('dive %s: %s run (prompt v%s)', self:id(), role, prompt.version)
  local events = {}
  self.ctx.spawn(cmd, {
    on_line = function(line)
      local ev = adapter.parse_line(line)
      if ev then
        events[#events + 1] = ev
      end
    end,
    on_exit = function(code, _, stderr)
      local res = adapter.finalize(events, code)
      if res.err then
        self.ctx.log.warn(
          'dive %s: %s run failed: %s %s',
          self:id(),
          role,
          res.err.msg,
          stderr or ''
        )
        self:dispatch({ type = E.run_failed, err = res.err })
      else
        self:dispatch({ type = E.run_done, output = res.structured })
      end
    end,
  })
end

---@private
function Dive:run_effect(fx)
  if fx.type == FX.persist then
    self:persist()
  elseif fx.type == FX.spawn_run then
    self:spawn_run(fx.role)
  elseif fx.type == FX.apply_stage then
    self._graph = graph.new(fx.output)
    self.bus:emit(DE.graph_changed)
  elseif fx.type == FX.notify then
    self.ctx.notify(fx.msg, NOTIFY_LEVEL[fx.level] or vim.log.levels.INFO)
  else
    error('unknown effect ' .. tostring(fx.type))
  end
end

return M
