#!/usr/bin/env python3
"""Draws the in-game neighborhood map's ground from the LDtk project.

    tools/ttb.sh ldtk map                  writes data/neighborhoods/whitestone_map.png
    python3 tools/ldtk/map_image.py --check

Roads, sidewalks, paths and building footprints come from the LDtk layers;
names, shops, bus stops and story marks still come from the street table and
are drawn over it by NeighborhoodMapPage. --check fails if the committed
image is not what the committed project draws, and warns if the project's
streets differ from the ones the game is built from.
"""
import argparse
import json
import os
import struct
import sys
import tempfile
import zlib

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common  # noqa: E402
import ldtk_to_blockout  # noqa: E402

OUTPUT = os.path.join(common.ROOT, "data", "neighborhoods", "whitestone_map.png")
SCALE = 3  # image pixels per tile; NeighborhoodMapPage assumes nothing about it
CLEAR = (0, 0, 0, 0)
LAWN = (92, 115, 84, 255)
ROAD = (230, 222, 199, 255)
WALK = (178, 172, 156, 255)
PATH = (150, 144, 122, 255)
BUILDING = (136, 92, 80, 255)
ROOF_LINE = (92, 62, 56, 255)
GREEN = (62, 86, 62, 255)
BLOCKED = (69, 87, 76, 255)
GROUND = {".": LAWN, "a": ROAD, "h": ROAD, "l": ROAD, "v": ROAD, "z": ROAD,
          "s": WALK, "R": WALK, "L": WALK, "B": WALK, "T": WALK,
          "p": PATH, "c": PATH, "d": PATH}
HEDGE, WOODS = (2, 8), (7, 5)


def render(project_path):
    """(width, height, rows of RGBA tuples) for the project's maps."""
    table = common.street_table()
    maps = table["maps"]
    left = min(m["origin"][0] for m in maps.values())
    top = min(m["origin"][1] for m in maps.values())
    width = max(m["origin"][0] + m["size"][0] for m in maps.values()) - left
    height = max(m["origin"][1] + m["size"][1] for m in maps.values()) - top
    pixels = [[CLEAR] * (width * SCALE) for _ in range(height * SCALE)]

    with tempfile.TemporaryDirectory() as out:
        for path in ldtk_to_blockout.convert(project_path, out):
            with open(path) as f:
                data = json.load(f)
            entry = next(m for m in maps.values()
                         if path.endswith(os.sep + m["blockout"] + "_blockout.json"))
            ox, oy = entry["origin"][0] - left, entry["origin"][1] - top
            solids = {(s[0], s[1]): s for s in data["solids"]}
            for y, row in enumerate(data["ground"]):
                for x, code in enumerate(row):
                    colour = GROUND[code]
                    solid = solids.get((x, y))
                    edge = False
                    if solid and [solid[2], solid[3]] != common.BARRIER:
                        owner = solid[4]
                        if owner >= 0:
                            colour = BUILDING
                            edge = any(solids.get(n, [0, 0, 0, 0, -1])[4] != owner
                                       for n in ((x, y + 1), (x + 1, y)))
                        else:
                            colour = GREEN if code == "." else BLOCKED
                    for dy in range(SCALE):
                        for dx in range(SCALE):
                            line = edge and (
                                (dy == SCALE - 1 and solids.get((x, y + 1), [0, 0, 0, 0, -1])[4] != solid[4])
                                or (dx == SCALE - 1 and solids.get((x + 1, y), [0, 0, 0, 0, -1])[4] != solid[4]))
                            pixels[(oy + y) * SCALE + dy][(ox + x) * SCALE + dx] = ROOF_LINE if line else colour
    return width * SCALE, height * SCALE, pixels


def raw(pixels):
    return b"".join(b"\0" + bytes(c for p in row for c in p) for row in pixels)


def write_png(path, width, height, pixels):
    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw(pixels), 9)) + chunk(b"IEND", b""))


def committed_raw(path):
    """The committed image's pixel stream (compressed bytes differ by zlib version)."""
    with open(path, "rb") as f:
        data = f.read()
    at, body = 8, b""
    while at < len(data):
        length, kind = struct.unpack(">I4s", data[at:at + 8])
        if kind == b"IDAT":
            body += data[at + 8:at + 8 + length]
        at += length + 12
    return zlib.decompress(body)


def check():
    _w, _h, drawn = render(common.PROJECT)
    if raw(drawn) != committed_raw(OUTPUT):
        print("ldtk: the map screen image is out of date; run tools/ttb.sh ldtk map", file=sys.stderr)
        return 1
    import blockout_to_ldtk
    with tempfile.TemporaryDirectory() as temp:
        fresh = os.path.join(temp, "whitestone.ldtk")
        blockout_to_ldtk.seed(fresh)
        if render(fresh)[2] != drawn:
            print("ldtk: WARNING: the map screen (from LDtk) no longer matches the streets in tools/data")
    return 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    if parser.parse_args().check:
        sys.exit(check())
    write_png(OUTPUT, *render(common.PROJECT))
    print("wrote", os.path.relpath(OUTPUT, common.ROOT))
