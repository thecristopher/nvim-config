#!/usr/bin/env bash
# Runs every check CI runs, all at once, and prints only what failed. The pre-commit hook calls it.
#   ./scripts/check.sh
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
# mason keeps the same versions CI pins
export PATH="$PATH:$HOME/.local/share/nvim/mason/bin"

logs="$(mktemp -d)"
trap 'rm -rf "$logs"' EXIT

names=()
pids=()

# starts a check in the background, its output kept until the end
check() {
  local name="$1"
  shift
  "$@" >"$logs/$name" 2>&1 &
  names+=("$name")
  pids+=("$!")
}

check format stylua --check lua tests init.lua
check lint selene lua tests init.lua
check types ./scripts/luals.sh
check python python3 -B -m unittest discover -s tests -p 'test_*.py'
check core ./scripts/check-core.sh
check specs ./scripts/test.sh

failed=0
for index in "${!pids[@]}"; do
  name="${names[$index]}"
  if wait "${pids[$index]}"; then
    echo "ok      $name"
    continue
  fi
  failed=1
  echo "FAILED  $name"
  if [ "$name" = specs ]; then
    # the suite prints a line per passing spec, only the broken ones matter here
    grep -aE -A12 'Fail.{0,8}\|\||Error.{0,8}\|\||failed to load' "$logs/$name" || tail -40 "$logs/$name"
  else
    tail -40 "$logs/$name"
  fi
done
exit "$failed"
