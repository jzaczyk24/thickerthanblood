#!/usr/bin/env python3
"""Rebuilds the two layers that come from public datasets. Standard library only; needs network.

    tools/ttb.sh qgis fetch

streets:  US Census TIGER/Line 2002, Queens (public domain). Period names and topology;
          positions can be off by tens of metres.
land_use: NYC PLUTO tax lots (NYC Open Data), summarised by tax block. TODAY's lots; each
          block records how many of its lots were built after 2002.

Both are clipped to the boundaries layer, so run this again after moving a boundary.
"""
import io
import json
import math
import urllib.parse
import urllib.request
import zipfile
from collections import Counter

import geo

TIGER = "https://www2.census.gov/geo/tiger/TIGER2002/36_ny/tgr36081.zip"
PLUTO = "https://data.cityofnewyork.us/resource/64uk-42ks.json"
MARGIN = 0.0012  # degrees, about 100 m
# PLUTO LandUse codes.
USE = {1: "residential", 2: "residential", 3: "residential", 4: "mixed", 5: "commercial",
       6: "industrial", 7: "transport_utility", 8: "public", 9: "open_space", 10: "parking",
       11: "vacant"}


def get(url):
    with urllib.request.urlopen(url, timeout=300) as response:
        return response.read()


def boundaries():
    return {f["properties"]["area"]: f["geometry"]["coordinates"][0]
            for f in geo.load("boundaries")["features"]
            if f["properties"]["kind"] == "playable_boundary"}


def near(point, ring):
    """Inside the ring, or within MARGIN of its edge."""
    x, y = point
    inside = False
    for (x0, y0), (x1, y1) in zip(ring, ring[1:] + ring[:1]):
        if (y0 > y) != (y1 > y) and x < x0 + (y - y0) * (x1 - x0) / (y1 - y0):
            inside = not inside
        dx, dy = x1 - x0, y1 - y0
        t = max(0.0, min(1.0, ((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy or 1e-12)))
        if math.hypot(x - x0 - t * dx, y - y0 - t * dy) <= MARGIN:
            return True
    return inside


def coord(text):
    return int(text) / 1e6


def streets(areas):
    with zipfile.ZipFile(io.BytesIO(get(TIGER))) as z:
        def records(suffix):
            name = next(n for n in z.namelist() if n.upper().endswith("." + suffix))
            return z.read(name).decode("latin-1").splitlines()

        shapes = {}
        for r in records("RT2"):
            tlid, order = r[5:15].strip(), int(r[15:18])
            pairs = [(coord(r[i:i + 10]), coord(r[i + 10:i + 19])) for i in range(18, 208, 19)]
            shapes.setdefault(tlid, {})[order] = [p for p in pairs if p != (0, 0)]
        features = []
        for r in records("RT1"):
            cfcc = r[55:58]
            # A1-A4 and A6 are roads and ramps, B is rail. Paths, driveways and water are left out.
            if not (cfcc[0] == "B" or (cfcc[0] == "A" and cfcc[1] in "012346")):
                continue
            tlid = r[5:15].strip()
            line = [(coord(r[190:200]), coord(r[200:209]))]
            for order in sorted(shapes.get(tlid, {})):
                line += shapes[tlid][order]
            line.append((coord(r[209:219]), coord(r[219:228])))
            name = " ".join(p for p in (r[17:19].strip(), r[19:49].strip(), r[49:53].strip(),
                                        r[53:55].strip()) if p)
            for area, ring in sorted(areas.items()):
                if any(near(p, ring) for p in line):
                    features.append({"type": "Feature", "geometry": {
                        "type": "LineString", "coordinates": [list(p) for p in line]}, "properties": {
                        "id": f"{area}:tiger{tlid}", "name": name, "area": area,
                        "kind": ("rail_" if cfcc[0] == "B" else "road_") + cfcc,
                        "basis": "source", "source": "census_tiger_2002",
                        "verified_2002": "yes", "note": ""}})
    features.sort(key=lambda f: f["properties"]["id"])
    geo.save("streets", features)
    print(f"{len(features)} street and rail segments from TIGER 2002")


def hull(points):
    points = sorted(set(points))
    if len(points) < 3:
        return []

    def half(seq):
        out = []
        for p in seq:
            while len(out) > 1 and ((out[-1][0] - out[-2][0]) * (p[1] - out[-2][1])
                                    - (out[-1][1] - out[-2][1]) * (p[0] - out[-2][0])) <= 0:
                out.pop()
            out.append(p)
        return out[:-1]

    ring = half(points) + half(points[::-1])
    return ring + ring[:1] if len(ring) > 2 else []


def land_use(areas):
    features, versions = [], set()
    for area, ring in sorted(areas.items()):
        xs, ys = [p[0] for p in ring], [p[1] for p in ring]
        where = (f"borough='QN' AND latitude between {min(ys)} and {max(ys)} "
                 f"AND longitude between {min(xs)} and {max(xs)}")
        query = urllib.parse.urlencode({"$where": where, "$limit": 50000, "$order": "bbl",
                                        "$select": "block,landuse,yearbuilt,latitude,longitude,version"})
        blocks = {}
        for lot in json.loads(get(f"{PLUTO}?{query}")):
            point = (round(float(lot["longitude"]), 6), round(float(lot["latitude"]), 6))
            if near(point, ring):
                blocks.setdefault(int(float(lot["block"])), []).append((point, lot))
                versions.add(lot.get("version", ""))
        for block, lots in sorted(blocks.items()):
            outline = hull([p for p, _ in lots])
            if not outline:
                continue
            uses = Counter(USE.get(int(lot.get("landuse") or 0), "unknown") for _, lot in lots)
            newer = sum(1 for _, lot in lots if int(float(lot.get("yearbuilt") or 0)) > 2002)
            mix = ", ".join(f"{n} {k}" for k, n in sorted(uses.items(), key=lambda kv: (-kv[1], kv[0])))
            features.append({"type": "Feature", "geometry": {
                "type": "Polygon", "coordinates": [[list(p) for p in outline]]}, "properties": {
                "id": f"use:{area}:block{block}", "name": "", "area": area,
                "kind": max(sorted(uses), key=uses.get), "basis": "source", "source": "nyc_pluto",
                "verified_2002": "no", "lots": len(lots), "built_after_2002": newer,
                "note": f"Today's lots: {mix}. {newer} of {len(lots)} built after 2002."}})
    geo.save("land_use", features)
    print(f"{len(features)} tax blocks from PLUTO {', '.join(sorted(versions))}")


def main():
    areas = boundaries()
    streets(areas)
    land_use(areas)


if __name__ == "__main__":
    main()
