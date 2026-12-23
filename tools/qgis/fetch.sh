#!/bin/sh
# Refetch streets and land use from the public datasets (needs network), then re-export.
set -eu
cd "$(dirname "$0")"
python3 -B fetch.py
python3 -B geo.py export
