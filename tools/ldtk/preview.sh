#!/bin/sh
# Builds Whitestone from the LDtk project in a scratch copy of the repo and
# lists what would change. The working tree is never touched.
#
#   tools/ttb.sh ldtk preview [scratch-dir]
#
# Uses the production builders, unchanged; only the blockout files come from
# LDtk instead of the Python generators. Needs Godot (GODOT). LDTK_PROJECT
# picks another project file.
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
SCRATCH="${1:-$(mktemp -d)}"
mkdir -p "$SCRATCH"
cp -Rp . "$SCRATCH"/
python3 tools/ldtk/ldtk_to_blockout.py ${LDTK_PROJECT:+--project "$LDTK_PROJECT"} --out "$SCRATCH/tools/data" >/dev/null
cd "$SCRATCH"
"$GODOT" --headless --path . --import >ldtk_preview.log 2>&1
# The production build order, minus the generators LDtk stands in for.
grep -v '^python3 tools/\(osm\|whitestone\)/' tools/build_whitestone_all.sh >ldtk_build.sh
GODOT="$GODOT" sh ldtk_build.sh >>ldtk_preview.log 2>&1
rm ldtk_build.sh
if grep -q "SCRIPT ERROR" ldtk_preview.log; then
	echo "build failed, see $SCRATCH/ldtk_preview.log" >&2
	exit 1
fi
echo "built in $SCRATCH; files that differ from the committed ones:"
git status --short -- src data tools/data
