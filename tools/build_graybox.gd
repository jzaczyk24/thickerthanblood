extends SceneTree
## Builds every graybox neighborhood (ADR 0032) from tools/data/graybox/*.json:
## the level scene in src/levels/graybox/ and its table in data/neighborhoods/.
##
##   godot --headless --path . -s res://tools/build_graybox.gd
##
## A table lists its streets in order with a real point on each (OpenStreetMap
## centroid). The points are turned onto the neighborhood's own grid ("angle",
## degrees the avenues run from true east), and the whole is scaled so the
## longer way across takes "target_seconds" at walking speed
## (docs/STORY_BIBLE.md "Established map").

const SOURCE_DIR: String = "res://tools/data/graybox/"
const SCENE_DIR: String = "res://src/levels/graybox/"
const TABLE_DIR: String = "res://data/neighborhoods/"
const TILE: int = 32
## Road plus both sidewalks, as on Whitestone's streets.
const STREET: int = 7
## The smallest block kept between two streets, in tiles.
const BLOCK_MIN: int = 5
const MARGIN: int = 6
const WATER_DEPTH: int = 16
## player.tscn walks at 160 px a second.
const TILES_PER_SECOND: float = 5.0
## Used when the bible sets no walk time: Whitestone's 2 m a tile.
const OPEN_TILES_PER_METRE: float = 0.5
const METRES_LAT: float = 111132.0
const METRES_LON: float = 84360.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(SCENE_DIR)
	var failed: int = 0
	for file: String in DirAccess.get_files_at(SOURCE_DIR):
		if not file.ends_with(".json"):
			continue
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE_DIR + file))
		var plan: Dictionary = _plots(data) if data.has("grounds") else _streets(data)
		if not _save(data, plan):
			failed += 1
	quit(1 if failed > 0 else 0)


## Metres along the avenues and down the streets, for one table entry.
static func _metres(entry: Dictionary, angle: float) -> Vector2:
	var east: float = float(entry["lon"]) * METRES_LON
	var north: float = float(entry["lat"]) * METRES_LAT
	return Vector2(east * cos(angle) + north * sin(angle), east * sin(angle) - north * cos(angle))


## The distances of [param entries] from the first, along [param axis],
## with the stretch the table asks to have compressed shortened.
static func _offsets(data: Dictionary, entries: Array, axis: int) -> Array[float]:
	var angle: float = deg_to_rad(float(data["angle"]))
	var out: Array[float] = []
	var previous: float = 0.0
	var total: float = 0.0
	for i: int in entries.size():
		var at: float = _metres(entries[i], angle)[axis]
		if i > 0:
			var gap: float = at - previous
			var squeeze: Dictionary = data.get("compress", {})
			if not squeeze.is_empty() and squeeze["between"] == [entries[i - 1]["name"], entries[i]["name"]]:
				gap *= float(squeeze["factor"])
			assert(gap > 0.0, "%s is listed out of order in %s" % [entries[i]["name"], data["id"]])
			total += gap
		previous = at
		out.append(total)
	return out


func _streets(data: Dictionary) -> Dictionary:
	var across: Array = data["west_to_east"]
	var down: Array = data["north_to_south"]
	var x: Array[float] = _offsets(data, across, 0)
	var y: Array[float] = _offsets(data, down, 1)
	var longest: float = maxf(x[-1], y[-1])
	var target: float = data.get("target_seconds", 0.0)
	var per_metre: float = target * TILES_PER_SECOND / longest if target > 0.0 else OPEN_TILES_PER_METRE
	var water: Array = data.get("water", [])
	var west: int = MARGIN + (WATER_DEPTH if "west" in water else 0)
	var north: int = MARGIN + (WATER_DEPTH if "north" in water else 0)
	var columns: Array[int] = _cells(x, per_metre, west)
	var rows: Array[int] = _cells(y, per_metre, north)
	var size := Vector2i(columns[-1] + STREET + MARGIN, rows[-1] + STREET + MARGIN)
	var roads: Array[Rect2i] = []
	var streets: Array[Dictionary] = []
	var names: Array[Dictionary] = []
	var ends: Dictionary[String, Vector2i] = {}
	for i: int in across.size():
		ends[across[i]["name"]] = Vector2i(columns[i], columns[i] + STREET)
	for i: int in down.size():
		ends[down[i]["name"]] = Vector2i(rows[i], rows[i] + STREET)
	for i: int in across.size() + down.size():
		var north_south: bool = i < across.size()
		var entry: Dictionary = across[i] if north_south else down[i - across.size()]
		var start: int = columns[i] if north_south else rows[i - across.size()]
		# A street may stop at two others instead of crossing the whole area.
		var from: int = ends[entry["from"]].x if entry.has("from") else (north if north_south else west)
		var to: int = ends[entry["to"]].y if entry.has("to") else (size.y if north_south else size.x) - MARGIN
		var rect := Rect2i(start, from, STREET, to - from) if north_south else Rect2i(from, start, to - from, STREET)
		roads.append(rect)
		var middle: float = start + STREET / 2.0
		var a := Vector2(middle, from) if north_south else Vector2(from, middle)
		var b := Vector2(middle, to) if north_south else Vector2(to, middle)
		streets.append({"id": String(entry["name"]).to_snake_case(), "name": entry["name"], "sign": entry["sign"],
				"width": float(STREET), "points": PackedVector2Array([a, b])})
		names.append({"name": entry["name"], "from": a * TILE, "to": b * TILE})
	var waters: Array[Rect2i] = []
	var notes: Array[Dictionary] = []
	for side: String in water:
		var rect := Rect2i(0, 0, WATER_DEPTH, size.y) if side == "west" else Rect2i(0, 0, size.x, WATER_DEPTH)
		waters.append(rect)
		notes.append({"text": data["water_names"][side], "at": Vector2(rect.get_center()) * TILE})
	if data.has("south_note"):
		notes.append({"text": data["south_note"], "at": Vector2(size.x / 2.0, size.y - MARGIN / 2.0) * TILE})
	var arrive: Array = data["arrival"]
	var spot := Vector2(ends[arrive[0]].x + STREET / 2.0, ends[arrive[1]].x + STREET / 2.0) * TILE
	return {"size": size, "roads": roads, "water": waters, "notes": notes, "streets": streets,
			"labels": names, "spawn": spot, "arrival_name": "%s & %s" % arrive,
			"seconds": Vector2((columns[-1] - columns[0]) / TILES_PER_SECOND, (rows[-1] - rows[0]) / TILES_PER_SECOND),
			"metres_per_tile": 1.0 / per_metre}


## Each distance as a street's first tile, never closer than a small block.
static func _cells(metres: Array[float], per_metre: float, first: int) -> Array[int]:
	var out: Array[int] = []
	for at: float in metres:
		var cell: int = first + roundi(at * per_metre)
		if not out.is_empty():
			cell = maxi(cell, out[-1] + STREET + BLOCK_MIN)
		out.append(cell)
	return out


## A place with no streets (Malba: one estate): open ground, its water and the
## blocks the table lists, in tiles.
func _plots(data: Dictionary) -> Dictionary:
	var grounds: Dictionary = data["grounds"]
	var size := Vector2i(int(grounds["size"][0]), int(grounds["size"][1]))
	var roads: Array[Rect2i] = [_rect(grounds["open"])]
	var waters: Array[Rect2i] = []
	var notes: Array[Dictionary] = []
	for entry: Dictionary in grounds["water"]:
		waters.append(_rect(entry["rect"]))
		notes.append({"text": entry["name"], "at": Vector2(waters[-1].get_center()) * TILE})
	for entry: Dictionary in grounds["buildings"]:
		roads.append_array(_around(roads.pop_back(), _rect(entry["rect"])))
		notes.append({"text": entry["name"], "at": Vector2(_rect(entry["rect"]).get_center()) * TILE})
	for entry: Dictionary in grounds["notes"]:
		notes.append({"text": entry["name"], "at": Vector2(entry["at"][0], entry["at"][1]) * TILE})
	var spot := Vector2(grounds["arrival"][0], grounds["arrival"][1]) * TILE
	return {"size": size, "roads": roads, "water": waters, "notes": notes, "streets": [] as Array[Dictionary],
			"labels": [] as Array[Dictionary], "spawn": spot, "arrival_name": grounds["arrival_name"],
			"seconds": Vector2(int(grounds["open"][2]), int(grounds["open"][3])) / TILES_PER_SECOND, "metres_per_tile": 2.0}


static func _rect(value: Array) -> Rect2i:
	return Rect2i(int(value[0]), int(value[1]), int(value[2]), int(value[3]))


## The open ground left around [param hole] inside [param open].
static func _around(open: Rect2i, hole: Rect2i) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	out.append(Rect2i(open.position.x, open.position.y, open.size.x, hole.position.y - open.position.y))
	out.append(Rect2i(open.position.x, hole.end.y, open.size.x, open.end.y - hole.end.y))
	out.append(Rect2i(open.position.x, hole.position.y, hole.position.x - open.position.x, hole.size.y))
	out.append(Rect2i(hole.end.x, hole.position.y, open.end.x - hole.end.x, hole.size.y))
	return out


## Everything that is neither street nor water, as few rectangles as a row by
## row merge gives.
static func _solids(size: Vector2i, open: Array[Rect2i]) -> Array[Rect2i]:
	var xs: Array[int] = [0, size.x]
	var ys: Array[int] = [0, size.y]
	for rect: Rect2i in open:
		xs.append_array([rect.position.x, rect.end.x])
		ys.append_array([rect.position.y, rect.end.y])
	xs = _sorted_once(xs)
	ys = _sorted_once(ys)
	var out: Array[Rect2i] = []
	# x span -> index in out of the block still growing downward.
	var growing: Dictionary[Vector2i, int] = {}
	for j: int in ys.size() - 1:
		var spans: Array[Vector2i] = []
		for i: int in xs.size() - 1:
			var cell := Rect2i(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
			if open.any(func(r: Rect2i) -> bool: return r.encloses(cell)):
				continue
			if not spans.is_empty() and spans[-1].y == xs[i]:
				spans[-1].y = xs[i + 1]
			else:
				spans.append(Vector2i(xs[i], xs[i + 1]))
		var still: Dictionary[Vector2i, int] = {}
		for span: Vector2i in spans:
			if growing.has(span):
				out[growing[span]].size.y += ys[j + 1] - ys[j]
				still[span] = growing[span]
			else:
				still[span] = out.size()
				out.append(Rect2i(span.x, ys[j], span.y - span.x, ys[j + 1] - ys[j]))
		growing = still
	return out


static func _sorted_once(values: Array[int]) -> Array[int]:
	values.sort()
	var out: Array[int] = []
	for value: int in values:
		if out.is_empty() or out[-1] != value:
			out.append(value)
	return out


func _save(data: Dictionary, plan: Dictionary) -> bool:
	const Parts := preload("res://tools/level_parts.gd")
	var id: String = data["id"]
	var size: Vector2i = plan["size"]
	var scene_path: String = SCENE_DIR + id + ".tscn"
	var root := Node2D.new()
	root.set_script(load("res://src/levels/graybox_level.gd"))
	root.name = "Graybox" + id.to_pascal_case()
	var ground := Node2D.new()
	ground.set_script(load("res://src/world/neighborhood/graybox_ground.gd"))
	ground.name = "Graybox"
	ground.z_index = -10
	Parts.own(root, root, ground)
	var open: Array[Rect2i] = []
	open.assign(plan["roads"])
	var water: Array[Rect2i] = []
	water.assign(plan["water"])
	var solids: Array[Rect2i] = _solids(size, open)
	var drawn: Array[Rect2] = []
	var walls := StaticBody2D.new()
	walls.name = "Blocks"
	walls.collision_mask = 0
	Parts.own(root, root, walls)
	for i: int in solids.size():
		var rect := Rect2(solids[i].position * TILE, solids[i].size * TILE)
		drawn.append(rect)
		var box := RectangleShape2D.new()
		box.size = rect.size
		var shape := CollisionShape2D.new()
		shape.name = "Block%d" % i
		shape.shape = box
		shape.position = rect.get_center()
		Parts.own(root, walls, shape)
	ground.set(&"size", Vector2(size * TILE))
	ground.set(&"blocks", drawn)
	var wet: Array[Rect2] = []
	for rect: Rect2i in water:
		wet.append(Rect2(rect.position * TILE, rect.size * TILE))
	ground.set(&"water", wet)
	ground.set(&"notes", plan["notes"])
	ground.set(&"labels", plan["labels"])
	Parts.add_bounds(root, Vector2(size * TILE))
	var world := Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	Parts.own(root, root, world)
	var player: Node2D = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	player.position = plan["spawn"]
	Parts.own(root, world, player)
	player.unique_name_in_owner = true
	Parts.add_follower(root, world, player)
	Parts.add_spawn(root, world, &"arrival", plan["spawn"], Vector2.DOWN)
	var camera: Camera2D = (load("res://src/camera/game_camera.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	Parts.own(root, root, camera)
	camera.unique_name_in_owner = true
	camera.set(&"target", player)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = size.x * TILE
	camera.limit_bottom = size.y * TILE
	var hud := CanvasLayer.new()
	hud.name = "Stamp"
	Parts.own(root, root, hud)
	var stamp := Label.new()
	stamp.name = "Text"
	stamp.text = "GRAYBOX: %s · development only" % data["name"]
	stamp.position = Vector2(8, 340)
	stamp.add_theme_font_size_override(&"font_size", 10)
	Parts.own(root, hud, stamp)

	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, scene_path)
	root.free()

	var hood := Neighborhood.new()
	hood.id = StringName(id)
	hood.display_name = data["name"]
	hood.graybox = true
	hood.maps[id] = {"scene": scene_path, "blockout": "", "origin": Vector2i.ZERO, "size": size}
	hood.streets.assign(plan["streets"])
	hood.arrivals.append({"id": "dev", "name": plan["arrival_name"], "map": id, "spawn": "arrival"})
	if err == OK:
		err = ResourceSaver.save(hood, TABLE_DIR + id + ".tres")
	var seconds: Vector2 = plan["seconds"]
	print("%s: %s, %dx%d tiles, %.1f m a tile, across %d s west-east, %d s north-south, %d blocks"
			% [id, error_string(err), size.x, size.y, plan["metres_per_tile"], seconds.x, seconds.y, solids.size()])
	return err == OK
