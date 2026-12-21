std = 'luajit'
globals = { 'vim' }
max_line_length = 100
exclude_files = { 'deps/', 'tests/fixtures/' }
files['tests/'] = { globals = { 'MiniTest' } }
files['scripts/'] = { globals = { 'MiniTest', 'run_tests' } }
