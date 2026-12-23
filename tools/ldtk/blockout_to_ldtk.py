#!/usr/bin/env python3
"""Seeds the LDtk evaluation project from the checked-in Whitestone blockouts.

    python3 tools/ldtk/blockout_to_ldtk.py [--out PATH.ldtk] [--force]

One LDtk world, one level per map, placed where the street table puts it.
This is a one-time seed: it refuses to overwrite a project unless --force,
so hand edits made in LDtk are not lost by accident.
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
TILESET_UID = 1
LAYERS = {"Reference": (10, "Entities"), "Markers": (11, "Entities"),
          "Footprints": (12, "IntGrid"), "Solids": (13, "Tiles"), "Ground": (14, "IntGrid"),
          "Barriers": (15, "IntGrid")}
# name: (uid, colour, resizable, field names)
ENTITIES = {
    "Spot": (20, "#FF3355", False, ["name"]),
    "Prop": (21, "#33AAFF", False, ["kind"]),
    "Label": (22, "#FFFFFF", False, ["data"]),
    "Building": (23, "#FF9933", True, ["data"]),
    "PlayerSpawn": (24, "#33FF77", False, []),
    "Ref": (25, "#CC66FF", True, ["info"]),
}
FIELD_UIDS = {}
for _name, (_uid, _c, _r, _fields) in ENTITIES.items():
    for _i, _f in enumerate(_fields):
        FIELD_UIDS[(_name, _f)] = 100 + _uid * 4 + _i


def field_def(name, uid):
    d = dict(identifier=name, doc=None, __type="String", uid=uid, type="F_String", isArray=False,
             canBeNull=True, arrayMinLength=None, arrayMaxLength=None,
             editorDisplayMode="Hidden" if name == "data" else "ValueOnly",
             editorDisplayScale=1, editorDisplayPos="Above", editorLinkStyle="StraightArrow",
             editorDisplayColor=None, editorAlwaysShow=False, editorShowInWorld=True,
             editorCutLongValues=True, editorTextSuffix=None, editorTextPrefix=None,
             useForSmartColor=False, exportToToc=False, searchable=False, min=None, max=None,
             regex=None, acceptFileTypes=None, defaultOverride=None, textLanguageMode=None,
             symmetricalRef=False, autoChainRef=True, allowOutOfLevelRef=True,
             allowedRefs="OnlySame", allowedRefsEntityUid=None, allowedRefTags=[], tilesetUid=None)
    return d


def entity_def(name):
    uid, color, resizable, fields = ENTITIES[name]
    pivot = (0, 0) if resizable else (0.5, 0.5)
    return dict(identifier=name, uid=uid, tags=[], exportToToc=False, allowOutOfBounds=True, doc=None,
                width=T if resizable else 16, height=T if resizable else 16,
                resizableX=resizable, resizableY=resizable, minWidth=None, maxWidth=None,
                minHeight=None, maxHeight=None, keepAspectRatio=False, tileOpacity=1,
                fillOpacity={"Building": 0, "Ref": 0.15}.get(name, 1), lineOpacity=1, hollow=resizable, color=color,
                renderMode="Rectangle", showName=name != "Building", tilesetId=None, tileRenderMode="FitInside",
                tileRect=None, uiTileRect=None, nineSliceBorders=[], maxCount=0,
                limitScope="PerLevel", limitBehavior="MoveLastOne", pivotX=pivot[0], pivotY=pivot[1],
                fieldDefs=[field_def(f, FIELD_UIDS[(name, f)]) for f in fields])


def layer_def(name, ground_values, footprint_values):
    uid, kind = LAYERS[name]
    values = {"Ground": ground_values, "Footprints": footprint_values,
              "Barriers": [int_value(1, "street_closed", "#E03030")]}.get(name, [])
    return dict(__type=kind, identifier=name, type=kind, uid=uid, doc=None, uiColor=None, gridSize=T,
                guideGridWid=0, guideGridHei=0,
                displayOpacity=0.35 if name in ("Footprints", "Barriers") else 1, inactiveOpacity=0.6,
                hideInList=False, hideFieldsWhenInactive=True, canSelectWhenInactive=True,
                renderInWorldView=name in ("Ground", "Solids"), pxOffsetX=0, pxOffsetY=0,
                parallaxFactorX=0, parallaxFactorY=0, parallaxScaling=False, requiredTags=[],
                excludedTags=[], autoTilesKilledByOtherLayerUid=None, uiFilterTags=[],
                useAsyncRender=False, intGridValues=values, intGridValuesGroups=[],
                autoRuleGroups=[], autoSourceLayerDefUid=None,
                tilesetDefUid=TILESET_UID if kind == "Tiles" else None, tilePivotX=0,
                tilePivotY=0, biomeFieldUid=None)


def int_value(value, identifier, color):
    return dict(value=value, identifier=identifier, color=color, tile=None, groupUid=0)


class Level:
    def __init__(self, map_id, uid, table_entry):
        self.map_id, self.uid = map_id, uid
        self.w, self.h = table_entry["size"]
        self.origin = table_entry["origin"]
        self.identifier = "Map_" + map_id
        self.entities = {"Reference": [], "Markers": []}

    def entity(self, layer, type_name, x, y, width=None, height=None, **fields):
        kind = type_name
        uid, color, resizable, names = ENTITIES[kind]
        pivot = [0, 0] if resizable else [0.5, 0.5]
        ox, oy = self.origin[0] * T, self.origin[1] * T
        n = len(self.entities[layer])
        self.entities[layer].append({
            "__identifier": kind, "__grid": [x // T, y // T], "__pivot": pivot, "__tags": [],
            "__tile": None, "__smartColor": color, "iid": common.iid(self.map_id, layer, n),
            "width": width or 16, "height": height or 16, "defUid": uid, "px": [x, y],
            "fieldInstances": [{
                "__identifier": f, "__type": "String", "__value": fields[f], "__tile": None,
                "defUid": FIELD_UIDS[(kind, f)],
                "realEditorValues": [{"id": "V_String", "params": [fields[f]]}],
            } for f in names],
            "__worldX": ox + x, "__worldY": oy + y,
        })

    def layer(self, name, csv=(), tiles=()):
        uid, kind = LAYERS[name]
        return {
            "__identifier": name, "__type": kind, "__cWid": self.w, "__cHei": self.h,
            "__gridSize": T, "__opacity": 0.35 if name in ("Footprints", "Barriers") else 1,
            "__pxTotalOffsetX": 0, "__pxTotalOffsetY": 0,
            "__tilesetDefUid": TILESET_UID if kind == "Tiles" else None,
            "__tilesetRelPath": TILESET_REL if kind == "Tiles" else None,
            "iid": common.iid(self.map_id, name), "levelId": self.uid, "layerDefUid": uid,
            "pxOffsetX": 0, "pxOffsetY": 0, "visible": True, "optionalRules": [],
            "intGridCsv": list(csv), "autoLayerTiles": [], "seed": 1000 + self.uid * 10 + uid,
            "overrideTilesetUid": None, "gridTiles": list(tiles),
            "entityInstances": self.entities.get(name, []),
        }


TILESET_REL = ""


def reference(level, table):
    """What the street table already knows about this map, to look at while
    authoring. The importer never reads this layer."""
    import world as whitestone_world
    ox, oy = level.origin
    for seam in whitestone_world.seams(table):
        if seam["map"] != level.map_id:
            continue
        first = seam["span"][0] - (oy if seam["edge"] in ("left", "right") else ox)
        length = (seam["span"][1] - seam["span"][0] + 1) * T
        x, y, wid, hei = first * T, 0, length, T
        if seam["edge"] in ("left", "right"):
            x, y, wid, hei = 0 if seam["edge"] == "left" else (level.w - 1) * T, first * T, T, length
        elif seam["edge"] == "bottom":
            y = (level.h - 1) * T
        level.entity("Reference", "Ref", x, y, wid, hei,
                     info="seam to %s by %s" % (seam["to"], seam["street"]))
    for place in table["places"]:
        if place["map"] == level.map_id:
            level.entity("Reference", "Ref", place["cell"][0] * T, place["cell"][1] * T, T, T,
                         info="%s: %s" % (place["kind"], place["name"]))
    for stop in table["bus_stops"]:
        if stop["map"] == level.map_id:
            level.entity("Reference", "Ref", stop["cell"][0] * T, stop["cell"][1] * T, T, T,
                         info="bus " + " ".join(stop["routes"]))
    for story in table["stories"]:
        for stage, spot in story["stages"].items():
            if spot["map"] == level.map_id and "node" in spot:
                level.entity("Reference", "Ref", spot["cell"][0] * T, spot["cell"][1] * T, T, T,
                             info="%s stage %s: %s" % (story["quest"], stage, spot["node"]))


def build_level(level, table, entry):
    path = os.path.join(common.DATA, entry["blockout"] + "_blockout.json")
    with open(path) as f:
        text = f.read()
    data = json.loads(text)
    style = next(s for s in ("indent", "rows") if common.blockout_text(data, s) == text)
    codes = [g[0] for g in common.GROUND]
    ground = [codes.index(c) + 1 for row in data["ground"] for c in row]
    footprints = [0] * (level.w * level.h)
    tiles = []
    for x, y, col, row, building in data["solids"]:
        index = y * level.w + x
        if building >= 0:
            footprints[index] = building + 1
        tiles.append({"px": [x * T, y * T], "src": [col * T, row * T], "f": 0,
                      "t": row * common.ATLAS_COLUMNS + col, "d": [index], "a": 1})
    tiles.sort(key=lambda t: t["d"][0])
    for building in data.get("buildings", []):
        x0, y0, x1, y1 = building["bounds"]
        level.entity("Markers", "Building", x0 * T, y0 * T, (x1 - x0 + 1) * T, (y1 - y0 + 1) * T,
                     data=json.dumps(building))
    for name, (x, y) in data.get("spots", {}).items():
        level.entity("Markers", "Spot", x * T + T // 2, y * T + T // 2, name=name)
    for prop in data.get("props", []):
        level.entity("Markers", "Prop", prop["x"], prop["y"], kind=prop["kind"])
    for label in data.get("labels", []):
        level.entity("Markers", "Label", round(label["x"] * T), round(label["y"] * T),
                     data=json.dumps(label))
    if "player_spawn" in data:
        level.entity("Markers", "PlayerSpawn", *data["player_spawn"])
    reference(level, table)

    xy_order = [s[:2] for s in data["solids"]] == sorted(s[:2] for s in data["solids"])
    meta = {"keys": list(data), "style": style, "solid_order": "xy" if xy_order else "yx",
            "about": data["about"], "metres_per_tile": data["metres_per_tile"]}
    if "street_centre_x" in data:
        meta["street_centre_x"] = data["street_centre_x"]
    barriers = [0] * (level.w * level.h)
    for x, y in data["barriers"]:
        barriers[y * level.w + x] = 1
    layers = [level.layer("Reference"), level.layer("Markers"), level.layer("Barriers", csv=barriers),
              level.layer("Footprints", csv=footprints), level.layer("Solids", tiles=tiles),
              level.layer("Ground", csv=ground)]
    most = max(footprints)
    return layers, meta, most


def level_json(level, layers, meta, external_path):
    return {
        "identifier": level.identifier, "iid": common.iid(level.map_id), "uid": level.uid,
        "worldX": level.origin[0] * T, "worldY": level.origin[1] * T, "worldDepth": 0,
        "pxWid": level.w * T, "pxHei": level.h * T, "__bgColor": "#2A2E33", "bgColor": None,
        "useAutoIdentifier": False, "bgRelPath": None, "bgPos": None, "bgPivotX": 0.5,
        "bgPivotY": 0.5, "__smartColor": "#ADADB5", "__bgPos": None,
        "externalRelPath": external_path,
        "fieldInstances": [{
            "__identifier": "meta", "__type": "String", "__value": json.dumps(meta),
            "__tile": None, "defUid": 90,
            "realEditorValues": [{"id": "V_String", "params": [json.dumps(meta)]}]}],
        "layerInstances": layers, "__neighbours": [],
    }


def header():
    return {"fileType": "LDtk Project JSON", "app": "LDtk", "doc": "https://ldtk.io/json",
            "schema": "https://ldtk.io/files/JSON_SCHEMA.json",
            "appAuthor": "Sebastien 'deepnight' Benard", "appVersion": "1.5.3",
            "url": "https://ldtk.io"}


def seed(out_path):
    global TILESET_REL
    table = common.street_table()
    name = os.path.splitext(os.path.basename(out_path))[0]
    folder = os.path.join(os.path.dirname(os.path.abspath(out_path)), name)
    os.makedirs(folder, exist_ok=True)
    TILESET_REL = os.path.relpath(common.TILES_PNG,
                                  os.path.dirname(os.path.abspath(out_path))).replace(os.sep, "/")
    summaries, most = [], 0
    for uid, (map_id, entry) in enumerate(table["maps"].items(), start=200):
        level = Level(map_id, uid, entry)
        layers, meta, buildings = build_level(level, table, entry)
        most = max(most, buildings)
        rel = "%s/%s.ldtkl" % (name, level.identifier)
        full = level_json(level, layers, meta, rel)
        with open(os.path.join(os.path.dirname(os.path.abspath(out_path)), rel), "w") as f:
            json.dump(dict(__header__=header(), **full), f, indent="\t")
        full["layerInstances"] = None
        summaries.append(full)

    ground_values = [int_value(i + 1, label, color) for i, (_c, label, color) in enumerate(common.GROUND)]
    footprint_values = [int_value(i + 1, "building_%d" % i, "#%06X" % ((0x3355AA + i * 0x2F4B1D) % 0xFFFFFF))
                        for i in range(most)]
    meta_field = field_def("meta", 90)
    meta_field["editorDisplayMode"] = "Hidden"
    project = {
        "__header__": header(), "iid": common.iid("project"), "jsonVersion": "1.5.3",
        "appBuildId": 473703, "nextUid": 1000, "identifierStyle": "Free", "toc": [],
        "worldLayout": "Free", "worldGridWidth": 256, "worldGridHeight": 256,
        "defaultLevelWidth": 1024, "defaultLevelHeight": 1024, "defaultPivotX": 0,
        "defaultPivotY": 0, "defaultGridSize": T, "defaultEntityWidth": T,
        "defaultEntityHeight": T, "bgColor": "#1E2226", "defaultLevelBgColor": "#2A2E33",
        "minifyJson": False, "externalLevels": True, "exportTiled": False,
        "simplifiedExport": False, "imageExportMode": "None", "exportLevelBg": True,
        "pngFilePattern": None, "backupOnSave": False, "backupLimit": 10, "backupRelPath": None,
        "levelNamePattern": "Level_%idx", "tutorialDesc": None, "customCommands": [], "flags": [],
        "defs": {
            "layers": [layer_def(n, ground_values, footprint_values) for n in
                       ("Reference", "Markers", "Barriers", "Footprints", "Solids", "Ground")],
            "entities": [entity_def(n) for n in ENTITIES],
            "tilesets": [dict(__cWid=common.ATLAS_COLUMNS, __cHei=common.ATLAS_ROWS,
                              identifier="Street", uid=TILESET_UID, relPath=TILESET_REL,
                              embedAtlas=None, pxWid=common.ATLAS_COLUMNS * T,
                              pxHei=common.ATLAS_ROWS * T, tileGridSize=T, spacing=0, padding=0,
                              tags=[], tagsSourceEnumUid=None, enumTags=[], customData=[],
                              savedSelections=[], cachedPixelData=None)],
            "enums": [], "externalEnums": [], "levelFields": [meta_field],
        },
        "levels": summaries, "worlds": [], "dummyWorldIid": common.iid("world"),
    }
    with open(out_path, "w") as f:
        json.dump(project, f, indent="\t")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default=common.PROJECT)
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()
    if os.path.exists(args.out) and not args.force:
        sys.exit("%s exists. Re-seeding discards edits made in LDtk; pass --force." % args.out)
    seed(args.out)
    print("wrote", args.out)
