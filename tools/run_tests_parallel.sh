#!/bin/sh
# The full suite, one Godot process per test file, several at once. Same
# tests and assertions as tests/run_tests.gd, several times faster (the
# walked prologue files run alone afterwards: they are timed). Each
# process gets its own user:// folder so save tests can't collide. A file
# that fails is run once more on its own, to separate load-related timing
# from real failures; both results are reported.
#   tools/run_tests_parallel.sh [log_dir]   (GODOT=godot JOBS=4)
GODOT="${GODOT:-godot}"
JOBS="${JOBS:-$(nproc 2>/dev/null || echo 4)}"
OUT="${1:-$(mktemp -d)}"
mkdir -p "$OUT"
export GODOT OUT
run_one='
	name=$(basename "{}")
	XDG_DATA_HOME="$OUT/$name.user" timeout 1800 "$GODOT" --headless --path . -s res://tests/run_tests.gd -- "$name" >"$OUT/$name.log" 2>&1
	echo $? >"$OUT/$name.code"
'
ALONE='test_prologue\.gd|test_prologue_walked\.gd'
ls tests/unit/test_*.gd | grep -Ev "$ALONE" | xargs -P "$JOBS" -I{} sh -c "$run_one"
ls tests/unit/test_*.gd | grep -E "$ALONE" | xargs -I{} sh -c "$run_one"
status=0
for code in "$OUT"/*.code; do
	name=$(basename "$code" .code)
	[ "$(cat "$code")" = 0 ] && continue
	echo "RERUN ALONE: $name (exit $(cat "$code"))"
	grep -A3 "FAIL " "$OUT/$name.log"
	XDG_DATA_HOME="$OUT/$name.user2" timeout 1800 "$GODOT" --headless --path . -s res://tests/run_tests.gd -- "$name" >"$OUT/$name.rerun.log" 2>&1 || { status=1; grep -A3 "FAIL " "$OUT/$name.rerun.log"; }
done
awk '/ passed, [0-9]+ failed/ {p += $1; f += $3} END {printf "TOTAL (first pass): %d passed, %d failed\n", p, f}' "$OUT"/test_*.gd.log
echo "SCRIPT ERROR lines: $(cat "$OUT"/test_*.gd.log | grep -c 'SCRIPT ERROR')"
exit $status
