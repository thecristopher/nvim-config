#!/usr/bin/env bash
# Writes docs/palettes.json, the region palettes the landing page wears one a day
set -euo pipefail

cd "$(dirname "$0")/.."

nvim --headless --noplugin -u NONE \
  --cmd "set rtp^=." \
  -c 'lua local pages = require("yggdrasil.pages"); local text = pages.encode(pages.palettes(pages.lores())); vim.fn.writefile(vim.split(text, "\n", { plain = true, trimempty = true }), "docs/palettes.json")' \
  -c "qa!"

echo "docs/palettes.json written"
