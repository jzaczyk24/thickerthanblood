#!/bin/sh
# Run one encounter scenario headless and write runs.csv, runs.json, summary.md.
#
#   tools/sim/run.sh <scenario name or .json path> [out_dir] [runs]
#
# Scenarios live in tools/sim/scenarios/. out_dir defaults to a temp folder
# (not inside the project: Godot would import the CSV).
set -eu

start=$PWD
cd "$(dirname "$0")/../.."
if [ -z "${GODOT:-}" ]; then
	GODOT=godot
	command -v godot >/dev/null 2>&1 || GODOT=/Applications/Godot.app/Contents/MacOS/Godot
fi
[ $# -ge 1 ] || { sed -n '2,8p' tools/sim/run.sh; exit 2; }

scenario=$1
if [ -f "tools/sim/scenarios/$scenario.json" ]; then
	scenario=$PWD/tools/sim/scenarios/$scenario.json
else
	case $scenario in /*) ;; *) scenario=$start/$scenario ;; esac
fi
name=$(basename "$scenario" .json)
out=${2:-${TMPDIR:-/tmp}/ttb_sim/$name}
case $out in /*) ;; *) out=$start/$out ;; esac

log=$(mktemp)
status=0
"$GODOT" --headless --path . -s res://tools/sim/run_scenario.gd -- "$scenario" "$out" ${3:+"$3"} >"$log" 2>&1 || status=$?
cat "$log"
# A parse error still exits 0.
if grep -q "SCRIPT ERROR" "$log"; then status=1; fi
rm -f "$log"
exit "$status"
