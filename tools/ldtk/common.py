"""Shared pieces of the LDtk evaluation (ADR 0036). Standard library only."""
import json
import os
import uuid

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
DATA = os.path.join(ROOT, "tools", "data")
PROJECT = os.path.join(ROOT, "source", "levels", "whitestone.ldtk")
TILES_PNG = os.path.join(ROOT, "assets", "placeholder", "tiles", "street_tiles.png")
TILE = 32
ATLAS_COLUMNS, ATLAS_ROWS = 8, 9
BARRIER = [6, 5]  # tools/whitestone/world.py

# Ground codes of the blockouts, in IntGrid value order (value = index + 1).
# Append only: renumbering would repaint every saved level.
GROUND = [
    (".", "lawn", "#6B8E4E"), ("s", "sidewalk", "#B8B4AA"), ("a", "asphalt", "#4A4A50"),
    ("h", "centre_line", "#C9B037"), ("B", "ground_B", "#8C7B6A"), ("T", "ground_T", "#A38F7A"),
    ("l", "lane_line", "#D8D8D0"), ("R", "kerb_R", "#8F8A82"), ("L", "kerb_L", "#9C968C"),
    ("v", "crossing_v", "#E0E0E0"), ("z", "crossing_z", "#D0D0D8"), ("p", "path", "#C2A878"),
    ("c", "concrete", "#999999"), ("d", "dirt", "#7A5C3E"),
]


def street_table():
    with open(os.path.join(DATA, "whitestone_streets.json")) as f:
        return json.load(f)


def iid(*parts):
    """A stable instance id, so seeding twice gives the same bytes."""
    return str(uuid.uuid5(uuid.NAMESPACE_URL, "ttb-ldtk/" + "/".join(str(p) for p in parts)))


def blockout_text(out, style):
    """The blockout JSON exactly as its generator writes it: "indent" is
    tools/whitestone/, "rows" is tools/osm/osm_to_blockout.py."""
    if style == "indent":
        return json.dumps(out, indent=1) + "\n"
    lines = []
    for key, value in out.items():
        if isinstance(value, list):
            body = "[\n" + ",\n".join("  " + json.dumps(v) for v in value) + "\n]"
        else:
            body = json.dumps(value)
        lines.append("%s: %s" % (json.dumps(key), body))
    return "{\n" + ",\n".join(lines) + "\n}\n"
