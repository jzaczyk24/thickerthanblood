extends SceneTree
## Turns the street table into the resource the game reads (ADR 0027):
##
##   godot --headless --path . -s res://tools/build_neighborhood.gd
##
## Reads tools/data/whitestone_streets.json and writes
## data/neighborhoods/whitestone.tres. A resource, not the JSON itself,
## because exports only carry resources unless told otherwise. Which maps
## join where comes from the blockouts (tools/whitestone/world.py), so write
## those first.

const SOURCE: String = "res://tools/data/whitestone_streets.json"
const OUTPUT: String = "res://data/neighborhoods/whitestone.tres"


func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	var hood := Neighborhood.new()
	hood.id = StringName(String(data["id"]))
	hood.display_name = data["name"]
	hood.music_cue = StringName(String(data.get("music_cue", "")))
	for entry: Dictionary in data.get("arrivals", []):
		hood.arrivals.append({"id": entry["id"], "name": entry["name"], "map": entry["map"], "spawn": entry["spawn"]})
	for map_id: String in data["maps"]:
		var entry: Dictionary = data["maps"][map_id]
		hood.maps[map_id] = {"scene": entry["scene"], "blockout": entry["blockout"],
			"origin": _cell(entry["origin"]), "size": _cell(entry["size"])}
	for entry: Dictionary in data["streets"]:
		var points := PackedVector2Array()
		for xy: Array in entry["points"]:
			points.append(Vector2(float(xy[0]), float(xy[1])))
		hood.streets.append({"id": entry["id"], "name": entry["name"], "sign": entry["sign"],
			"width": float(entry["width"]), "points": points})
	for entry: Dictionary in data["bus_stops"]:
		hood.bus_stops.append({"map": entry["map"], "cell": _cell(entry["cell"]), "side": entry["side"],
			"routes": PackedStringArray(entry["routes"] as Array), "name": entry["name"]})
	for entry: Dictionary in data["places"]:
		hood.places.append({"id": entry["id"], "name": entry["name"], "kind": entry["kind"], "map": entry["map"],
			"cell": _cell(entry["cell"]), "interior": entry.get("interior", ""), "requires": entry.get("requires", "")})
		# A sign that stands away from the door finds the place too.
		if entry.has("sign"):
			hood.places[-1]["sign"] = _cell(entry["sign"])
	for entry: Dictionary in data["stories"]:
		var stages: Dictionary = {}
		for stage: String in entry["stages"]:
			var spot: Dictionary = entry["stages"][stage]
			stages[int(stage)] = {"map": spot["map"], "cell": _cell(spot["cell"]),
				"area": float(spot.get("area", 0.0)), "node": spot.get("node", "")}
		hood.stories.append({"quest": StringName(String(entry["quest"])), "stages": stages})
	_add_context(hood, data.get("context", ""))
	_find_seams(hood)
	DirAccess.make_dir_recursive_absolute("res://data/neighborhoods")
	var err: Error = ResourceSaver.save(hood, OUTPUT)
	print("Saved %s: %s (%d seams)" % [OUTPUT, error_string(err), hood.seams.size()])
	quit(0 if err == OK else 1)


## The map picture's surroundings (tools/osm/osm_to_context.py), if any.
func _add_context(hood: Neighborhood, path: String) -> void:
	if path == "":
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for kind: String in ["green", "road"]:
		for entry: Dictionary in data[kind + "s"]:
			var points := PackedVector2Array()
			for xy: Array in entry["points"]:
				points.append(Vector2(float(xy[0]), float(xy[1])))
			var item: Dictionary = {"kind": kind, "points": points, "verified_2002": entry["verified_2002"]}
			if kind == "road":
				item["name"] = entry["name"]
				item["width"] = float(entry["width"])
			else:
				item["wooded"] = entry["wooded"]
			hood.context.append(item)


## The seams each map's blockout recorded when its edges were closed.
func _find_seams(hood: Neighborhood) -> void:
	for map_id: String in hood.maps:
		var path: String = "res://tools/data/%s_blockout.json" % hood.maps[map_id]["blockout"]
		var blockout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		for seam: Dictionary in blockout["seams"]:
			hood.seams.append({"map": map_id, "edge": seam["edge"], "to": seam["to"], "street": seam["street"],
				"span": _cell(seam["span"])})


static func _cell(xy: Array) -> Vector2i:
	return Vector2i(int(xy[0]), int(xy[1]))
