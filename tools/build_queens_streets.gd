extends SceneTree
## Builds the neighborhoods outside Whitestone (ADR 0038) from
## tools/data/queens/*.json: the street scene in src/levels/queens/streets/ and
## its table in data/neighborhoods/.
##
##   godot --headless --path . -s res://tools/build_queens_streets.gd
##
## A table lists its streets in order with a real point on each (OpenStreetMap
## centroid). The points are turned onto the neighborhood's own grid ("angle",
## degrees the avenues run from true east), and the whole is scaled so the
## longer way across takes "target_seconds" at walking speed
## (docs/STORY_BIBLE.md "Established map"). "buildings" places the storefronts
## and named places (docs/levels/QUEENS_PLACEMENT.md, docs/DINING_DESIGN.md).

const SOURCE_DIR: String = "res://tools/data/queens/"
const SCENE_DIR: String = "res://src/levels/queens/streets/"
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
const KIT: String = "res://src/world/queens/"
const Crowd := preload("res://tools/queens_crowd_builder.gd")
const VENUES: String = "res://src/levels/queens/"
## Shopfronts without art: wide by tall, in tiles.
const FRONT := Vector2i(7, 5)
const WALLS: Array[Color] = [Color("8d4b3e"), Color("4f6b72"), Color("7a6a45"), Color("5c4a6b"), Color("496b4c")]


## The shopfronts of the street being saved, for its crowd.
var plan_fronts: Array


## Each street's rectangle in tiles, by name.
static func _table_rects(plan: Dictionary) -> Dictionary[String, Rect2i]:
	var out: Dictionary[String, Rect2i] = {}
	for street: Dictionary in plan["streets"]:
		var points: PackedVector2Array = street["points"]
		var from := Vector2i(points[0].floor())
		var to := Vector2i(points[1].floor())
		out[street["name"]] = Rect2i(from.x - STREET / 2, from.y, STREET, to.y - from.y) if from.x == to.x \
				else Rect2i(from.x, from.y - STREET / 2, to.x - from.x, STREET)
	return out


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(SCENE_DIR)
	var failed: int = 0
	for file: String in DirAccess.get_files_at(SOURCE_DIR):
		if "--lic-only" in OS.get_cmdline_user_args() and file != "long_island_city.json":
			continue
		if "--jamaica-only" in OS.get_cmdline_user_args() and file != "jamaica.json":
			continue
		if "--jackson-only" in OS.get_cmdline_user_args() and file != "jackson_heights.json":
			continue
		if not file.ends_with(".json"):
			continue
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE_DIR + file))
		# Built by its own script (Flushing, ADR 0048).
		if data.has("custom"):
			continue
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
	var west: int = MARGIN + (WATER_DEPTH if "west" in water else 0) + int(data.get("west_extra", 0))
	var north: int = MARGIN + (WATER_DEPTH if "north" in water else 0) + int(data.get("north_extra", 0))
	var columns: Array[int] = _cells(x, per_metre, west)
	var rows: Array[int] = _cells(y, per_metre, north)
	var size := Vector2i(columns[-1] + STREET + MARGIN, rows[-1] + STREET + MARGIN)
	var plan: Dictionary = _empty(size)
	var ends: Dictionary[String, Vector2i] = {}
	for i: int in across.size():
		ends[across[i]["name"]] = Vector2i(columns[i], columns[i] + STREET)
	for i: int in down.size():
		ends[down[i]["name"]] = Vector2i(rows[i], rows[i] + STREET)
	var rects: Dictionary[String, Rect2i] = {}
	for i: int in across.size() + down.size():
		var north_south: bool = i < across.size()
		var entry: Dictionary = across[i] if north_south else down[i - across.size()]
		var start: int = columns[i] if north_south else rows[i - across.size()]
		# A street may stop at two others instead of crossing the whole area.
		var from: int = ends[entry["from"]].x if entry.has("from") else (north if north_south else west)
		var to: int = ends[entry["to"]].y if entry.has("to") else (size.y if north_south else size.x) - MARGIN
		var rect := Rect2i(start, from, STREET, to - from) if north_south else Rect2i(from, start, to - from, STREET)
		rects[entry["name"]] = rect
		plan["open"].append(rect)
		if entry.get("pedestrian", false):
			plan["paved"].append(rect)
		else:
			plan["roads"].append(rect)
		var middle: float = start + STREET / 2.0
		var a := Vector2(middle, from) if north_south else Vector2(from, middle)
		var b := Vector2(middle, to) if north_south else Vector2(to, middle)
		plan["streets"].append({"id": String(entry["name"]).to_snake_case(), "name": entry["name"], "sign": entry["sign"],
				"width": float(STREET), "points": PackedVector2Array([a, b])})
	for i: int in across.size():
		for j: int in down.size():
			var a: Rect2i = rects[across[i]["name"]]
			var b: Rect2i = rects[down[j]["name"]]
			if a.intersects(b):
				plan["signs"].append({"at": Vector2i(a.end.x, b.position.y + 1) * TILE + Vector2i(-4, -24),
						"across": down[j]["sign"], "down": across[i]["sign"]})
	for side: String in water:
		var rect := Rect2i(0, 0, WATER_DEPTH, size.y) if side == "west" else Rect2i(0, 0, size.x, WATER_DEPTH)
		plan["water"].append(rect)
		plan["notes"].append({"text": data["water_names"][side], "at": Vector2(rect.get_center()) * TILE})
	if data.has("south_note"):
		plan["notes"].append({"text": data["south_note"], "at": Vector2(size.x / 2.0, size.y - MARGIN / 2.0) * TILE})
	for note: Dictionary in data.get("notes", []):
		plan["notes"].append({"text": note["text"],
				"at": Vector2(ends[note["street"]].y + 5, ends[note["at"]].x - 1) * TILE})
	_extras(data, plan, rects)
	_buildings(data, plan, rects)
	_clear_fronts(plan)
	_car(data, plan, rects)
	plan["seconds"] = Vector2((columns[-1] - columns[0]) / TILES_PER_SECOND, (rows[-1] - rows[0]) / TILES_PER_SECOND)
	plan["metres_per_tile"] = 1.0 / per_metre
	return plan


static func _empty(size: Vector2i) -> Dictionary:
	return {"size": size, "open": [] as Array[Rect2i], "roads": [] as Array[Rect2i], "paved": [] as Array[Rect2i],
			"lawns": [] as Array[Rect2i], "water": [] as Array[Rect2i], "rails": [] as Array[Rect2i],
			"notes": [] as Array[Dictionary], "streets": [] as Array[Dictionary], "signs": [] as Array[Dictionary],
			"art": [] as Array[Dictionary], "places": [] as Array[Dictionary], "drive": PackedVector2Array(),
			"fronts": [] as Array[Dictionary], "walks": [] as Array[Rect2i], "diagonals": [] as Array[Dictionary]}


## The pieces only one neighborhood has: a delivery court, a rail crossing, a
## diagonal, an arch and a waterfront gantry.
func _extras(data: Dictionary, plan: Dictionary, rects: Dictionary[String, Rect2i]) -> void:
	if data.has("court"):
		var cx: Array = data["court"]["between_x"]
		var cy: Array = data["court"]["between_y"]
		var left: int = rects[cx[0]].end.x
		var top: int = rects[cy[0]].end.y
		var mid := Vector2i((left + rects[cx[1]].position.x) / 2, (top + rects[cy[1]].position.y) / 2)
		var yard := Rect2i(mid.x - 8, mid.y - 9, 16, 9)
		for rect: Rect2i in [yard, Rect2i(mid.x - 2, top, 4, yard.position.y - top),
				Rect2i(left, yard.position.y + 3, yard.position.x - left, 3)]:
			plan["open"].append(rect)
			plan["paved"].append(rect)
		plan["notes"].append({"text": "LOADING COURT", "at": Vector2(yard.get_center()) * TILE})
	if data.has("rail"):
		var between: Array = data["rail"]["between"]
		var road: Rect2i = rects[data["rail"]["over"]]
		var mid: int = (rects[between[0]].end.y + rects[between[1]].position.y) / 2
		plan["rails"].append(Rect2i(road.position.x, mid - 2, road.size.x, 4))
	if data.has("diagonal"):
		var diagonal: Dictionary = data["diagonal"]
		var corner := Vector2i(rects[diagonal["from_x"]].position.x, rects[diagonal["from_y"]].position.y)
		for i: int in int(diagonal["steps"]):
			var step := Rect2i(corner.x - 2 * i, corner.y - 2 * (i + 1), STREET, 2)
			plan["open"].append(step)
			plan["paved"].append(step)
		plan["diagonals"].append({"corner": corner, "steps": int(diagonal["steps"])})
		plan["notes"].append({"text": diagonal["name"], "at": Vector2(corner.x - 14, corner.y - 18) * TILE})
	if data.has("arch"):
		var road: Rect2i = rects[data["arch"]["street"]]
		var across: Rect2i = rects[data["arch"]["at"]]
		plan["art"].append({"arch": true, "at": Vector2(road.position.x + STREET / 2.0, across.position.y) * TILE,
				"width": float((STREET - 1) * TILE)})
	if data.has("gantry"):
		var road: Rect2i = rects[data["gantry"]["street"]]
		# Open boardwalk from the end of the street to the river.
		var walk := Rect2i(WATER_DEPTH, road.position.y - 2, road.position.x - WATER_DEPTH, STREET + 4)
		plan["open"].append(walk)
		plan["paved"].append(walk)
		plan["walks"].append(walk)
		plan["art"].append({"scene": "lic_gantry", "name": "Gantry", "door": "gantry_plaza", "label": "Gantry Plaza", "at": Vector2(walk.position.x + 6, walk.position.y + 4) * TILE})
		plan["places"].append({"id": "gantry_plaza", "name": "Gantry Plaza", "kind": "landmark",
				"interior": VENUES + "gantry_plaza.tscn", "cell": Vector2i(walk.position.x + 6, walk.position.y + 5)})
	for span: Dictionary in data.get("spans", []):
		var road: Rect2i = rects[span["street"]]
		var down: bool = road.size.y > road.size.x
		var from: int = (rects[span["from"]].end.y if down else rects[span["from"]].end.x) + 6
		var to: int = (rects[span["to"]].position.y if down else rects[span["to"]].position.x) - 4
		var at: int = from
		while at <= to:
			var crossing: bool = rects.values().any(func(other: Rect2i) -> bool:
				return other != road and other.intersects(Rect2i(road.position.x, at - 1, STREET, 2) if down else Rect2i(at - 6, road.position.y, 12, STREET)))
			if not crossing:
				var foot := Vector2(road.position.x + STREET / 2.0, at) if down else Vector2(at, road.position.y + 1.25)
				plan["art"].append({"scene": span["art"], "name": "Elevated%d" % plan["art"].size(), "at": foot * TILE, "overhead": true})
			at += int(span["every"])


## An elevated bay whose column would stand in front of a shop on the same
## kerb moves to straddle it: the columns are wider apart than a front.
static func _clear_fronts(plan: Dictionary) -> void:
	for bay: Dictionary in plan["art"]:
		if not bay.get("overhead", false):
			continue
		for front: Dictionary in plan["art"]:
			if not front.has("door_x"):
				continue
			var rise: float = bay["at"].y - front["at"].y
			if rise < 0.0 or rise > 96.0:
				continue
			var half: float = float(front.get("width", 224.0)) / 2.0 + 16.0
			if [-142.0, 142.0].any(func(x: float) -> bool: return absf(bay["at"].x + x - front["at"].x) < half):
				bay["at"] = Vector2(front["at"].x, bay["at"].y)
				break


## Each listed shopfront, on the north side of an avenue (art faces south) or
## set back in a pocket off a north-south street.
func _buildings(data: Dictionary, plan: Dictionary, rects: Dictionary[String, Rect2i]) -> void:
	var taken: Array[Rect2i] = []
	for entry: Dictionary in data.get("buildings", []):
		var road: Rect2i = rects[entry["street"]]
		var wide: int = int(entry.get("wide", FRONT.x))
		var tall: int = int(entry.get("height", 7)) if entry.has("shop_tile") else FRONT.y
		if entry.has("art"):
			var probe: Node2D = (load(KIT + String(entry["art"]) + ".tscn") as PackedScene).instantiate()
			var texture: Texture2D = (probe.get_node(^"Art") as Sprite2D).texture
			wide = ceili(texture.get_width() / float(TILE))
			tall = ceili(texture.get_height() / float(TILE))
			probe.free()
		var foot: Vector2i
		if entry.has("side"):
			var a: Rect2i = rects[entry["at"]]
			var b: Rect2i = rects[entry["to"]]
			var low: int = mini(a.end.y, b.end.y)
			var high: int = maxi(a.position.y, b.position.y)
			var front: int = clampi(low + roundi((high - low) * float(entry["t"])), low + tall, high - 4)
			var pocket := Rect2i(road.end.x if entry["side"] == "east" else road.position.x - wide - 1, front, wide + 1, 4)
			plan["open"].append(pocket)
			plan["paved"].append(pocket)
			foot = Vector2i(pocket.position.x + pocket.size.x / 2, front)
		else:
			var cross: Rect2i = rects[entry["at"]]
			var dx: int = int(entry["dx"])
			var near: int = cross.end.x + dx if dx > 0 else cross.position.x + dx
			foot = Vector2i(near + (wide / 2 if dx > 0 else -wide / 2), road.position.y)
		var box := Rect2i(foot.x - wide / 2, foot.y - tall, wide, tall)
		for other: Rect2i in plan["open"]:
			assert(not other.intersects(box), "%s: %s overlaps open ground %s %s" % [data["id"], entry["id"], other, box])
		for other: Rect2i in taken:
			assert(not other.intersects(box), "%s: %s overlaps another front" % [data["id"], entry["id"]])
		assert(Rect2i(Vector2i.ZERO, plan["size"]).encloses(box), "%s: %s is off the map" % [data["id"], entry["id"]])
		taken.append(box)
		var piece: Dictionary = {"name": String(entry["id"]).to_pascal_case(), "at": Vector2(foot * TILE)}
		if entry["kind"] != "home":
			piece["door_x"] = 0.0
			piece["kind"] = entry["kind"]
		if entry.has("shop_tile"):
			piece["shop_tile"] = int(entry["shop_tile"])
			piece["atlas"] = "res://assets/environment/%s/%s.png" % [data["id"], entry.get("atlas", "shops")]
			piece["height"] = tall * TILE
			piece["width"] = wide * TILE
		elif entry.has("art"):
			piece["scene"] = entry["art"]
		else:
			piece["front"] = entry["sign"]
			piece["width"] = float(wide * TILE - 8)
		if entry.has("door"):
			piece["door"] = entry["door"]
			piece["label"] = entry["name"]
		plan["art"].append(piece)
		var room: String = VENUES + String(entry["door"]) + ".tscn" if entry.has("shop_tile") and entry["kind"] in ["food", "shop", "landmark", "office"] else ""
		plan["places"].append({"interior": room, "id": entry["id"], "name": entry["name"], "kind": entry["kind"], "cell": Vector2i(foot.x, foot.y)})


func _car(data: Dictionary, plan: Dictionary, rects: Dictionary[String, Rect2i]) -> void:
	var car: Dictionary = data["car"]
	var road: Rect2i = rects[car["street"]]
	var cross: Rect2i = rects[car["at"]]
	var dx: int = int(car["dx"])
	var x: int = cross.end.x + dx if dx > 0 else cross.position.x + dx
	plan["car"] = Vector2(x, road.position.y + 5) * TILE
	plan["spawn"] = Vector2(x, road.position.y + float(car.get("row", 1.5))) * TILE
	var arrive: Array = data["arrival"]
	plan["arrival_name"] = "%s & %s" % arrive


## Each distance as a street's first tile, never closer than a small block.
static func _cells(metres: Array[float], per_metre: float, first: int) -> Array[int]:
	var out: Array[int] = []
	for at: float in metres:
		var cell: int = first + roundi(at * per_metre)
		if not out.is_empty():
			cell = maxi(cell, out[-1] + STREET + BLOCK_MIN)
		out.append(cell)
	return out


## A place with no streets (Malba: one estate): the road outside, the gate,
## the circular drive, the house and the terrace above the water.
func _plots(data: Dictionary) -> Dictionary:
	var grounds: Dictionary = data["grounds"]
	var plan: Dictionary = _empty(Vector2i(int(grounds["size"][0]), int(grounds["size"][1])))
	for value: Array in grounds["open"]:
		plan["open"].append(_rect(value))
	plan["roads"].append(plan["open"][0])
	plan["lawns"].append(plan["open"][2])
	plan["paved"].append(plan["open"][1])
	plan["paved"].append(_rect(grounds["terrace"]))
	for entry: Dictionary in grounds["water"]:
		plan["water"].append(_rect(entry["rect"]))
		plan["notes"].append({"text": entry["name"], "at": Vector2(_rect(entry["rect"]).get_center()) * TILE})
	for entry: Dictionary in grounds["notes"]:
		plan["notes"].append({"text": entry["name"], "at": Vector2(entry["at"][0], entry["at"][1]) * TILE})
	var circle: Dictionary = grounds["drive"]
	var middle := Vector2(circle["center"][0], circle["center"][1]) * TILE
	var radius := Vector2(circle["radius"][0], circle["radius"][1]) * TILE
	var drive := PackedVector2Array([Vector2(middle.x, float(circle["gate_y"]) * TILE)])
	for i: int in 33:
		var angle: float = PI / 2.0 + TAU * i / 32.0
		drive.append(middle + Vector2(cos(angle), sin(angle)) * radius)
	plan["drive"] = drive
	var house := Vector2(grounds["house"][0], grounds["house"][1]) * TILE
	var gate := Vector2(grounds["gate"][0], grounds["gate"][1]) * TILE
	plan["art"].append({"scene": "malba_villa", "name": "House", "at": house})
	plan["art"].append({"scene": "malba_gate", "name": "Gate", "at": gate, "latch": true})
	plan["places"].append({"id": "distefano_house", "name": "DiStefano house", "kind": "home", "cell": Vector2i(house) / TILE})
	plan["car"] = Vector2(grounds["car"][0], grounds["car"][1]) * TILE
	plan["spawn"] = Vector2(grounds["arrival"][0], grounds["arrival"][1]) * TILE
	plan["arrival_name"] = grounds["arrival_name"]
	plan["seconds"] = Vector2(plan["open"][2].size) / TILES_PER_SECOND
	plan["metres_per_tile"] = 2.0
	return plan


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


static func _pixels(rects: Array[Rect2i]) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for rect: Rect2i in rects:
		out.append(Rect2(rect.position * TILE, rect.size * TILE))
	return out


func _save(data: Dictionary, plan: Dictionary) -> bool:
	const Parts := preload("res://tools/level_parts.gd")
	var id: String = data["id"]
	var size: Vector2i = plan["size"]
	var scene_path: String = SCENE_DIR + id + ".tscn"
	var root := Node2D.new()
	root.set_script(load("res://src/levels/queens/queens_street.gd"))
	root.name = id.to_pascal_case()
	var ground := Node2D.new()
	ground.set_script(load("res://src/world/neighborhood/queens_ground.gd"))
	ground.name = "Streets"
	ground.z_index = -10
	Parts.own(root, root, ground)
	var solids: Array[Rect2i] = _solids(size, plan["open"] + plan["water"])
	var walls := StaticBody2D.new()
	walls.name = "Blocks"
	walls.collision_mask = 0
	Parts.own(root, root, walls)
	var barriers: Array[Rect2i] = solids + plan["water"]
	for i: int in barriers.size():
		var rect := Rect2(barriers[i].position * TILE, barriers[i].size * TILE)
		var box := RectangleShape2D.new()
		box.size = rect.size
		var shape := CollisionShape2D.new()
		shape.name = "Block%d" % i
		shape.shape = box
		shape.position = rect.get_center()
		Parts.own(root, walls, shape)
	ground.set(&"style", data["style"])
	ground.set(&"size", Vector2(size * TILE))
	ground.set(&"blocks", _pixels(solids))
	ground.set(&"water", _pixels(plan["water"]))
	ground.set(&"streets", _pixels(plan["roads"]))
	ground.set(&"paved", _pixels(plan["paved"]))
	ground.set(&"lawns", _pixels(plan["lawns"]))
	ground.set(&"rails", _pixels(plan["rails"]))
	ground.set(&"drive", plan["drive"])
	ground.set(&"notes", plan["notes"])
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
	Parts.add_spawn(root, world, &"car", plan["spawn"], Vector2.DOWN)
	var prompts: Dictionary = {}
	plan_fronts = plan["fronts"]
	for piece: Dictionary in plan["art"]:
		_place(Parts, root, world, piece, prompts)
	root.set(&"door_prompts", prompts)
	for i: int in plan["signs"].size():
		var post := Node2D.new()
		post.set_script(load("res://src/world/neighborhood/queens_sign.gd"))
		post.name = "Corner%d" % i
		post.position = Vector2(plan["signs"][i]["at"])
		post.set(&"across", plan["signs"][i]["across"])
		post.set(&"down", plan["signs"][i]["down"])
		Parts.own(root, world, post)
	_park(Parts, root, world, plan["car"])
	if data.has("crowd"):
		Crowd.new().build(Parts, root, world, data, plan, _table_rects(plan))
	var camera: Camera2D = (load("res://src/camera/game_camera.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	Parts.own(root, root, camera)
	camera.unique_name_in_owner = true
	camera.set(&"target", player)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = size.x * TILE
	camera.limit_bottom = size.y * TILE
	Parts.add_dialogue_box(root, player)
	Parts.add_menus(root, player)

	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, scene_path)
	root.free()

	var hood := Neighborhood.new()
	hood.id = StringName(id)
	hood.display_name = data["name"]
	hood.music_cue = StringName(String(data["music"]))
	hood.maps[id] = {"scene": scene_path, "blockout": "", "origin": Vector2i.ZERO, "size": size}
	hood.streets.assign(plan["streets"])
	# Rooms built elsewhere that belong to a place here (the Malba estate).
	for place_id: String in data.get("rooms", {}):
		for room: String in data["rooms"][place_id]:
			hood.interiors[room] = place_id
	for place: Dictionary in plan["places"]:
		hood.places.append({"id": place["id"], "name": place["name"], "kind": place["kind"], "map": id,
				"cell": place["cell"], "interior": place.get("interior", "")})
	hood.arrivals.append({"id": "car", "name": plan["arrival_name"], "map": id, "spawn": "car"})
	if err == OK:
		err = ResourceSaver.save(hood, TABLE_DIR + id + ".tres")
	var seconds: Vector2 = plan["seconds"]
	print("%s: %s, %dx%d tiles, %.1f m a tile, across %d s west-east, %d s north-south, %d blocks"
			% [id, error_string(err), size.x, size.y, plan["metres_per_tile"], seconds.x, seconds.y, solids.size()])
	return err == OK


## One storefront, span, arch or placeholder front; a venue's also gets its
## door and the spot one comes out at.
func _place(Parts: GDScript, root: Node, world: Node2D, piece: Dictionary, prompts: Dictionary) -> void:
	var at: Vector2 = piece["at"]
	var node: Node2D
	var door_x: float = 0.0
	if piece.has("shop_tile"):
		var tile: int = piece["shop_tile"]
		var shop := Sprite2D.new()
		shop.name = piece["name"]
		shop.texture = load(piece["atlas"])
		shop.region_enabled = true
		var cell := shop.texture.get_size() / Vector2(2, 1 if String(piece["atlas"]).ends_with("/truck.png") else 2)
		shop.region_rect = Rect2(Vector2(tile % 2, tile / 2) * cell, cell).grow(-4)
		shop.offset.y = -shop.region_rect.size.y / 2.0
		shop.scale = Vector2(piece["width"], piece["height"]) / shop.region_rect.size
		node = shop
	elif piece.has("scene"):
		node = (load(KIT + String(piece["scene"]) + ".tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		node.name = piece["name"]
		var entrance: Node2D = node.get_node_or_null(^"Entrance") as Node2D
		if entrance != null:
			door_x = entrance.position.x
	elif piece.has("arch"):
		node = Node2D.new()
		node.set_script(load("res://src/world/neighborhood/queens_arch.gd"))
		node.name = "Arch"
		node.set(&"width", piece["width"])
	else:
		node = Node2D.new()
		node.set_script(load("res://src/world/neighborhood/queens_front.gd"))
		node.name = piece["name"]
		node.set(&"sign_text", piece["front"])
		node.set(&"width", piece["width"])
		node.set(&"wall", WALLS[absi(String(piece["front"]).hash()) % WALLS.size()])
	node.position = at
	Parts.own(root, world, node)
	if piece.has("door_x"):
		var venue_kind: String = piece.get("kind", "")
		plan_fronts.append({"at": at, "door_x": door_x, "goods": venue_kind in ["food", "shop"]})
	if piece.get("overhead", false):
		node.add_to_group(&"overhead", true)
	if piece.has("door"):
		var venue: String = piece["door"]
		var door_name: String = "Door_" + venue
		Parts.add_door(root, world, door_name, Rect2(at.x + door_x - 24.0, at.y, 48.0, 12.0), VENUES + venue + ".tscn", &"entrance")
		Parts.add_spawn(root, world, StringName(venue), at + Vector2(door_x, 40.0), Vector2.DOWN)
		prompts[door_name] = piece["label"]
	if piece.get("latch", false):
		var latch: Node2D = _prop(Parts, root, world, "GateLatch", at + Vector2(0, 4), Vector2(64, 8), false)
		latch.set(&"reach", Vector2(160, 72))


func _prop(Parts: GDScript, root: Node, world: Node2D, prop_name: String, base: Vector2, size: Vector2, solid: bool) -> Node2D:
	var prop: Node2D = (load("res://src/world/props/placeholder_block.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	prop.set_script(load("res://src/world/props/story_prop.gd"))
	prop.name = prop_name
	prop.position = base
	prop.set(&"size", size)
	prop.set(&"footprint_height", size.y)
	prop.set(&"color", Color(0, 0, 0, 0))
	prop.set(&"solid", solid)
	prop.set(&"interactive", true)
	Parts.own(root, world, prop)
	prop.unique_name_in_owner = true
	return prop


## The brothers' car, waiting where they left it (James's sedan).
func _park(Parts: GDScript, root: Node, world: Node2D, base: Vector2) -> void:
	var footprint: Vector2 = Vector2(120, 56) * MapScale.VEHICLE
	var car: Node2D = _prop(Parts, root, world, "DiStefanoCar", base, footprint, true)
	car.set(&"reach", Vector2(220, 160))
	var sprite := Sprite2D.new()
	sprite.name = "Art"
	sprite.texture = load("res://assets/environment/whitestone/props/sedan.png")
	sprite.rotation = -PI / 2.0
	sprite.position = Vector2(0, -30) * MapScale.VEHICLE
	sprite.scale = Vector2.ONE * MapScale.VEHICLE
	Parts.own(root, car, sprite)
