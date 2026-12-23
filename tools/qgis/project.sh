#!/bin/sh
# Rebuild the QGIS project file. Needs QGIS; validate and export do not.
set -eu
dir="$(cd "$(dirname "$0")" && pwd)"
mac=/Applications/QGIS.app/Contents
if [ -z "${QGIS_PYTHON:-}" ]; then
	QGIS_PYTHON=python3
	if [ -x "$mac/MacOS/bin/python3" ]; then
		QGIS_PYTHON="$mac/MacOS/bin/python3"
		export PROJ_DATA="${PROJ_DATA:-$mac/Resources/qgis/proj}"
	fi
fi
QT_HASH_SEED=0 QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}" PYTHONDONTWRITEBYTECODE=1 exec "$QGIS_PYTHON" "$dir/build_project.py" "$@"
