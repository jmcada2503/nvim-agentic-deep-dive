--- Claude Code adapter: turns an AgentRequest into a `claude -p` command and its stream-json
--- output into an AgentResult. Interface: build, parse_line, finalize (see the headless research).
local err = require('deepdive.util.err')

local M = {}

M.id = 'claude'

local READ_ONLY_TOOLS = 'Read,Grep,Glob'

--- Error subtypes reported by the CLI, mapped to our agent error reasons.
local SUBTYPE_REASON = {
  error_max_structured_output_retries = 'schema',
  error_max_turns = 'max_turns',
  error_during_execution = 'crash',
}

---@class deepdive.Command
---@field argv string[]
---@field stdin string
---@field cwd string
---@field env table<string, string>
---@field clear_env boolean

---@param req deepdive.AgentRequest
---@param opts { binary: string }
---@param environ? table<string, string> the current environment (default: vim.fn.environ())
---@return deepdive.Command
function M.build(req, opts, environ)
  local argv = {
    opts.binary,
    '-p',
    '--output-format',
    'stream-json',
    '--verbose',
    '--json-schema',
    vim.json.encode(req.schema),
    '--tools',
    READ_ONLY_TOOLS,
    '--allowedTools',
    READ_ONLY_TOOLS,
    '--permission-mode',
    'dontAsk',
    '--strict-mcp-config',
    '--setting-sources',
    'user',
  }
  if req.model then
    vim.list_extend(argv, { '--model', req.model })
  end
  if #req.add_dirs > 0 then
    argv[#argv + 1] = '--add-dir'
    vim.list_extend(argv, req.add_dirs)
  end
  -- Never fall back to API billing: a run uses the CLI login only.
  local env = vim.deepcopy(environ or vim.fn.environ())
  env.ANTHROPIC_API_KEY = nil
  return { argv = argv, stdin = req.prompt, cwd = req.cwd, env = env, clear_env = true }
end

---@class deepdive.AgentEvent
---@field kind 'session'|'text'|'tool'|'final'
---@field session_id? string
---@field text? string
---@field name? string
---@field input? table
---@field result? table the raw result object (kind = 'final')

---@param line string one stream-json line
---@return deepdive.AgentEvent|nil
function M.parse_line(line)
  local ok, obj = pcall(vim.json.decode, line, { luanil = { object = true, array = true } })
  if not ok or type(obj) ~= 'table' then
    return nil
  end
  if obj.type == 'system' and obj.subtype == 'init' then
    return { kind = 'session', session_id = obj.session_id }
  end
  if obj.type == 'result' then
    return { kind = 'final', result = obj }
  end
  if obj.type == 'assistant' and obj.message and obj.message.content then
    -- One stream line carries one content block in practice; take the first we know.
    for _, block in ipairs(obj.message.content) do
      if block.type == 'tool_use' then
        return { kind = 'tool', name = block.name, input = block.input }
      elseif block.type == 'text' then
        return { kind = 'text', text = block.text }
      end
    end
  end
  return nil
end

local function agent_err(reason, msg)
  return err.new(err.kind.agent, msg, { reason = reason })
end

---@param events deepdive.AgentEvent[]
---@param exit_code integer
---@return deepdive.AgentResult
function M.finalize(events, exit_code)
  local session_id, result
  for _, ev in ipairs(events) do
    session_id = ev.session_id or session_id
    if ev.kind == 'final' then
      result = ev.result
    end
  end
  if not result then
    return {
      session_id = session_id,
      err = agent_err('crash', ('claude exited with code %d before a result'):format(exit_code)),
    }
  end
  local out = {
    session_id = result.session_id or session_id,
    text = result.result,
    usage = result.usage,
    structured = result.structured_output,
  }
  if result.is_error or result.subtype ~= 'success' then
    local text = tostring(result.result or result.subtype)
    local reason = SUBTYPE_REASON[result.subtype] or 'crash'
    if text:find('/login', 1, true) or text:lower():find('api key', 1, true) then
      reason = 'auth'
    end
    out.err = agent_err(reason, 'claude: ' .. text)
  elseif out.structured == nil then
    out.err = agent_err('schema', 'claude returned no structured output')
  end
  return out
end

return M
