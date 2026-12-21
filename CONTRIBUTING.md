# Contributing

Read `CONTEXT.md` (glossary) and `docs/adr/` first, and use their terms in code and docs.

## Commands

```
make test                         # all tests (fetches mini.test into deps/ on first run)
make test-file FILE=tests/core/test_graph.lua
make lint                         # StyLua check, luacheck, LuaLS type check
make fmt                          # StyLua
make coverage                     # optional, luacov
```

Lint tools: `stylua`, `luacheck`, `lua-language-server` on `PATH`.

## Layers

Dependencies point inward only. `tests/core/test_layering.lua` enforces this.

| Layer | Holds | May use |
|---|---|---|
| `core/` | domain: Flow graph model, schema, state machines (pure) | `util/`, `vim.json`, `vim.tbl_*`. No `vim.api`, `vim.fn`, I/O |
| `app/` | use cases: the Dive aggregate, manager, action registry | `core/`, `util/`, ports from `ctx`. No processes, files or `ui/` |
| `infra/` | port implementations: spawn, fs, store, agent adapters, replay | anything but `ui/` |
| `ui/` | panel, views, launcher, commands | `app/`; only this layer touches buffers and windows |

- `context.lua` builds the `ctx` of ports (spawn, fs, store, adapter, notify, now, rand, log). `runtime.lua` builds the running plugin.
- Long flows are pure state machines: `step(state, event) -> new_state, effects` (ADR 0003). The Dive aggregate runs the effects. Machine state is persisted.
- State has one owner. A Dive changes only through its methods; panel state belongs to the panel. Never write another module's fields.
- Changes reach the UI as events on the Dive's bus (`enums.dive_event`). Renders are coalesced to one per tick.
- Event, effect, phase and role names come from `core/enums.lua`, never bare strings.

## Errors

- Expected failures return `nil, Err` (`util/err.lua`, a fixed set of kinds). Bugs use `error()` / `assert`.
- Every UI entry point (action, command, autocmd) runs behind `ui/guard.lua`. Don't scatter `pcall`.
- A plugin or IO failure shows one `ERROR` line pointing at `:DeepDive log`. A failed Agent run shows one `WARN` line and fails the dive (later: a Run item).
- Info and debug go to the log file only.

## DRY rules (review blockers)

- Shared helpers live only in `util/` (text, JSON, ids, templates) and `ui/` shared modules (`canvas`, `painter`, `guard`).
- Highlight groups are defined only in `ui/hl.lua`, linked to standard groups. Icons and badges live only in `ui/icons.lua`.
- Keys, help text, hint chips and `:DeepDive` subcommands come from the Action registry (`ui/actions.lua`).
- No `M._` exports for tests: tests require the real module.
- One file, one responsibility, about 400 lines at most.

## Tests

- TDD for `core/` and `app/`. Tests mirror the source tree.
- UI tests run in a child nvim (`MiniTest.new_child_neovim()`) and assert painted lines and state, not screenshots.
- Agent runs are replayed: `tests/fixtures/runs/<name>/NNNN.{jsonl,meta.json}`, served in run order. A run that diverges from the recording (binary or flags) fails the test.
- Fixtures: `tests/fixtures/workspace/` is the demo workspace. `tests/fixtures/stage_output.json` is the valid root-stage output.

### Recording a real run

Run the dive on a git copy of the demo repo, so the repo id is `orders-service`:

```
cp -R tests/fixtures/workspace/orders-service /tmp/orders-service
git -C /tmp/orders-service init -q
cd /tmp/orders-service
DEEPDIVE_RECORD=/tmp/rec nvim src/routes/orders.ts   # cursor on line 9, :DeepDive new, "Place an order"
```

Copy `/tmp/rec/0001.*` into `tests/fixtures/runs/real_skeleton/`. `tests/app/test_recorded.lua` replays it and checks structure only: the dive is done, it has Steps, and every Anchor's file exists. It is skipped while the directory is missing. `tests/fixtures/runs/walking_skeleton/` stays the hand-written, deterministic fixture that the other tests assert on.

`DEEPDIVE_REPLAY=<dir>` replays a recording in a normal session.

## Commits

Small commits, one green slice each. No attribution trailers.
