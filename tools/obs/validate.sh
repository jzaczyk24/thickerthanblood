#!/bin/sh
# The committed OBS files match their generator.
exec python3 "$(dirname "$0")/make_configs.py" --check
