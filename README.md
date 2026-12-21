# Deep dive

A Neovim plugin that helps you understand how one feature works in a codebase. It has your agent CLI build a navigable, code-anchored Flow graph of how the feature's data moves. See `CONTEXT.md` for the vocabulary.

Status: walking skeleton. One root stage, schema-checked, stored, shown as an outline.

## Requirements

- Neovim >= 0.10
- [Claude Code](https://code.claude.com) logged in (`claude` on `PATH`). Runs use your CLI login, never an API key, with read-only tools (Read, Grep, Glob), no project hooks and no MCP.

## Use

```
:DeepDive new         start a dive; the cursor line (or a :'<,'> range) is the Entry point; ! for none
:DeepDive             toggle the panel
:DeepDive open {id}   open a stored dive
:DeepDive log         open the log
```

In the panel: `<CR>` opens the Step's code in the editor, `q` closes the panel.

There is no global mapping. Suggested:

```lua
vim.keymap.set('n', '<leader>dd', '<Plug>(DeepDive)')
```

## Setup (optional)

```lua
require('deepdive').setup({
  agent = { binary = 'claude', model = nil },
  store_dir = vim.fn.stdpath('data') .. '/deepdive',
  log_file = vim.fn.stdpath('log') .. '/deepdive.log',
  log_level = 'warn',
  panel = { width = 60 },
})
```

Dives are stored as JSON under `store_dir/<dive-id>/`.

## Development

See `CONTRIBUTING.md`.
