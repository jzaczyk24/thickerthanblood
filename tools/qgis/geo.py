#!/usr/bin/env python3
"""Loads, checks and exports the geographic reference layers. Standard library only.

    python3 tools/qgis/geo.py validate
    python3 tools/qgis/geo.py export
    python3 tools/qgis/geo.py scrub     after saving the project from the QGIS app
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LAYER_DIR = os.path.join(ROOT, "source", "geo", "layers")
SOURCES = os.path.join(ROOT, "source", "geo", "sources.json")
OUT_DIR = os.path.join(ROOT, "tools", "data", "geo")

# Layer id -> geometry types it may hold. Order is the order in the QGIS project (top first).
LAYERS = {
    "story_locations": {"Point"},
    "substory_locations": {"Point"},
    "arrivals_departures": {"Point"},
    "landmarks": {"Point"},
    "reference_locations": {"Point"},
    "transportation": {"Point", "LineString", "MultiLineString"},
    "boundaries": {"Polygon", "MultiPolygon"},
    "land_use": {"Polygon", "MultiPolygon"},
    "streets": {"LineString", "MultiLineString"},
}
AREAS = ["whitestone", "flushing", "astoria", "long_island_city", "jackson_heights", "jamaica", "malba"]
# Large dataset layers: read them directly, they are not copied into the export.
BULK = ("land_use", "streets")
# The six areas James asked for; Malba is one estate and has no boundary polygon.
PLAYABLE = AREAS[:6]
FIELDS = ["id", "name", "area", "kind", "basis", "source", "verified_2002", "note"]
# canon: the story bible names it. design: chosen for the game. source: taken from a dataset.
BASIS = {"canon", "design", "source"}
# yes: a dated source shows it in 2002. no: not checked. fictional: not a real place.
# changed: known to differ today from 2002; the note says how.
VERIFIED = {"yes", "no", "fictional", "changed"}
BBOX = (-73.97, 40.69, -73.77, 40.81)


def layer_path(layer):
    return os.path.join(LAYER_DIR, layer + ".geojson")


def load(layer):
    with open(layer_path(layer), encoding="utf-8") as f:
        return json.load(f)


def load_sources():
    with open(SOURCES, encoding="utf-8") as f:
        return json.load(f)["sources"]


def dump_collection(features, head):
    """One feature per line, so a change reads as a one-line diff."""
    lines = ",\n".join(json.dumps(f, ensure_ascii=False, sort_keys=True) for f in features)
    fields = "".join(f"{json.dumps(k)}: {json.dumps(v)},\n" for k, v in head.items())
    return "{\n" + fields + '"features": [\n' + lines + "\n]\n}\n"


def save(layer, features):
    with open(layer_path(layer), "w", encoding="utf-8", newline="\n") as f:
        f.write(dump_collection(features, {"type": "FeatureCollection", "name": layer}))


def points(coords):
    if coords and isinstance(coords[0], (int, float)):
        yield coords
    else:
        for c in coords:
            yield from points(c)


def validate():
    errors = []
    try:
        sources = load_sources()
    except (OSError, ValueError, KeyError) as e:
        return [f"sources.json: {e}"]
    for key, s in sources.items():
        for field in ("title", "date", "retrieved", "license", "committed", "url"):
            if field not in s:
                errors.append(f"sources.json: {key} has no '{field}'")
    seen = {}
    bounded = set()
    for layer, kinds in LAYERS.items():
        try:
            data = load(layer)
        except (OSError, ValueError) as e:
            errors.append(f"{layer}: {e}")
            continue
        for index, feature in enumerate(data.get("features", [])):
            p = feature.get("properties") or {}
            where = f"{layer}: {p.get('id') or 'feature %d' % index}"
            missing = [k for k in FIELDS if k not in p or (k != "note" and k != "name" and not p[k])]
            if missing:
                errors.append(f"{where} is missing {', '.join(missing)}")
                continue
            if p["id"] in seen:
                errors.append(f"{where} repeats an id from {seen[p['id']]}")
            seen[p["id"]] = layer
            if p["area"] not in AREAS:
                errors.append(f"{where}: unknown area {p['area']}")
            if p["basis"] not in BASIS:
                errors.append(f"{where}: basis must be one of {sorted(BASIS)}")
            if p["verified_2002"] not in VERIFIED:
                errors.append(f"{where}: verified_2002 must be one of {sorted(VERIFIED)}")
            if p["source"] not in sources:
                errors.append(f"{where}: source '{p['source']}' is not in sources.json")
            elif not sources[p["source"]].get("committed"):
                errors.append(f"{where}: source '{p['source']}' may not be committed")
            elif p["verified_2002"] in ("yes", "changed") and not sources[p["source"]].get("shows_2002"):
                evidence = p.get("evidence", "")
                if evidence not in sources or not sources[evidence].get("shows_2002"):
                    errors.append(f"{where}: verified_2002 '{p['verified_2002']}' needs a source that shows 2002")
            if p["verified_2002"] == "changed" and not p["note"]:
                errors.append(f"{where}: 'changed' needs a note")
            geometry = feature.get("geometry") or {}
            if geometry.get("type") not in kinds:
                errors.append(f"{where}: geometry {geometry.get('type')} not allowed here")
                continue
            for x, y in points(geometry["coordinates"]):
                if not (BBOX[0] <= x <= BBOX[2] and BBOX[1] <= y <= BBOX[3]):
                    errors.append(f"{where}: point {x}, {y} is outside Queens")
                    break
            if layer == "boundaries" and p["kind"] == "playable_boundary":
                bounded.add(p["area"])
    errors += [f"boundaries: no playable_boundary for {a}" for a in PLAYABLE if a not in bounded]
    return errors


def project_path():
    return os.path.join(ROOT, "source", "geo", "queens_2002.qgs")


def scrub(ids=None):
    """QGIS stamps the saver's account name and the time into a project; the repository is public."""
    with open(project_path(), encoding="utf-8") as f:
        text = f.read()
    for random_id, stable in (ids or {}).items():  # QGIS names new layers with a random id
        text = text.replace(random_id, stable)
    text = re.sub(r' (saveDateTime|saveUser|saveUserFull)="[^"]*"', r' \1=""', text)
    for tag in ("author", "creation"):
        text = re.sub(f"<{tag}>[^<]*</{tag}>", f"<{tag}></{tag}>", text)
    with open(project_path(), "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def check_project():
    """A project saved from the QGIS app carries the saver's name and local paths."""
    try:
        with open(project_path(), encoding="utf-8") as f:
            text = f.read()
    except OSError:
        return ["source/geo/queens_2002.qgs is missing: run tools/ttb.sh qgis project"]
    if re.search(r'saveUser(Full)?="[^"]|<author>[^<]|/Users/|/home/', text):
        return ["source/geo/queens_2002.qgs holds a user name or local path: run tools/ttb.sh qgis scrub"]
    return []


def export_text():
    """The merged reference file every other tool reads. Streets are left in their layer."""
    features = []
    for layer in LAYERS:
        if layer in BULK:
            continue
        for f in load(layer)["features"]:
            features.append({"type": "Feature", "geometry": f["geometry"],
                             "properties": dict(f["properties"], layer=layer)})
    features.sort(key=lambda f: (f["properties"]["layer"], f["properties"]["id"]))
    names = {}
    for f in load("streets")["features"]:
        p = f["properties"]
        if p["name"] and p["kind"].startswith("road_"):
            names.setdefault(p["area"], set()).add(p["name"])
    return dump_collection(features, {
        "type": "FeatureCollection",
        "about": "Generated by tools/ttb.sh qgis export from source/geo/. Do not edit. "
                 "WGS84 longitude, latitude. Includes data (c) OpenStreetMap contributors, ODbL.",
        "areas": AREAS,
        "sources": load_sources(),
        "layers_not_merged": {k: f"source/geo/layers/{k}.geojson" for k in BULK},
        "street_names": {a: sorted(n) for a, n in sorted(names.items())},
    })


def export_path():
    return os.path.join(OUT_DIR, "queens_2002.geojson")


def main(argv):
    command = argv[1] if len(argv) > 1 else ""
    if command not in ("validate", "export", "scrub"):
        print(__doc__)
        return 2
    if command == "scrub":
        scrub()
        return 0
    errors = validate() + (check_project() if command == "validate" else [])
    if command == "export" and not errors:
        with open(export_path(), "w", encoding="utf-8", newline="\n") as f:
            f.write(export_text())
        print("wrote", os.path.relpath(export_path(), ROOT))
    elif command == "validate" and not errors:
        try:
            with open(export_path(), encoding="utf-8") as f:
                current = f.read()
        except OSError:
            current = ""
        if current != export_text():
            errors.append("tools/data/geo/queens_2002.geojson is stale: run tools/ttb.sh qgis export")
    for e in errors[:50]:
        print("error:", e)
    print(f"geo {command}: {len(errors)} error(s)")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
