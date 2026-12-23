#!/bin/sh
# LDtk project -> blockout files, into build/ldtk/blockouts (or --out DIR).
# It does not touch tools/data: the evaluation is not an approved migration.
exec python3 "$(dirname "$0")/ldtk_to_blockout.py" "$@"
