#!/usr/bin/env bash
# Records the README demos in images/demo with vhs, inside a sandbox of made up repos so no real
# project, branch or recent file ever shows up. Pass tape names to record only those:
#   ./scripts/record.sh            every tape in docs/tapes
#   ./scripts/record.sh music hud  just those two
set -euo pipefail

cd "$(dirname "$0")/.."

command -v vhs >/dev/null || {
  echo "vhs is missing, install it with: brew install vhs"
  exit 1
}

# the real path, macOS hands out /var which is a symlink to /private/var
sandbox=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$sandbox"' EXIT

make_repo() {
  local dir="$sandbox/repos/$1"
  mkdir -p "$dir/lua"
  printf -- '-- %s\nlocal M = {}\n\n-- TODO: %s\nfunction M.setup() end\n\nreturn M\n' "$1" "$2" >"$dir/lua/init.lua"
  printf '# %s\n' "$1" >"$dir/README.md"
  git -C "$dir" init -q -b main
  git -C "$dir" add .
  git -C "$dir" -c user.name="Malenia" -c user.email="malenia@haligtree.co" commit -q -m "Plant the first seed"
}

make_repo haligtree "write Malenia a love note before the anniversary"
make_repo raccoon-city "Claire still needs the shared playlist"
make_repo stormveil "find a better gate than the front one"
make_repo spencer-mansion "file the crest keys by room"
make_repo leyndell "polish the golden tree"

# the map tape walks the haligtree's rooms, so it gets a few more of them, some still with TODOs
haligtree="$sandbox/repos/haligtree"
mkdir -p "$haligtree/tests" "$haligtree/docs" "$haligtree/scripts" "$haligtree/lua/rot"
printf -- '-- TODO: a spec for the love note\nreturn {}\n' >"$haligtree/tests/love_note_spec.lua"
printf '# The haligtree\n\nEvery branch Miquella planted.\n' >"$haligtree/docs/branches.md"
printf '#!/usr/bin/env bash\n# TODO: water the tree every morning\n' >"$haligtree/scripts/water.sh"
printf -- '-- the scarlet bloom, cleared\nreturn {}\n' >"$haligtree/lua/rot/bloom.lua"
git -C "$haligtree" add .
git -C "$haligtree" -c user.name="Malenia" -c user.email="malenia@haligtree.co" commit -q -m "Grow the rooms"

# back-to-basics gets its own made up world too: a drawn path, a forged exercise and the coach's
# briefing, with a fake Claude, so no real progress shows up and nothing calls Claude
btb_dir="${BTB_DIR:-$HOME/Documents/GitHub/back-to-basics}"
if [ -f "$btb_dir/scripts/demo-sandbox.mjs" ]; then
  export DEMO_BTB_ER=$(node "$btb_dir/scripts/demo-sandbox.mjs" "$sandbox/btb/er" malenia python word-frequency)
fi

# your own PRs and reviews stay out of the takes too
mkdir -p "$sandbox/bin"
printf '#!/bin/sh\nexit 1\n' >"$sandbox/bin/gh"
chmod +x "$sandbox/bin/gh"

export DEMO_BIN="$sandbox/bin"
export DEMO_ROOTS="$sandbox/repos"
export DEMO_REPO="$sandbox/repos/haligtree"
export DEMO_LUA="$PWD/docs/tapes/demo.lua"
export YGG_DEMO_UI="$PWD/docs/tapes/character-ui.lua"
mkdir -p images/demo

if [ $# -eq 0 ]; then
  set -- $(ls docs/tapes/*.tape | xargs -n1 basename | sed 's/\.tape$//' | grep -v '^settings$')
fi

for tape in "$@"; do
  # a fresh state per take, so the title screen and first visits happen every time
  export XDG_STATE_HOME="$sandbox/state/$tape"
  echo "Recording $tape"
  # vhs draws in its own browser terminal, so the one this script runs in must not leak through:
  # nvim would dress the real Ghostty or iTerm and trade glyphs for sigils vhs has no font for
  env -u TERM_PROGRAM -u TERM_PROGRAM_VERSION -u LC_TERMINAL -u LC_TERMINAL_VERSION \
    -u GHOSTTY_RESOURCES_DIR -u GHOSTTY_BIN_DIR -u GHOSTTY_SHELL_FEATURES -u GHOSTTY_SURFACE_ID \
    -u ITERM_SESSION_ID -u ITERM_PROFILE -u KITTY_WINDOW_ID -u KITTY_PID -u TERMINFO \
    vhs "docs/tapes/$tape.tape"
done
