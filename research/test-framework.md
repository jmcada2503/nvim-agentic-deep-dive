# Research: test framework for `deepdive`

Ticket: [#13](https://github.com/jmcada2503/nvim-agentic-deep-dive/issues/13) (map #11). Checked 2026-12-17.

## Verdict

**mini.test** (from `nvim-mini/mini.test`, pinned to tag `v0.19.0`), test-only, cloned into a
git-ignored `deps/`. Coverage is optional, through **luacov** (MIT, pure Lua, also cloned into `deps/`).
CI uses `rhysd/action-setup-vim@v1` with a matrix of nvim `stable` and `nightly`.

## Comparison (primary sources: GitHub API and READMEs)

| | mini.test | busted (+ runner) | plenary.busted |
|---|---|---|---|
| Licence | MIT | busted MIT; deps (luassert, say, penlight, lua_cliargs, luasystem) MIT. **nlua is GPL-3.0**; `lumen-oss/nvim-busted-action` is **AGPL-3.0**; `lazy.minit` (lazy.nvim) Apache-2.0 | MIT |
| Maintenance | very active: v0.19.0 released 2026-12-17, pushes daily | busted v2.3.0 (2026-01), active | README: "no longer actively maintained and will be officially archived soon"; critical fixes only until 2026-06-30 |
| nvim support | mini.nvim targets nvim 0.10+, the same as ours | any (runs inside nvim through nlua or `nvim -l`) | 0.8+ |
| UI tests | `MiniTest.new_child_neovim()`: a fresh child nvim for each case, `child.lua/lua_get`, `child.type_keys`, `get_screenshot()`, and `expect.reference_screenshot()` for screen snapshots | runs in-process in a single nvim, with no isolation between tests and no screenshot helper | one nvim per file, with no child helper or screenshots |
| Pure-Lua unit tests | yes, in-process, fast | yes (its strength) | yes |
| Style | `new_set` tables; `emulate_busted = true` gives `describe`/`it` | describe/it plus luassert | describe/it, a luassert subset |
| Coverage | not built in; luacov works (verified, child processes included) | built in: `busted --coverage` (luacov) | none |
| Test-only install | `git clone` a single repo, without luarocks | needs luarocks/hererocks, or lazy.nvim's `minit` bootstrapping hererocks plus rocks; the nlua path is GPL | `git clone` |

### Why not the others
- **busted with nlua or nvim-busted-action**: nlua is GPL-3.0 and the action is AGPL-3.0, which breaks the "no GPL" constraint even for test-only use. Busted through `lazy.minit` avoids GPL, but it pulls lazy.nvim, hererocks and a luarocks build into every CI run, and it still lacks child-process isolation and screenshots for UI tests.
- **plenary.busted**: being archived, with no coverage and weak UI isolation.

## Local verification (nvim 0.12.6, macOS; scratch dir, not in this repo)

- 1 core test plus 2 child UI tests. The UI tests cover a float window, an extmark in a namespace, `type_keys('q')` driving a keymap that closes the window through `vim.defer_fn`, an async wait with `child.lua_get('vim.wait(1000, ...)')`, and a screenshot text check. **All pass.**
- A failing test makes the headless run **exit 1**, so CI fails correctly.
- With `COVERAGE=1`, luacov is loaded in `minimal_init.lua`. The child processes inherit the env and load the same init, so their coverage is recorded too. The report showed `lua/deepdive/init.lua` covered 100%, `open()` included, which only the child ran.
  - Gotcha: nvim does not run luacov's exit hook, so `runner.shutdown()` has to be called from `VimLeavePre`.
  - Generate the report with `LUA_PATH='deps/luacov/src/?.lua;;' nvim -l deps/luacov/src/bin/luacov`; no system Lua is needed.

## Setup sketch

`scripts/minimal_init.lua`:
```lua
vim.opt.rtp:prepend(vim.fn.getcwd())
vim.opt.rtp:append(vim.fn.getcwd() .. '/deps/mini.test')
if os.getenv('COVERAGE') == '1' then
  package.path = vim.fn.getcwd() .. '/deps/luacov/src/?.lua;' .. package.path
  require('luacov')
  vim.api.nvim_create_autocmd('VimLeavePre', {
    callback = function() require('luacov.runner').shutdown() end,
  })
end
if #vim.api.nvim_list_uis() == 0 then require('mini.test').setup() end
```

UI test pattern (`tests/ui/test_*.lua`):
```lua
local child = MiniTest.new_child_neovim()
local T = MiniTest.new_set({ hooks = {
  pre_case = function() child.restart({ '-u', 'scripts/minimal_init.lua' }) end,
  post_once = child.stop,
} })
```

`Makefile`:
```make
NVIM ?= nvim
MINI_TEST_REF ?= v0.19.0
LUACOV_REF ?= v0.17.0
RUN = $(NVIM) --headless --noplugin -u scripts/minimal_init.lua

deps:
	@[ -d deps/mini.test ] || git clone -q --depth 1 --branch $(MINI_TEST_REF) https://github.com/nvim-mini/mini.test deps/mini.test
	@[ -d deps/luacov ] || git clone -q --depth 1 --branch $(LUACOV_REF) https://github.com/lunarmodules/luacov deps/luacov

test: deps            ## all tests
	$(RUN) -c "lua MiniTest.run()"

test-file: deps       ## make test-file FILE=tests/test_store.lua
	$(RUN) -c "lua MiniTest.run_file('$(FILE)')"

coverage: deps
	rm -f luacov.stats.out
	COVERAGE=1 $(RUN) -c "lua MiniTest.run()"
	LUA_PATH='deps/luacov/src/?.lua;;' $(NVIM) -l deps/luacov/src/bin/luacov
	tail -n 20 luacov.report.out
```
`.luacov`: `return { include = { 'lua/deepdive' } }`. Add `deps/` and `luacov.*.out` to `.gitignore`.

`.github/workflows/test.yml`:
```yaml
name: test
on: [push, pull_request]
jobs:
  test:
    strategy:
      fail-fast: false
      matrix:
        os: [ubuntu-latest]
        nvim: [stable, nightly]
    runs-on: ${{ matrix.os }}
    steps:
      - uses: actions/checkout@v4
      - uses: rhysd/action-setup-vim@v1
        with:
          neovim: true
          version: ${{ matrix.nvim }}
      - run: make test
```
To guard the nvim floor (0.10), add `v0.10.4` to the matrix.

## Notes for the build tickets
- Keep pure-core tests (schema, store, stage machine, Validator, Revision diff) in-process. Reserve the child nvim for UI tests, because child startup is the main cost.
- Screenshot tests (`expect.reference_screenshot`) depend on the nvim version. Keep them few, or regenerate them for nightly, so that nightly drift doesn't break CI.
- The replay adapter tests run in-process; no extra framework support is needed.
