#!/usr/bin/env python3
"""Draws what lies beyond Whitestone's built maps, for the neighborhood map.

    python3 tools/osm/osm_to_context.py

Writes tools/data/whitestone_context.json: roads and greenspace west of 150th
Street and south of 14th Avenue, where no map is built. It is a picture only.
Nothing in it is a street, a route, a place or a spawn.

Positions come from the same OpenStreetMap extract (today's, ODbL) and the
same projection as the 150th Street map. A road is marked verified_2002, and
keeps its name, only if the Census TIGER/Line 2002 layer
(source/geo/layers/streets.geojson) has a Whitestone street of that name;
anything else is drawn unnamed. Greenspace is today's and not checked.
Building footprints are left out: none is checked against 2002.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import osm_to_blockout as blockout  # noqa: E402

OSM = os.path.join(HERE, "150th_street_osm.json")
STREETS_2002 = os.path.join(ROOT, "source", "geo", "layers", "streets.geojson")
OUTPUT = os.path.join(ROOT, "tools", "data", "whitestone_context.json")
# West of the 150th Street map, from 14th Avenue (under the built maps, so
# roads meet it) to the south edge.
BOX = (-96.0, 64.0, 0.0, 164.0)
# 149th St is drawn as wide as the built street it continues.
WIDTHS = {"149th St": 7.0}
SUFFIXES = {"Street": "St", "Avenue": "Ave", "Road": "Rd", "Parkway": "Pkwy", "Service": "Srv"}
# TIGER 2002's spelling of names whose short form differs from the game's.
AS_2002 = {"Cross Island Pkwy": "Cross Island Pky",
           "Cross Island Pkwy Service Road": "Cross Island Pkwy Srv"}
# The game calls the service road by the parkway's name.
GAME_NAMES = {"Cross Island Pkwy Service Road": "Cross Island Pkwy"}


def short_name(name):
    words = name.split()
    if words[-2:] == ["Service", "Road"]:
        return " ".join(SUFFIXES.get(w, w) for w in words[:-2]) + " Service Road"
    return " ".join(SUFFIXES.get(w, w) for w in words)


def clip_line(points):
    """The parts of a polyline inside BOX."""
    left, top, right, bottom = BOX
    parts, part = [], []
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        t0, t1, dx, dy = 0.0, 1.0, x1 - x0, y1 - y0
        for p, q in ((-dx, x0 - left), (dx, right - x0), (-dy, y0 - top), (dy, bottom - y0)):
            if p == 0:
                if q < 0:
                    t1 = -1.0
            elif p < 0:
                t0 = max(t0, q / p)
            else:
                t1 = min(t1, q / p)
        if t0 >= t1:
            continue
        a, b = (x0 + t0 * dx, y0 + t0 * dy), (x0 + t1 * dx, y0 + t1 * dy)
        if not part or part[-1] != a:
            part = [a]
            parts.append(part)
        part.append(b)
    return parts


def clip_polygon(points):
    left, top, right, bottom = BOX
    for axis, limit, keep in ((0, left, 1), (0, right, -1), (1, top, 1), (1, bottom, -1)):
        out = []
        for i, b in enumerate(points):
            a = points[i - 1]
            a_in, b_in = (a[axis] - limit) * keep >= 0, (b[axis] - limit) * keep >= 0
            if a_in != b_in:
                t = (limit - a[axis]) / (b[axis] - a[axis])
                out.append((a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])))
            if b_in:
                out.append(b)
        points = out
    return points


def rounded(points):
    out = []
    for x, y in points:
        p = [round(x, 1), round(y, 1)]
        if not out or out[-1] != p:
            out.append(p)
    return out


def context():
    with open(OSM) as f:
        elements = json.load(f)["elements"]
    with open(STREETS_2002) as f:
        known = {f_["properties"].get("name") for f_ in json.load(f)["features"]
                 if f_["properties"]["area"] == "whitestone"}
    to_tile = blockout.projection()
    nodes = {e["id"]: e for e in elements if e["type"] == "node"}
    roads, greens = [], []
    for way in sorted((e for e in elements if e["type"] == "way"), key=lambda w: w["id"]):
        tags = way.get("tags", {})
        points = [to_tile(nodes[n]["lat"], nodes[n]["lon"]) for n in way["nodes"] if n in nodes]
        kind = tags.get("highway")
        if kind in blockout.ROAD_WIDTH:
            name = short_name(tags["name"]) if "name" in tags else ""
            verified = AS_2002.get(name, name) in known
            width = WIDTHS.get(name, blockout.ROAD_WIDTH[kind] / blockout.M_PER_TILE)
            for part in clip_line(points):
                part = rounded(part)
                if len(part) > 1:
                    roads.append({"name": GAME_NAMES.get(name, name) if verified else "",
                                  "verified_2002": verified, "width": width, "points": part})
        elif tags.get("natural") in ("wood", "scrub") or tags.get("landuse") == "grass" \
                or tags.get("leisure") == "park":
            part = rounded(clip_polygon(points[:-1]))
            if len(part) > 1 and part[0] == part[-1]:
                part = part[:-1]
            if len(part) > 2:
                greens.append({"wooded": tags.get("natural") is not None,
                               "verified_2002": False, "points": part})
    return {"about": "Generated by tools/osm/osm_to_context.py from OpenStreetMap (c) OpenStreetMap "
                     "contributors, ODbL, with names checked against Census TIGER/Line 2002. Map "
                     "picture only; tiles in Whitestone's shared frame.",
            "greens": greens, "roads": roads}


def main():
    data = context()
    with open(OUTPUT, "w") as f:
        f.write('{\n"about": %s,\n' % json.dumps(data["about"]))
        for key in ("greens", "roads"):
            f.write('"%s": [\n%s\n]%s\n' % (key, ",\n".join("  " + json.dumps(v) for v in data[key]),
                                            "," if key == "greens" else ""))
        f.write("}\n")
    print("%d roads, %d greens" % (len(data["roads"]), len(data["greens"])))


if __name__ == "__main__":
    main()
