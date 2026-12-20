#!/usr/bin/env bash
# Runs every *_spec.lua under tests/ in a clean headless nvim
set -euo pipefail

cd "$(dirname "$0")/.."

# a broken init would leave headless nvim waiting forever, so check it loads first
if ! output="$(nvim --headless --noplugin -u tests/minimal_init.lua -c "qa!" 2>&1)" || grep -q "Error" <<<"$output"; then
  echo "tests/minimal_init.lua failed to load:"
  printf '%s\n' "$output"
  exit 1
fi

nvim --headless --noplugin -u tests/minimal_init.lua \
  -c "PlenaryBustedDirectory tests/ { minimal_init = 'tests/minimal_init.lua', sequential = true, timeout = 30000 }"
