#!/bin/sh
# Needs python3 only, not LDtk or Godot.
# 1. Blockouts -> LDtk -> blockouts must give back the same bytes.
# 2. The committed LDtk project must still import.
# 3. The map screen image must be what that project draws.
# The committed project is a proof of concept: drifting from tools/data is
# expected once a production map changes, and is not a failure.
set -eu
cd "$(dirname "$0")/../.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
python3 tools/ldtk/blockout_to_ldtk.py --out "$work/whitestone.ldtk" >/dev/null
python3 tools/ldtk/ldtk_to_blockout.py --project "$work/whitestone.ldtk" --out "$work/back" >/dev/null
status=0
for file in "$work"/back/*.json; do
	cmp -s "$file" "tools/data/$(basename "$file")" || {
		echo "ldtk round trip changed $(basename "$file")" >&2
		status=1
	}
done
python3 tools/ldtk/ldtk_to_blockout.py --out "$work/committed" >/dev/null
python3 tools/ldtk/map_image.py --check || status=1
[ "$status" -eq 0 ] && echo "ldtk: round trip exact, committed project imports"
exit "$status"
