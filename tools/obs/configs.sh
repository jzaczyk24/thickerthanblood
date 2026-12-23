#!/bin/sh
# Rewrites source/obs/ from make_configs.py.
exec python3 "$(dirname "$0")/make_configs.py"
