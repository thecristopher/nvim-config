#!/usr/bin/env bash
# Runs lua-language-server's check over the repo with Neovim's own runtime as a library, the way
# lazydev shows it in the editor, and fails on any warning
set -euo pipefail

cd "$(dirname "$0")/.."

luals="${LUALS:-$(command -v lua-language-server || echo "$HOME/.local/share/nvim/mason/bin/lua-language-server")}"
runtime="$(nvim --clean --headless -c 'lua io.write(vim.env.VIMRUNTIME)' -c 'qa!' 2>&1)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# the same settings as .luarc.json, plus the runtime, which .luarc.json cannot point at portably
cat >"$work/luarc.json" <<JSON
{
  "runtime.version": "LuaJIT",
  "workspace.checkThirdParty": false,
  "workspace.library": ["$runtime/lua", "\${3rd}/luv/library", "\${3rd}/busted/library", "\${3rd}/luassert/library"],
  "diagnostics.globals": ["vim", "Snacks", "describe", "it", "before_each", "after_each"],
  "diagnostics.disable": ["missing-fields"]
}
JSON

"$luals" --check=. --checklevel=Warning --configpath="$work/luarc.json" --logpath="$work" --check_format=json >/dev/null 2>&1 || true

problems="$(nvim --clean --headless -l /dev/stdin "$work/check.json" <<'LUA' 2>&1
local file = io.open(arg[1])
if not file then
  print("lua-language-server wrote no report")
  print(-1)
  return
end
local found = vim.json.decode(file:read("*a"))
local count = 0
for path, diagnostics in pairs(found) do
  for _, diagnostic in ipairs(diagnostics) do
    count = count + 1
    local line = diagnostic.range.start.line + 1
    print(("%s:%d %s: %s"):format(vim.uri_to_fname(path), line, diagnostic.code, diagnostic.message:match("[^\n]*")))
  end
end
print(count)
LUA
)"

echo "$problems"
[ "$(echo "$problems" | tail -1)" = "0" ]
