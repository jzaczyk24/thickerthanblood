#!/bin/sh
# Runs the game from the repository at a capture size, as a debug build (F3
# overlay available). Usage: tools/ttb.sh obs play [1080|720]
cd "$(dirname "$0")/../.."
case "${1:-1080}" in
	1080) size=1920x1080 ;;
	720) size=1280x720 ;;
	*) echo "usage: tools/ttb.sh obs play [1080|720]" >&2; exit 2 ;;
esac
exec "${GODOT:-godot}" --path . --windowed --resolution "$size"
