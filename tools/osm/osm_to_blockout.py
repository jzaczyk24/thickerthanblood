#!/usr/bin/env python3
"""Converts an OpenStreetMap extract of 150th Street into a tile blockout.

    python3 tools/osm/osm_to_blockout.py tools/osm/150th_street_osm.json tools/data/150th_street_blockout.json

Standard library only. The input is an OSM API `map.json` extract (data (c)
OpenStreetMap contributors, ODbL). The output is read by
tools/build_150th_street.gd. Frame: 150th Street is straightened to run
straight up the screen (the local street grid is rotated about 16 degrees from
true north), 1 tile = 2 m, 12th Road and 150th Street meet at tile (32, 9).
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "whitestone"))
sys.dont_write_bytecode = True
import world  # noqa: E402

TILE_PX = 32  # pixels per tile in the game (ADR 0004)

W, H = 64, 164
CX, Y0 = 32, 9                      # 150th St centre line is the x=31/32 boundary
M_PER_TILE = 2.0
ORIGIN = (40.789785, -73.814183)    # 150th St x 12th Rd
AXIS_END = (40.7875, -73.8133)      # 150th St x Cross Island Pkwy north service road

# Roadway widths in metres, by OSM highway type.
# Curb-to-curb, parking lanes included; OSM only has centre lines.
ROAD_WIDTH = {"tertiary": 14, "residential": 11, "secondary": 10, "secondary_link": 6,
              "primary": 11, "motorway": 11, "motorway_link": 6}
SIDEWALK_WIDTH = 4.5
CROSSING_WIDTH = 3.0
SERVICE_WIDTH = 5.0
# Hand-placed art and doors are lined up with these footprints as traced:
# Freddy's (James's corner building). See tools/build_150th_street.gd.
AS_TRACED = {284640453}
# Furniture this close to an edge a street carries on through moves in.
EDGE_CLEAR_TILES = 4

# Ground legend (see tools/build_150th_street.gd for the atlas mapping).
GRASS, SIDEWALK, ASPHALT, PARKING, CONCRETE = ".", "s", "a", "p", "c"


def projection():
    """(lat, lon) to tiles in Whitestone's shared frame."""
    k = 111320 * math.cos(math.radians(ORIGIN[0]))
    def xy(lat, lon):
        return ((lon - ORIGIN[1]) * k, (lat - ORIGIN[0]) * 110574)
    ax = xy(*AXIS_END)
    length = math.hypot(*ax)
    ux, uy = ax[0] / length, ax[1] / length
    def to_tile(lat, lon):
        x, y = xy(lat, lon)
        along, side = x * ux + y * uy, x * uy - y * ux   # side > 0 is west
        return (CX - side / M_PER_TILE, Y0 + along / M_PER_TILE)
    return to_tile


def main(src, dst):
    osm = json.load(open(src))["elements"]
    nodes = {e["id"]: e for e in osm if e["type"] == "node"}
    ways = [e for e in osm if e["type"] == "way"]

    to_tile = projection()
    def way_pts(w):
        return [to_tile(nodes[n]["lat"], nodes[n]["lon"]) for n in w["nodes"] if n in nodes]

    ground = [[GRASS] * W for _ in range(H)]
    solid = {}                        # (x, y) -> [atlas_x, atlas_y]
    road_of = {}                      # (x, y) -> road name, for centre lines
    bridge = set()

    def cells_near_line(pts, half_tiles):
        out = set()
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            lo_x, hi_x = int(min(x0, x1) - half_tiles - 1), int(max(x0, x1) + half_tiles + 1)
            lo_y, hi_y = int(min(y0, y1) - half_tiles - 1), int(max(y0, y1) + half_tiles + 1)
            dx, dy = x1 - x0, y1 - y0
            seg = dx * dx + dy * dy or 1e-9
            for cy in range(max(0, lo_y), min(H, hi_y + 1)):
                for cx in range(max(0, lo_x), min(W, hi_x + 1)):
                    px, py = cx + 0.5, cy + 0.5
                    t = max(0.0, min(1.0, ((px - x0) * dx + (py - y0) * dy) / seg))
                    if math.hypot(px - (x0 + t * dx), py - (y0 + t * dy)) <= half_tiles:
                        out.add((cx, cy))
        return out

    def cells_in_polygon(pts):
        out = set()
        if len(pts) < 3:
            return out
        xs, ys = [p[0] for p in pts], [p[1] for p in pts]
        for cy in range(max(0, int(min(ys))), min(H, int(max(ys)) + 1)):
            for cx in range(max(0, int(min(xs))), min(W, int(max(xs)) + 1)):
                px, py, inside = cx + 0.5, cy + 0.5, False
                for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
                    if (y0 > py) != (y1 > py) and px < x0 + (py - y0) * (x1 - x0) / (y1 - y0):
                        inside = not inside
                if inside:
                    out.add((cx, cy))
        if not out:
            c = (int(sum(xs) / len(xs)), int(sum(ys) / len(ys)))
            if 0 <= c[0] < W and 0 <= c[1] < H:
                out.add(c)
        return out

    def paint(cells, code):
        for (x, y) in cells:
            ground[y][x] = code

    t_of = lambda w: w.get("tags", {})
    # 1. Areas: parking lots, then the sunken parkway and wooded embankments (solid).
    for w in ways:
        t = t_of(w)
        if t.get("amenity") == "parking":
            paint(cells_in_polygon(way_pts(w)), PARKING)
    # 2. Sidewalks, then service roads and driveways.
    for w in ways:
        t = t_of(w)
        if t.get("footway") == "sidewalk":
            cells = cells_near_line(way_pts(w), SIDEWALK_WIDTH / M_PER_TILE / 2 + 0.25)
            paint(cells, SIDEWALK)
            if t.get("bridge") == "yes":
                bridge.update(cells)
    for w in ways:
        t = t_of(w)
        if t.get("highway") == "service":
            code = PARKING if t.get("service") == "parking_aisle" else CONCRETE
            paint(cells_near_line(way_pts(w), SERVICE_WIDTH / M_PER_TILE / 2), code)
    # 3. Roads.
    parkway = set()
    for w in ways:
        t = t_of(w)
        kind = t.get("highway")
        if kind not in ROAD_WIDTH:
            continue
        cells = cells_near_line(way_pts(w), ROAD_WIDTH[kind] / M_PER_TILE / 2)
        if kind.startswith("motorway"):
            parkway.update(cells)
            continue
        paint(cells, ASPHALT)
        for c in cells:
            road_of[c] = t.get("name", kind)
        if t.get("bridge") == "yes":
            bridge.update(cells)
    # 4. Crossings over roads.
    crossings = []
    for w in ways:
        if t_of(w).get("footway") != "crossing":
            continue
        pts = way_pts(w)
        (x0, y0), (x1, y1) = pts[0], pts[-1]
        bars = "v" if abs(x1 - x0) > abs(y1 - y0) else "z"   # bars run along the traffic
        cells = [(x, y) for (x, y) in cells_near_line(pts, CROSSING_WIDTH / M_PER_TILE / 2)
                 if ground[y][x] == ASPHALT]
        if bars == "v" and cells:
            # On the rotated grid a crossing can staircase over two rows that
            # mostly overlap, and read as two half-shifted crosswalks: keep
            # the fuller row. Slanted crossings (little overlap) stay.
            rows = sorted({y for (_, y) in cells})
            if len(rows) == 2:
                top, low = ({x for (x, y) in cells if y == row} for row in rows)
                if top != low and len(top & low) >= 4:
                    full = rows[1] if len(low) >= len(top) else rows[0]
                    cells = [(x, y) for (x, y) in cells if y == full]
        crossings.extend((x, y, bars) for (x, y) in cells)
    # 5. Centre lines on the two-way grid streets.
    for (x, y), name in road_of.items():
        if ground[y][x] != ASPHALT:
            continue
        if name == "150th Street" and x == CX - 1:
            ground[y][x] = "l"
    for name in ("12th Road", "14th Avenue"):
        for w in ways:
            if t_of(w).get("name") != name or t_of(w).get("highway") not in ROAD_WIDTH:
                continue
            pts = way_pts(w)
            for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
                for x in range(max(0, int(min(x0, x1))), min(W, int(max(x0, x1)) + 1)):
                    if x1 == x0:
                        continue
                    yc = y0 + (x + 0.5 - x0) * (y1 - y0) / (x1 - x0)
                    row = round(yc) - 1
                    if 0 <= row < H and ground[row][x] == ASPHALT and road_of.get((x, row)) == name:
                        ground[row][x] = "h"
    for (x, y, bars) in crossings:
        ground[y][x] = bars
    # 6. Kerbs: sidewalk next to roadway.
    road_codes = set("alhvz")
    kerbed = [row[:] for row in ground]
    for y in range(H):
        for x in range(W):
            if ground[y][x] != SIDEWALK:
                continue
            right = x + 1 < W and ground[y][x + 1] in road_codes
            left = x > 0 and ground[y][x - 1] in road_codes
            below = y + 1 < H and ground[y + 1][x] in road_codes
            above = y > 0 and ground[y - 1][x] in road_codes
            kerbed[y][x] = "R" if right else "L" if left else "B" if below else "T" if above else SIDEWALK
    ground = kerbed

    # Solids: parkway lanes (below grade), woods, retaining walls, pools, then buildings.
    for c in parkway:
        if c not in bridge and ground[c[1]][c[0]] not in road_codes | set("RLBTs"):
            solid[c] = [7, 5]
    for w in ways:
        t = t_of(w)
        if t.get("natural") in ("wood", "scrub"):
            for c in cells_in_polygon(way_pts(w)):
                if c not in solid and c not in bridge and ground[c[1]][c[0]] == GRASS:
                    solid[c] = [2, 8]
        if t.get("barrier") in ("retaining_wall", "wall", "fence"):
            for c in cells_near_line(way_pts(w), 0.5):
                if c not in bridge and ground[c[1]][c[0]] in (GRASS, PARKING, CONCRETE):
                    solid[c] = [6, 5]
        if t.get("leisure") == "swimming_pool":
            for c in cells_in_polygon(way_pts(w)):
                solid[c] = [1, 8]
    # Bridge railings: bridge edge cells next to the parkway.
    for (x, y) in list(bridge):
        for nx in (x - 1, x + 1):
            if (nx, y) in solid and solid[(nx, y)][0] in (7, 2) and (nx, y) not in bridge:
                solid[(nx, y)] = [6, 5]

    # POIs (named shops and amenities), used to colour buildings and as reference labels.
    pois = []
    for n in nodes.values():
        t = n.get("tags", {})
        what = t.get("shop") or t.get("amenity")
        if not what or what in ("bicycle_parking", "post_box", "parking"):
            continue
        x, y = to_tile(n["lat"], n["lon"])
        if 0 <= x < W and 0 <= y < H:
            pois.append(dict(x=round(x, 1), y=round(y, 1), kind=("shop: " if "shop" in t else "") + what,
                             name=t.get("name", "")))
    for w in ways:
        t = t_of(w)
        if t.get("amenity") in ("cafe", "restaurant", "school", "library") and "name" in t:
            pts = way_pts(w)
            x, y = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
            if 0 <= x < W and 0 <= y < H:
                pois.append(dict(x=round(x, 1), y=round(y, 1), kind=t["amenity"], name=t["name"]))

    FOOD = {"restaurant", "cafe", "fast_food", "ice_cream", "bar", "pub"}
    CIVIC = {"post_office", "place_of_worship", "library", "school", "fire_station", "townhall"}
    PALETTE_ROW = {"residential_a": 1, "retail": 2, "civic": 3, "residential_b": 4, "food": 6, "outbuilding": 7}
    buildings = []
    # Whose ground is whose, so tidying one building never grows into the next.
    footprints = {w["id"]: cells_in_polygon(way_pts(w)) for w in ways if "building" in t_of(w)}
    for w in ways:
        t = t_of(w)
        if "building" not in t:
            continue
        pts = way_pts(w)
        cells = {c for c in cells_in_polygon(pts) if c not in solid and ground[c[1]][c[0]] not in road_codes | set("RLBTs")}
        if not cells:
            continue
        others = set().union(*(f for i, f in footprints.items() if i != w["id"]))
        inside = [p for p in pois if (int(p["x"]), int(p["y"])) in cells]
        kinds = {p["kind"].replace("shop: ", "") for p in inside}
        height = float(t.get("height", "6") or 6)
        if kinds & CIVIC or t.get("amenity") in CIVIC:
            palette = "civic"
        elif kinds & FOOD or t.get("amenity") in FOOD:
            palette = "food"
        elif inside or t["building"] in ("retail", "commercial"):
            palette = "retail"
        elif height < 4.6 and "addr:housenumber" not in t:
            palette = "outbuilding"
        else:
            palette = "residential_a" if w["id"] % 2 else "residential_b"
        row = PALETTE_ROW[palette]
        if w["id"] not in AS_TRACED:
            cells = world.tidy_footprint(
                cells, lambda c: 0 <= c[0] < W and 0 <= c[1] < H and c not in solid and c not in others
                and ground[c[1]][c[0]] == GRASS, palette == "outbuilding")
            if not cells:
                continue
        for (x, y) in cells:
            col = 0
            if (x, y + 1) not in cells:
                col = 2 if x % 2 else 1
            solid[(x, y)] = [col, row, len(buildings)]
        addr = (t.get("addr:housenumber", "") + " " + t.get("addr:street", "")).strip()
        xs = [c[0] for c in cells]
        ys = [c[1] for c in cells]
        buildings.append(dict(osm_id=w["id"], palette=palette, cells=len(cells), address=addr,
                              height_m=height, uses=sorted(kinds),
                              bounds=[min(xs), min(ys), max(xs), max(ys)]))

    # Street furniture props.
    props = []
    for n in nodes.values():
        t = n.get("tags", {})
        x, y = to_tile(n["lat"], n["lon"])
        if not (0 <= x < W and 0 <= y < H):
            continue
        kind = None
        if t.get("highway") == "bus_stop":
            kind = "bus_stop"
        elif t.get("highway") == "traffic_signals":
            kind = "traffic_signal"
        elif t.get("amenity") == "bicycle_parking":
            kind = "bike_rack"
        elif t.get("amenity") == "post_box":
            kind = "mailbox"
        elif t.get("emergency") == "fire_hydrant":
            kind = "hydrant"
        elif t.get("highway") == "street_lamp":
            kind = "street_lamp"
        if kind:
            # OSM puts stops and signals at the kerb line; move them onto the nearest sidewalk.
            cell = (int(x), int(y))
            best = None
            for r in range(0, 4):
                for dy in range(-r, r + 1):
                    for dx in range(-r, r + 1):
                        c = (cell[0] + dx, cell[1] + dy)
                        if 0 <= c[0] < W and 0 <= c[1] < H and c not in solid and ground[c[1]][c[0]] in "sRLBT":
                            d = math.hypot(c[0] + 0.5 - x, c[1] + 0.5 - y)
                            if best is None or d < best[0]:
                                best = (d, c)
                if best:
                    break
            if best is None:
                continue
            c = best[1]
            if kind == "bike_rack":
                c = (min(max(c[0], EDGE_CLEAR_TILES), W - 1 - EDGE_CLEAR_TILES), c[1])
            props.append(dict(kind=kind, x=c[0] * TILE_PX + TILE_PX // 2, y=c[1] * TILE_PX + TILE_PX * 3 // 4))

    barriers = world.seal_edges("150th", ground, solid)
    out = dict(
        about="150th Street, Whitestone, Queens: 12th Road to the Cross Island Parkway. Generated by "
              "tools/osm/osm_to_blockout.py from OpenStreetMap (c) OpenStreetMap contributors, ODbL. "
              "1 tile = 2 m; the street grid is rotated about 16 degrees so 150th Street runs straight up.",
        size=[W, H], street_centre_x=CX, metres_per_tile=M_PER_TILE,
        player_spawn=[(CX - 4) * TILE_PX + TILE_PX // 2, 15 * TILE_PX + TILE_PX * 3 // 4],
        ground=["".join(r) for r in ground],
        barriers=barriers,
        seams=world.seams_of("150th"),
        solids=[[x, y, a[0], a[1], a[2] if len(a) > 2 else -1] for (x, y), a in sorted(solid.items(), key=lambda kv: (kv[0][1], kv[0][0]))],
        props=sorted(props, key=lambda p: (p["y"], p["x"])),
        labels=sorted(pois, key=lambda p: (p["y"], p["x"])),
        buildings=sorted(buildings, key=lambda b: b["osm_id"]),
    )
    # One list entry per line keeps diffs readable without 20k-line files.
    with open(dst, "w") as f:
        f.write("{\n")
        keys = list(out)
        for i, key in enumerate(keys):
            value = out[key]
            f.write("%s: " % json.dumps(key))
            if isinstance(value, list):
                f.write("[\n" + ",\n".join("  " + json.dumps(v) for v in value) + "\n]")
            else:
                f.write(json.dumps(value))
            f.write(",\n" if i < len(keys) - 1 else "\n")
        f.write("}\n")
    print(f"{len(buildings)} buildings, {len(solid)} solid cells, {len(props)} props, {len(pois)} labels")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
