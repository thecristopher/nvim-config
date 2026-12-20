#!/usr/bin/env bash
# Measure the installed config in a pseudo terminal (not the isolated core smoke).
#   ./scripts/startup.sh [runs] [file]
#   YGG_STARTUP_REPORT=/path/to/report.csv ./scripts/startup.sh 20
set -euo pipefail

runs="${1:-10}"
if ! [[ "$runs" =~ ^[1-9][0-9]?$|^100$ ]]; then
  echo "Choose between 1 and 100 startup runs" >&2
  exit 1
fi
export YGG_PROBE_FILE="${2:-}"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
export YGG_PROBE_SCRIPT="$out/probe.lua"
export YGG_PROBE_RESULT="$out/run.txt"

cat >"$YGG_PROBE_SCRIPT" <<'LUA'
local t0 = vim.uv.hrtime()
local marks = {}
local done = false
local function finish()
  if done or not (marks.ui and marks.lazy and marks.deferred) then
    return
  end
  done = true
  vim.fn.writefile({
    ("%.1f %.1f %.1f"):format(marks.ui, marks.lazy, marks.deferred),
  }, vim.env.YGG_PROBE_RESULT, "a")
  -- The entrance animation needs a moment before the quit is accepted.
  vim.defer_fn(function() vim.cmd("qall!") end, 1500)
end
vim.api.nvim_create_autocmd("UIEnter", { once = true, callback = function()
  marks.ui = (vim.uv.hrtime() - t0) / 1e6
  finish()
end })
vim.api.nvim_create_autocmd("User", { pattern = "VeryLazy", once = true, callback = function()
  vim.schedule(function()
    marks.lazy = (vim.uv.hrtime() - t0) / 1e6
    finish()
  end)
end })
vim.api.nvim_create_autocmd("User", { pattern = "YggdrasilDeferredReady", once = true, callback = function()
  marks.deferred = (vim.uv.hrtime() - t0) / 1e6
  finish()
end })
vim.defer_fn(function()
  if not done then vim.cmd("cquit") end
end, 15000)
LUA

: > "$YGG_PROBE_RESULT"
for ((i=1; i<=runs; i++)); do
  # script gives nvim an actual UI. BSD and util-linux use different flags.
  status=0
  if [ "$(uname)" = "Darwin" ]; then
    script -q /dev/null nvim --cmd 'lua dofile(vim.env.YGG_PROBE_SCRIPT)' -- ${YGG_PROBE_FILE:+"$YGG_PROBE_FILE"} >/dev/null 2>&1 </dev/null || status=$?
  else
    script -qec 'nvim --cmd "lua dofile(vim.env.YGG_PROBE_SCRIPT)" -- ${YGG_PROBE_FILE:+"$YGG_PROBE_FILE"}' /dev/null >/dev/null 2>&1 </dev/null || status=$?
  fi
  if [ "$status" != 0 ] || [ "$(wc -l < "$YGG_PROBE_RESULT" | tr -d ' ')" != "$i" ]; then
    echo "Startup run $i did not observe all three events. Check the installed config and deferred queue." >&2
    exit 1
  fi
done

stats() {
  sort -n | awk '{
    v[NR] = $1
  } END {
    lo = int((NR + 1) / 2)
    hi = int((NR + 2) / 2)
    rank = int(0.95 * NR)
    if (rank < 0.95 * NR) rank++
    printf "median %.1f ms  p95 %.1f ms  min %.1f ms  max %.1f ms", (v[lo] + v[hi]) / 2, v[rank], v[1], v[NR]
  }'
}

echo "first frame (UIEnter): $(cut -d' ' -f1 "$YGG_PROBE_RESULT" | stats)"
echo "VeryLazy handlers:     $(cut -d' ' -f2 "$YGG_PROBE_RESULT" | stats)"
echo "deferred queue done:   $(cut -d' ' -f3 "$YGG_PROBE_RESULT" | stats)"
echo "$runs complete runs (Neovim $(nvim --version | head -n1 | sed 's/^NVIM //'))"
if [ -n "${YGG_STARTUP_REPORT:-}" ]; then
  # Only replace a report after every run succeeded.
  {
    echo "run,ui_ms,verylazy_ms,deferred_ms"
    awk '{ printf "%d,%s,%s,%s\n", NR, $1, $2, $3 }' "$YGG_PROBE_RESULT"
  } > "$YGG_STARTUP_REPORT"
  echo "Saved $YGG_STARTUP_REPORT"
fi
