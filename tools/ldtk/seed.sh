#!/bin/sh
# Current blockouts -> a new LDtk project. --force discards LDtk edits.
exec python3 "$(dirname "$0")/blockout_to_ldtk.py" "$@"
