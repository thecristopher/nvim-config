#!/usr/bin/env bash
# Exercise core modules without installed plugins, an API key or a pre-existing state directory.
set -euo pipefail
cd "$(dirname "$0")/.."
isolated=$(mktemp -d)
trap 'rm -rf -- "$isolated"' EXIT
export YGG_SMOKE_HOME="$isolated"
export XDG_STATE_HOME="$isolated/state" XDG_DATA_HOME="$isolated/data"
export XDG_CACHE_HOME="$isolated/cache" XDG_CONFIG_HOME="$isolated/config"
export NVIM_LOG_FILE="$isolated/log" HOME="$isolated"
unset FISH_API_KEY NVIM_APPNAME
nvim -u NONE -n -i NONE -l scripts/check-core-driver.lua
nvim -u NONE -n -i NONE -l scripts/check-editing.lua
