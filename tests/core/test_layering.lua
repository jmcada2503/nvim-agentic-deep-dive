-- Enforces the dependency rule: core is pure; app reaches the outside world only through ctx ports;
-- nothing below ui requires ui.
local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

local function lua_files(dir)
  return vim.fs.find(function(name)
    return name:match('%.lua$') ~= nil
  end, { path = dir, type = 'file', limit = math.huge })
end

local function violations(dir, patterns)
  local found = {}
  for _, file in ipairs(lua_files(dir)) do
    for lnum, line in ipairs(vim.fn.readfile(file)) do
      local code = line:gsub('%-%-.*$', '')
      for _, pat in ipairs(patterns) do
        if code:find(pat) then
          found[#found + 1] = ('%s:%d: %s'):format(
            vim.fn.fnamemodify(file, ':.'),
            lnum,
            vim.trim(line)
          )
        end
      end
    end
  end
  return found
end

local REQUIRE_UI = 'require%([\'"]deepdive%.ui'
local IMPURE = { 'vim%.api', 'vim%.fn', 'vim%.system', 'vim%.uv', 'vim%.loop', 'io%.', 'os%.' }

T['core is pure and depends on nothing outward'] = function()
  local pats = vim.list_extend(vim.deepcopy(IMPURE), {
    REQUIRE_UI,
    'require%([\'"]deepdive%.app',
    'require%([\'"]deepdive%.infra',
  })
  eq(violations('lua/deepdive/core', pats), {})
end

T['app uses ports, never processes, files or ui'] = function()
  eq(
    violations(
      'lua/deepdive/app',
      { 'vim%.system', 'vim%.uv', 'vim%.loop', 'io%.', 'vim%.api', REQUIRE_UI }
    ),
    {}
  )
end

T['infra and util never require ui'] = function()
  eq(violations('lua/deepdive/infra', { REQUIRE_UI }), {})
  eq(violations('lua/deepdive/util', { REQUIRE_UI }), {})
end

return T
