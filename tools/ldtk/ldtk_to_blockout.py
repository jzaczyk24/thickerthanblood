#!/usr/bin/env python3
"""Turns the LDtk project back into the blockout files the builders read.

    python3 tools/ldtk/ldtk_to_blockout.py [--project PATH.ldtk] [--out DIR]

Writes <blockout>_blockout.json for every level into --out (default
build/ldtk/blockouts). It never writes tools/data unless asked to. Seams are
derived, not authored: the street table stays the one authority for how maps
join (ADR 0027).
"""
import argparse
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "whitestone"))
import common  # noqa: E402

T = common.TILE


class Invalid(Exception):
    pass


def fields(thing):
    return {f["__identifier"]: f["__value"] for f in thing["fieldInstances"]}


def load_levels(project_path):
    with open(project_path) as f:
        project = json.load(f)
    for level in project["levels"]:
        if level["layerInstances"] is None:
            with open(os.path.join(os.path.dirname(project_path), level["externalRelPath"])) as f:
                level = json.load(f)
        yield level


def read_level(level, map_id, entry):
    import world as whitestone_world
    where = level["identifier"]
    w, h = level["pxWid"] // T, level["pxHei"] // T
    if [w, h] != entry["size"]:
        raise Invalid("%s is %dx%d tiles; the street table says %dx%d" % (where, w, h, *entry["size"]))
    layers = {l["__identifier"]: l for l in level["layerInstances"]}
    meta = json.loads(fields(level)["meta"])

    csv = layers["Ground"]["intGridCsv"]
    rows = []
    for y in range(h):
        row = ""
        for x in range(w):
            value = csv[y * w + x]
            if not 1 <= value <= len(common.GROUND):
                raise Invalid("%s: no ground painted at %d,%d" % (where, x, y))
            row += common.GROUND[value - 1][0]
        rows.append(row)

    footprints = layers["Footprints"]["intGridCsv"]
    cells = {}
    for tile in layers["Solids"]["gridTiles"]:
        x, y = tile["px"][0] // T, tile["px"][1] // T
        if tile["f"] != 0:
            raise Invalid("%s: flipped tile at %d,%d; the builders can't flip" % (where, x, y))
        if (x, y) in cells:
            raise Invalid("%s: stacked tiles at %d,%d" % (where, x, y))
        atlas = [tile["t"] % common.ATLAS_COLUMNS, tile["t"] // common.ATLAS_COLUMNS]
        cells[(x, y)] = [x, y, *atlas, footprints[y * w + x] - 1]
    by = (lambda c: (c[0], c[1])) if meta["solid_order"] == "xy" else (lambda c: (c[1], c[0]))
    solids = [cells[c] for c in sorted(cells, key=by)]
    marked = layers["Barriers"]["intGridCsv"]
    barriers = [[i % w, i // w] for i, value in enumerate(marked) if value]
    for x, y in barriers:
        if (x, y) not in cells:
            raise Invalid("%s: barrier at %d,%d has no solid tile under it" % (where, x, y))

    buildings, spots, props, labels, spawn = [], {}, [], [], None
    for e in layers["Markers"]["entityInstances"]:
        kind, (x, y), values = e["__identifier"], e["px"], fields(e)
        if kind == "Building":
            building = json.loads(values["data"])
            building["bounds"] = [x // T, y // T, (x + e["width"]) // T - 1, (y + e["height"]) // T - 1]
            buildings.append(building)
        elif kind == "Spot":
            name = values["name"]
            if not name or name in spots:
                raise Invalid("%s: spot name %r is empty or used twice" % (where, name))
            spots[name] = [x // T, y // T]
        elif kind == "Prop":
            props.append({"kind": values["kind"], "x": x, "y": y})
        elif kind == "Label":
            label = json.loads(values["data"])
            # LDtk positions are whole pixels: keep the exact traced value
            # unless the marker was moved.
            for axis, px in (("x", x), ("y", y)):
                if round(label[axis] * T) != px:
                    label[axis] = px / T
            labels.append(label)
        elif kind == "PlayerSpawn":
            spawn = [x, y]

    have = {"about": meta["about"], "size": [w, h], "metres_per_tile": meta["metres_per_tile"],
            "ground": rows, "solids": solids, "barriers": barriers,
            "seams": whitestone_world.seams_of(map_id), "props": props, "labels": labels,
            "buildings": buildings, "spots": spots, "player_spawn": spawn,
            "street_centre_x": meta.get("street_centre_x")}
    return {key: have[key] for key in meta["keys"]}, meta["style"]


def convert(project_path, out_dir):
    table = common.street_table()
    by_identifier = {"Map_" + map_id: map_id for map_id in table["maps"]}
    os.makedirs(out_dir, exist_ok=True)
    written = []
    for level in load_levels(project_path):
        map_id = by_identifier.get(level["identifier"])
        if map_id is None:
            raise Invalid("%s is not a map in the street table" % level["identifier"])
        entry = table["maps"][map_id]
        data, style = read_level(level, map_id, entry)
        path = os.path.join(out_dir, entry["blockout"] + "_blockout.json")
        with open(path, "w") as f:
            f.write(common.blockout_text(data, style))
        written.append(path)
    return written


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--project", default=common.PROJECT)
    parser.add_argument("--out", default=os.path.join(common.ROOT, "build", "ldtk", "blockouts"))
    args = parser.parse_args()
    try:
        for path in convert(args.project, args.out):
            print("wrote", os.path.relpath(path, common.ROOT))
    except Invalid as error:
        sys.exit("LDtk import failed: %s" % error)
