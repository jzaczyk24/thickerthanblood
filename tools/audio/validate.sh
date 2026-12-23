#!/bin/sh
# Checks the soundtrack's files against cues.json and the register.
exec python3 "$(dirname "$0")/check_music.py" "$@"
