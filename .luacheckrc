std = 'luajit'
globals = { 'vim' }
max_line_length = false -- StyLua owns line width
exclude_files = { 'deps/', 'tests/fixtures/' }
files['tests/'] = { globals = { 'MiniTest' } }
files['scripts/'] = { globals = { 'MiniTest', 'run_tests' } }
