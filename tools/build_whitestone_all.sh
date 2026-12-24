#!/bin/sh
# Rebuilds every Whitestone street from its data, in order. Run from the
# project root with GODOT set (defaults to "godot"). Safe to run twice: the
# second run changes nothing.
set -e
GODOT="${GODOT:-godot}"
run() { "$GODOT" --headless --path . -s "$@"; }
SCENES="src/levels/whitestone src/levels/whitestone_150th_st"
OLD="$(mktemp -d)"
mkdir -p "$OLD/src/levels"
cp -r $SCENES "$OLD/src/levels/"
python3 tools/osm/osm_to_blockout.py tools/osm/150th_street_osm.json tools/data/150th_street_blockout.json
python3 tools/whitestone/make_14th_ave.py
python3 tools/whitestone/make_12th_road.py
python3 tools/whitestone/make_connectors.py
python3 tools/whitestone/make_12th_ave.py
python3 tools/osm/osm_to_context.py
run res://tools/build_neighborhood.gd
art() { map="$1"; scene="$2"; shift 2; run res://tools/build_street_art.gd -- "res://tools/data/${map}_blockout.json" "res://src/levels/whitestone/${scene}_art.tscn" "$@"; }
run res://tools/build_street_art.gd
run res://tools/build_freddys_corner.gd
art 14th_ave_west 14th_ave_west 37,9 47,9 56,9
art 14th_ave_east 14th_ave_east 15,9
art 12th_road 12th_road
art 12th_road_east 12th_road_east
art 149th_street 149th_street
art clintonville_street clintonville_street
art 14th_road 14th_road
art 12th_ave_west 12th_ave_west
art 150th_north 150th_north
art 12th_ave_east 12th_ave_east
art 149th_north 149th_north
art clintonville_north clintonville_north
run res://tools/build_whitestone.gd
run res://tools/build_150th_street.gd
python3 tools/stable_ids.py "$OLD" $(find $SCENES -name "*.tscn" | sort)
rm -r "$OLD"
