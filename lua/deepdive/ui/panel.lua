--- The docked panel on the right, bound to the manager's bound dive. Renders are coalesced to
--- one per tick; keys come from the Action registry.
local guard = require('deepdive.ui.guard')
local outline = require('deepdive.ui.views.outline')
local painter = require('deepdive.ui.painter')
local enums = require('deepdive.core.enums')

local M = {}

local FILETYPE = 'deepdive'

---@class deepdive.Panel
---@field private rt table runtime: ctx, manager, actions
---@field private buf integer|nil
---@field private win integer|nil
---@field private editor integer|nil last editor window
---@field private ns integer
---@field private subs deepdive.BusHandle[]
---@field private canvas deepdive.Canvas|nil
---@field private dirty boolean
local Panel = {}
Panel.__index = Panel

---@param rt { ctx: deepdive.Ctx, manager: deepdive.Manager, actions: deepdive.Actions }
---@return deepdive.Panel
function M.new(rt)
  local self = setmetatable({
    rt = rt,
    ns = vim.api.nvim_create_namespace('deepdive.panel'),
    subs = {},
    dirty = false,
  }, Panel)
  rt.manager.bus:on('dive_bound', function(d)
    self:bind(d)
  end)
  return self
end

---@param d deepdive.Dive
function Panel:bind(d)
  for _, h in ipairs(self.subs) do
    h:off()
  end
  self.subs = {
    d.bus:on(enums.dive_event.phase_changed, function()
      self:request_render()
    end),
    d.bus:on(enums.dive_event.graph_changed, function()
      self:request_render()
    end),
  }
  self:request_render()
end

---@return boolean
function Panel:is_open()
  return self.win ~= nil and vim.api.nvim_win_is_valid(self.win)
end

---@private
function Panel:ensure_buf()
  if self.buf and vim.api.nvim_buf_is_valid(self.buf) then
    return
  end
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_name(buf, 'deepdive://panel')
  vim.bo[buf].filetype = FILETYPE
  vim.bo[buf].modifiable = false
  self.buf = buf
  for _, map in ipairs(self.rt.actions:keymaps('graph')) do
    local action = self.rt.actions:get(map.id)
    vim.keymap.set(
      'n',
      map.key,
      guard.wrap(function()
        action.run({ panel = self })
      end, self.rt.ctx),
      { buffer = buf, desc = map.desc, nowait = true }
    )
  end
end

function Panel:open()
  if self:is_open() then
    vim.api.nvim_set_current_win(self.win)
    return
  end
  self.editor = vim.api.nvim_get_current_win()
  self:ensure_buf()
  vim.cmd('botright vsplit')
  self.win = vim.api.nvim_get_current_win()
  vim.api.nvim_win_set_buf(self.win, self.buf)
  vim.api.nvim_win_set_width(self.win, self.rt.ctx.config.panel.width)
  local wo = vim.wo[self.win]
  wo.number, wo.relativenumber, wo.signcolumn = false, false, 'no'
  wo.wrap, wo.cursorline, wo.winfixwidth = false, true, true
  self:render()
end

function Panel:close()
  if self:is_open() then
    vim.api.nvim_win_close(self.win, true)
  end
  self.win = nil
end

--- Closes when focused, focuses when open elsewhere, opens otherwise.
function Panel:toggle()
  if self:is_open() and vim.api.nvim_get_current_win() == self.win then
    self:close()
  else
    self:open()
  end
end

function Panel:request_render()
  if self.dirty then
    return
  end
  self.dirty = true
  vim.schedule(guard.wrap(function()
    self.dirty = false
    self:render()
  end, self.rt.ctx))
end

---@private
function Panel:render()
  if not (self.buf and vim.api.nvim_buf_is_valid(self.buf)) then
    return
  end
  local d = self.rt.manager:bound()
  local c
  if d then
    local meta = d:meta()
    c = outline.render({
      name = meta.name,
      phase = d:phase(),
      error = meta.machine.error,
      graph = d:graph(),
    })
  else
    c = outline.render({ name = 'Deep dive', phase = 'new' })
  end
  painter.paint(self.buf, self.ns, c)
  self.canvas = c
end

---@private
---@return integer|nil
function Panel:editor_win()
  if self.editor and vim.api.nvim_win_is_valid(self.editor) and self.editor ~= self.win then
    return self.editor
  end
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if w ~= self.win and vim.api.nvim_win_get_config(w).relative == '' then
      return w
    end
  end
end

--- Opens the Anchor of the Step under the cursor in the editor window.
function Panel:jump()
  local d = self.rt.manager:bound()
  local meta = self.canvas and self.canvas.meta[vim.api.nvim_win_get_cursor(0)[1]]
  local step = d and meta and d:graph() and d:graph():step(meta.step)
  if not (step and step.anchor) then
    return
  end
  local repo = d:repo(step.anchor.repo)
  if not repo then
    self.rt.ctx.notify('Deep dive: unknown repo ' .. step.anchor.repo, vim.log.levels.WARN)
    return
  end
  local win = self:editor_win()
  if not win then
    vim.cmd('aboveleft vsplit')
    win = vim.api.nvim_get_current_win()
  end
  self.editor = win
  vim.api.nvim_set_current_win(win)
  vim.cmd.edit(vim.fn.fnameescape(repo.path .. '/' .. step.anchor.path))
  local last = vim.api.nvim_buf_line_count(0)
  vim.api.nvim_win_set_cursor(win, { math.min(step.anchor.start_line, last), 0 })
  vim.cmd('normal! zz')
end

return M
