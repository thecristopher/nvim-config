#!/usr/bin/env bash
# Recover the original art package without putting it in the runtime tree.
set -euo pipefail
cd "$(dirname "$0")/.."
blob=384ef0c5d7c282054d6ba2a459ebcc31cb8e2f12
mkdir -p .local-art
archive=.local-art/Archive.zip
if [[ ! -e "$archive" ]]; then
  temp="$(mktemp .local-art/Archive.XXXXXX)"
  trap 'rm -f "$temp"' EXIT
  git cat-file blob "$blob" > "$temp"
  ln "$temp" "$archive"
fi
if [[ "$(git hash-object "$archive")" != "$blob" ]]; then
  echo "The existing archive differs from the original. It was left untouched." >&2
  exit 1
fi
unzip -tq "$archive"
