#!/usr/bin/env python3
"""Puts the game's art into the LDtk project as tile and entity layers.

    tools/ttb.sh ldtk art          (dumps the scenes with Godot, then runs this)

Reads the JSON from tools/ldtk/dump_art.gd and replaces every Art* layer,
entity and tileset in the project. Nothing else is touched. The art is for
looking at: the builders paint it from the layout, and the importer ignores it.
"""
import json
import math
import os
import shutil
import struct
import sys

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import blockout_to_ldtk as seed  # noqa: E402
import common  # noqa: E402

T = common.TILE
# Top first, as LDtk lists layers. Sprites below the ground line go in ArtFacades.
TILE_LAYERS = ["ArtRoofEdges", "ArtStructures", "ArtSurfaceMarks", "ArtPaving"]
SPRITE_LAYERS = ["ArtProps", "ArtFacades"]
# Overlays that would cover the art; an eye click in LDtk brings them back.
HIDDEN = ("Reference", "Barriers", "Footprints")
LAYER_UIDS = {name: 500 + i for i, name in enumerate(SPRITE_LAYERS + TILE_LAYERS)}


def png_size(path):
    with open(path, "rb") as f:
        return struct.unpack(">II", f.read(24)[16:24])


class Art:
    def __init__(self, project_dir, dump_dir):
        self.dir, self.dump = project_dir, dump_dir
        self.tilesets, self.entities = {}, {}

    def source(self, texture):
        """Where the image is: in the repo, or a turned copy beside the project."""
        if texture.startswith("res://"):
            return os.path.join(common.ROOT, texture[len("res://"):])
        kept = os.path.join(self.dir, "art_turned", os.path.basename(texture))
        os.makedirs(os.path.dirname(kept), exist_ok=True)
        shutil.copyfile(os.path.join(self.dump, texture), kept)
        return kept

    def tileset(self, texture, grid):
        if texture not in self.tilesets:
            path = self.source(texture)
            width, height = png_size(path)
            name = "Art_" + os.path.splitext(os.path.basename(path))[0]
            self.tilesets[texture] = dict(
                __cWid=width // grid, __cHei=height // grid, identifier=name,
                uid=700 + len(self.tilesets), relPath=os.path.relpath(path, self.dir).replace(os.sep, "/"),
                embedAtlas=None, pxWid=width, pxHei=height, tileGridSize=grid, spacing=0, padding=0,
                tags=[], tagsSourceEnumUid=None, enumTags=[], customData=[], savedSelections=[],
                cachedPixelData=None)
        return self.tilesets[texture]

    def entity(self, sprite, grid):
        key = (sprite["texture"], sprite["w"], sprite["h"], *sprite["region"])
        if key not in self.entities:
            tileset = self.tileset(sprite["texture"], grid)
            x, y, w, h = sprite["region"]
            rect = {"tilesetUid": tileset["uid"], "x": x, "y": y, "w": w, "h": h}
            definition = seed.entity_def("Ref")
            definition.update(
                identifier="%s_%dx%d_%d" % (tileset["identifier"], w, h, len(self.entities)),
                uid=600 + len(self.entities), width=sprite["w"], height=sprite["h"], resizableX=False,
                resizableY=False, fillOpacity=0, lineOpacity=0, hollow=False, color="#888888",
                renderMode="Tile", showName=False, tilesetId=tileset["uid"], tileRenderMode="Stretch",
                tileRect=rect, uiTileRect=None, pivotX=0, pivotY=0, fieldDefs=[])
            self.entities[key] = definition
        return self.entities[key]


def grids(dumps):
    """One grid size per image, as large as every rectangle cut from it allows."""
    size = {}
    for dump in dumps.values():
        for sprite in dump["sprites"]:
            size[sprite["texture"]] = math.gcd(size.get(sprite["texture"], 0), *sprite["region"])
        for layer in dump["tiles"]:
            size[layer["texture"]] = T
    return size


def layer_instance(level, name, kind, tileset, tiles, entities, csv=()):
    return {
        "__identifier": name, "__type": kind, "__cWid": level["pxWid"] // T, "__cHei": level["pxHei"] // T,
        "__gridSize": T, "__opacity": 1, "__pxTotalOffsetX": 0, "__pxTotalOffsetY": 0,
        "__tilesetDefUid": tileset["uid"] if tileset else None,
        "__tilesetRelPath": tileset["relPath"] if tileset else None,
        "iid": common.iid(level["identifier"], name), "levelId": level["uid"],
        "layerDefUid": LAYER_UIDS[name], "pxOffsetX": 0, "pxOffsetY": 0, "visible": True,
        "optionalRules": [], "intGridCsv": list(csv), "autoLayerTiles": [],
        "seed": 1000 + level["uid"] * 10 + LAYER_UIDS[name], "overrideTilesetUid": None,
        "gridTiles": tiles, "entityInstances": entities,
    }


def art_layers(art, level, dump, grid):
    columns = level["pxWid"] // T
    layers = {}
    for name in SPRITE_LAYERS:
        chosen = [s for s in dump["sprites"] if (s["z"] >= 0) == (name == "ArtProps")]
        chosen.sort(key=lambda s: (s["z"], s["ground"], s["x"]))
        entities = []
        for n, sprite in enumerate(chosen):
            definition = art.entity(sprite, grid[sprite["texture"]])
            x, y = sprite["x"], sprite["y"]
            entities.append({
                "__identifier": definition["identifier"], "__grid": [x // T, y // T], "__pivot": [0, 0],
                "__tags": [], "__tile": definition["tileRect"], "__smartColor": "#888888",
                "iid": common.iid(level["identifier"], name, n), "width": sprite["w"],
                "height": sprite["h"], "defUid": definition["uid"], "px": [x, y], "fieldInstances": [],
                "__worldX": level["worldX"] + x, "__worldY": level["worldY"] + y,
            })
        layers[name] = layer_instance(level, name, "Entities", None, [], entities)
    for name in TILE_LAYERS:
        tiles, tileset = [], None
        for source in sorted((s for s in dump["tiles"] if "Art" + s["name"] == name), key=lambda s: s["z"]):
            found = art.tileset(source["texture"], T)
            if tileset not in (None, found):
                raise SystemExit("%s draws from two images; give it a second layer" % name)
            tileset = found
            for x, y, sx, sy in source["cells"]:
                tiles.append({"px": [x, y], "src": [sx, sy], "f": 0,
                              "t": sy // T * tileset["__cWid"] + sx // T,
                              "d": [y // T * columns + x // T], "a": 1})
        layers[name] = layer_instance(level, name, "Tiles", tileset, tiles, [])
    unknown = {s["name"] for s in dump["tiles"] if "Art" + s["name"] not in TILE_LAYERS}
    if unknown:
        raise SystemExit("new art layers %s: add them to TILE_LAYERS" % sorted(unknown))
    return layers


def layer_def(name, tileset_uid):
    kind = "Entities" if name in SPRITE_LAYERS else "Tiles"
    definition = seed.layer_def("Reference" if kind == "Entities" else "Solids", [], [])
    definition.update(identifier=name, uid=LAYER_UIDS[name], tilesetDefUid=tileset_uid,
                      renderInWorldView=True, inactiveOpacity=1, hideFieldsWhenInactive=True,
                      canSelectWhenInactive=False)
    return definition


def add(project_path, dump_dir):
    directory = os.path.dirname(os.path.abspath(project_path))
    with open(project_path) as f:
        project = json.load(f)
    dumps = {}
    for level in project["levels"]:
        with open(os.path.join(dump_dir, level["identifier"][len("Map_"):] + ".json")) as f:
            dumps[level["identifier"]] = json.load(f)
    shutil.rmtree(os.path.join(directory, "art_turned"), ignore_errors=True)
    art, grid = Art(directory, dump_dir), grids(dumps)
    for level_entry in project["levels"]:
        path = os.path.join(directory, level_entry["externalRelPath"])
        with open(path) as f:
            level = json.load(f)
        fresh = art_layers(art, level, dumps[level["identifier"]], grid)
        kept = [l for l in level["layerInstances"] if not l["__identifier"].startswith("Art")]
        for layer in kept:
            layer["visible"] = layer["__identifier"] not in HIDDEN
        at = next(i for i, l in enumerate(kept) if l["__identifier"] == "Solids")
        level["layerInstances"] = kept[:at] + [fresh[n] for n in SPRITE_LAYERS + TILE_LAYERS] + kept[at:]
        with open(path, "w") as f:
            json.dump(level, f, indent="\t")

    defs = project["defs"]
    for key in ("layers", "entities", "tilesets"):
        defs[key] = [d for d in defs[key] if not d["identifier"].startswith("Art")]
    used = {}
    for dump in dumps.values():
        for source in dump["tiles"]:
            used["Art" + source["name"]] = art.tilesets[source["texture"]]["uid"]
    at = next(i for i, d in enumerate(defs["layers"]) if d["identifier"] == "Solids")
    defs["layers"][at:at] = [layer_def(n, used.get(n)) for n in SPRITE_LAYERS + TILE_LAYERS]
    defs["entities"] += list(art.entities.values())
    defs["tilesets"] += list(art.tilesets.values())
    for definition in defs["entities"]:
        if definition["identifier"] == "Building":
            definition["fillOpacity"] = 0
    with open(project_path, "w") as f:
        json.dump(project, f, indent="\t")
    print("art: %d images, %d kinds of sprite" % (len(art.tilesets), len(art.entities)))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: add_art.py <dump dir>   (or: tools/ttb.sh ldtk art)")
    add(common.PROJECT, sys.argv[1])
