#!/bin/sh
# tools/ttb.sh aseprite validate  (docs/production/aseprite.md)
set -eu
cd "$(dirname "$0")/../.."
exec "${GODOT:-godot}" --headless --path . -s res://tools/aseprite/pipeline_cli.gd -- validate "$@"
