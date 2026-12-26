#!/usr/bin/env bash
# Gets a new machine ready: the programs Yggdrasil calls, ~/.config/nvim pointing at this clone,
# the pre-commit checks, and every plugin at the version lazy-lock.json pins.
#   ./scripts/install.sh
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
config="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"

if command -v brew >/dev/null 2>&1; then
  echo "Installing the tools in Brewfile"
  if ! brew bundle --file "$repo/Brewfile"; then
    [ "$(uname)" = "Darwin" ] && exit 1
    echo "Homebrew could not install everything, :checkhealth yggdrasil names what is missing"
  fi
elif ! command -v nvim >/dev/null 2>&1; then
  echo "No Homebrew and no nvim here, install Neovim 0.11 or newer with your package manager"
else
  echo "No Homebrew here, install these with your package manager:"
  nvim --clean --headless -l <(cat <<LUA
package.path = "$repo/lua/?.lua;" .. package.path
local tools = require("yggdrasil.tools")
for _, tool in ipairs(tools.for_platform(tools.TOOLS, false)) do
  if not tools.present(tool, function(bin) return vim.fn.executable(bin) == 1 end) then
    io.stdout:write(("  %-14s %s\n"):format(tools.name(tool), tool.gives))
  end
end
LUA
  )
fi

if [ -e "$config" ] && [ "$(cd "$config" && pwd -P)" != "$repo" ]; then
  echo "$config already exists and is not this clone, leaving it alone"
elif [ ! -e "$config" ]; then
  mkdir -p "$(dirname "$config")"
  ln -s "$repo" "$config"
  echo "Linked $config to $repo"
fi

if [ "$(uname)" = "Darwin" ]; then
  mkdir -p "$HOME/Library/Fonts"
  cp "$repo/fonts/YggdrasilSigils.otf" "$HOME/Library/Fonts/"
  echo "Installed the Yggdrasil Sigils font"
elif [ "$(uname)" = "Linux" ]; then
  fonts="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
  mkdir -p "$fonts"
  cp "$repo/fonts/YggdrasilSigils.otf" "$fonts/"
  if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$fonts" || echo "fc-cache failed, the font shows up once the cache refreshes"
  fi
  echo "Installed the Yggdrasil Sigils font"
fi

if git -C "$repo" rev-parse --git-dir >/dev/null 2>&1; then
  git -C "$repo" config core.hooksPath .githooks
  echo "Turned on the pre-commit checks"
fi

if ! command -v nvim >/dev/null 2>&1; then
  echo "Run this again once nvim is on your PATH, it installs the plugins" >&2
  exit 1
fi

echo "Installing plugins at their locked versions"
nvim --headless "+Lazy! restore" +qa
echo "Done. Open nvim and run :checkhealth yggdrasil to see what is left"
