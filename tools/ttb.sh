#!/bin/sh
# The one entry point for production tasks. Run from anywhere in the repo.
#
#   tools/ttb.sh help                 list commands
#   tools/ttb.sh import               import the project (once per clone)
#   tools/ttb.sh test [file] [name]   run the test suite, or part of it
#   tools/ttb.sh validate             every tools/<area>/validate.sh
#   tools/ttb.sh check                validate, then the full test suite
#   tools/ttb.sh <area> <cmd> [args]  run tools/<area>/<cmd>.sh
#
# A new tool adds a script at tools/<area>/<cmd>.sh and it shows up here; this
# file does not need editing. Set GODOT if "godot" is not on your PATH.
set -eu

cd "$(dirname "$0")/.."
if [ -z "${GODOT:-}" ]; then
	GODOT=godot
	command -v godot >/dev/null 2>&1 || GODOT=/Applications/Godot.app/Contents/MacOS/Godot
fi
export GODOT

run_godot() { "$GODOT" --headless --path . "$@"; }

usage() {
	sed -n '2,12p' tools/ttb.sh | sed 's/^# \{0,1\}//'
	printf '\nArea commands:\n'
	for script in tools/*/*.sh; do
		[ -f "$script" ] || continue
		area=$(basename "$(dirname "$script")")
		printf '  %s %s\n' "$area" "$(basename "$script" .sh)"
	done
}

validate() {
	status=0
	for script in tools/*/validate.sh; do
		[ -f "$script" ] || continue
		printf '\n==> %s\n' "$script"
		case $(head -n 1 "$script") in
			*bash*) bash "$script" || status=1 ;;
			*) sh "$script" || status=1 ;;
		esac
	done
	return "$status"
}

command=${1:-help}
[ $# -eq 0 ] || shift
case "$command" in
	help|-h|--help) usage ;;
	import) run_godot --import ;;
	test) run_godot -s res://tests/run_tests.gd -- "$@" ;;
	validate) validate ;;
	check) validate && run_godot -s res://tests/run_tests.gd ;;
	*)
		script="tools/$command/${1:-}.sh"
		if [ $# -eq 0 ] || [ ! -f "$script" ]; then
			printf 'unknown command: %s %s\n\n' "$command" "${1:-}" >&2
			usage >&2
			exit 2
		fi
		shift
		case $(head -n 1 "$script") in
			*bash*) exec bash "$script" "$@" ;;
			*) exec sh "$script" "$@" ;;
		esac
		;;
esac
