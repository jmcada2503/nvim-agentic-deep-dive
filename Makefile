NVIM ?= nvim
MINI_TEST_REF ?= v0.19.0
LUACOV_REF ?= v0.17.0
RUN = $(NVIM) --headless --noplugin -u scripts/minimal_init.lua

.PHONY: deps test test-file coverage lint lint-style lint-luacheck lint-types fmt

deps:
	@[ -d deps/mini.test ] || git -c advice.detachedHead=false clone -q --depth 1 --branch $(MINI_TEST_REF) https://github.com/nvim-mini/mini.test deps/mini.test
	@[ -d deps/luacov ] || git -c advice.detachedHead=false clone -q --depth 1 --branch $(LUACOV_REF) https://github.com/lunarmodules/luacov deps/luacov

test: deps ## all tests
	$(RUN) -c "lua run_tests()"

test-file: deps ## make test-file FILE=tests/core/test_schema.lua
	$(RUN) -c "lua run_tests('$(FILE)')"

coverage: deps
	rm -f luacov.stats.out
	COVERAGE=1 $(RUN) -c "lua run_tests()"
	LUA_PATH='deps/luacov/src/?.lua;;' $(NVIM) -l deps/luacov/src/bin/luacov
	tail -n 20 luacov.report.out

LUALS ?= lua-language-server

lint: lint-style lint-luacheck lint-types

lint-style:
	stylua --check lua plugin tests scripts

lint-luacheck:
	luacheck lua plugin tests scripts

lint-types:
	VIMRUNTIME=$$($(NVIM) --clean --headless -c 'lua io.write(vim.env.VIMRUNTIME)' -c q) \
		$(LUALS) --check lua --checklevel=Warning --configpath=$(CURDIR)/.luarc.json

fmt:
	stylua lua plugin tests scripts
