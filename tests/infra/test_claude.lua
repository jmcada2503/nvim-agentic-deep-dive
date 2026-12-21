local claude = require('deepdive.infra.adapters.claude')
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

local function req(over)
  return vim.tbl_extend('force', {
    role = 'builder',
    prompt = 'PROMPT',
    schema = { type = 'object' },
    cwd = '/repo',
    add_dirs = {},
  }, over or {})
end

local function flag_value(argv, flag)
  for i, a in ipairs(argv) do
    if a == flag then
      return argv[i + 1]
    end
  end
end

T['build'] = MiniTest.new_set()

T['build']['runs headless, read-only, without project hooks or MCP'] = function()
  local cmd = claude.build(req(), { binary = 'claude' })
  eq(cmd.argv[1], 'claude')
  eq(vim.tbl_contains(cmd.argv, '-p'), true)
  eq(flag_value(cmd.argv, '--output-format'), 'stream-json')
  eq(vim.tbl_contains(cmd.argv, '--verbose'), true)
  eq(flag_value(cmd.argv, '--tools'), 'Read,Grep,Glob')
  eq(flag_value(cmd.argv, '--allowedTools'), 'Read,Grep,Glob')
  eq(flag_value(cmd.argv, '--permission-mode'), 'dontAsk')
  eq(vim.tbl_contains(cmd.argv, '--strict-mcp-config'), true)
  eq(flag_value(cmd.argv, '--setting-sources'), 'user')
  eq(vim.json.decode(flag_value(cmd.argv, '--json-schema')), { type = 'object' })
end

T['build']['passes the prompt on stdin and runs in the repo'] = function()
  local cmd = claude.build(req(), { binary = 'claude' })
  eq(cmd.stdin, 'PROMPT')
  eq(cmd.cwd, '/repo')
  eq(vim.tbl_contains(cmd.argv, 'PROMPT'), false)
end

T['build']['adds model and extra dirs when given'] = function()
  local cmd =
    claude.build(req({ model = 'opus', add_dirs = { '/a', '/b' } }), { binary = 'claude' })
  eq(flag_value(cmd.argv, '--model'), 'opus')
  eq(flag_value(cmd.argv, '--add-dir'), '/a')
  eq(cmd.argv[#cmd.argv], '/b')
end

T['build']['never passes an API key, so a run cannot bill the API'] = function()
  local cmd = claude.build(req(), { binary = 'claude' }, { ANTHROPIC_API_KEY = 'k', HOME = '/h' })
  eq(cmd.env.ANTHROPIC_API_KEY, nil)
  eq(cmd.env.HOME, '/h')
  eq(cmd.clear_env, true)
end

T['parse_line'] = MiniTest.new_set()

T['parse_line']['maps stream events'] = function()
  eq(
    claude.parse_line('{"type":"system","subtype":"init","session_id":"s1"}'),
    { kind = 'session', session_id = 's1' }
  )
  eq(
    claude.parse_line(
      '{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Read","input":{"file_path":"a.ts"}}]}}'
    ),
    { kind = 'tool', name = 'Read', input = { file_path = 'a.ts' } }
  )
  eq(
    claude.parse_line('{"type":"assistant","message":{"content":[{"type":"text","text":"hi"}]}}'),
    { kind = 'text', text = 'hi' }
  )
  eq(claude.parse_line('{"type":"result","subtype":"success"}').kind, 'final')
end

T['parse_line']['ignores noise and bad lines'] = function()
  eq(claude.parse_line('{"type":"rate_limit_event"}'), nil)
  eq(claude.parse_line('not json'), nil)
end

T['finalize'] = MiniTest.new_set()

local function final(fields)
  return claude.parse_line(vim.json.encode(vim.tbl_extend('force', { type = 'result' }, fields)))
end

T['finalize']['returns the structured output on success'] = function()
  local res = claude.finalize({
    { kind = 'session', session_id = 's1' },
    final({
      subtype = 'success',
      is_error = false,
      session_id = 's1',
      structured_output = { status = 'done' },
      usage = { output_tokens = 5 },
    }),
  }, 0)
  eq(res.err, nil)
  eq(res.structured, { status = 'done' })
  eq(res.session_id, 's1')
  eq(res.usage, { output_tokens = 5 })
end

T['finalize']['maps CLI errors to agent errors with a reason'] = function()
  local res = claude.finalize({
    final({ subtype = 'error_max_structured_output_retries', is_error = true }),
  }, 1)
  eq(res.err.kind, 'agent')
  eq(res.err.data.reason, 'schema')
  res = claude.finalize({
    final({ subtype = 'success', is_error = true, result = 'Invalid API key · Please run /login' }),
  }, 1)
  eq(res.err.data.reason, 'auth')
end

T['finalize']['no result line is a crash with the exit code'] = function()
  local res = claude.finalize({ { kind = 'session', session_id = 's1' } }, 143)
  eq(res.err.data.reason, 'crash')
  eq(res.err.msg:find('143') ~= nil, true)
end

T['finalize']['success without structured output is a schema error'] = function()
  local res = claude.finalize({ final({ subtype = 'success', is_error = false, result = 'x' }) }, 0)
  eq(res.err.data.reason, 'schema')
end

return T
