#!/bin/sh
# Refreshes the game art shown in the LDtk maps. Needs Godot (GODOT) and an
# imported project (tools/ttb.sh import). Re-save in LDtk afterwards is fine.
set -eu
cd "$(dirname "$0")/../.."
dump="$(mktemp -d)"
trap 'rm -rf "$dump"' EXIT
"${GODOT:-godot}" --headless --path . -s res://tools/ldtk/dump_art.gd -- "$dump"
python3 tools/ldtk/add_art.py "$dump"
