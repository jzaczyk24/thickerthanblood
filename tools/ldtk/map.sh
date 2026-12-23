#!/bin/sh
# Redraws the in-game map screen's ground from the LDtk project.
exec python3 "$(dirname "$0")/map_image.py" "$@"
