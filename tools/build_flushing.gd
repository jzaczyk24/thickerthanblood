extends "res://tools/build_queens_streets.gd"
## Builds downtown Flushing (FL01, ADR 0048) from
## tools/data/queens/flushing.json: the street, its table in
## data/neighborhoods/, the shops and the four floors of the arcade.
##
##   godot --headless --path . -s res://tools/build_flushing.gd

const DATA: String = SOURCE_DIR + "flushing.json"
const ARCADE_DIR: String = "res://src/levels/queens/arcade/"
const STREET_SCENE: String = SCENE_DIR + "flushing.tscn"
const FRONT_TALL: int = 8
## Filler frontage: width and height of one walk-up, in tiles.
const FILL := Vector2i(7, 5)
const SIDE_DEPTH: int = 3
const SIDE_LENGTH: int = 6
const ROOMS: Array[String] = ["arcade_ground", "arcade_second", "arcade_basement", "arcade_service"]


const SHOP_DIR: String = "res://src/levels/queens/shops/"
const SHOP_DATA: String = "res://tools/data/flushing_shops.json"


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(SHOP_DIR)
	DirAccess.make_dir_recursive_absolute(ARCADE_DIR)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var shops: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SHOP_DATA))
	var ok: bool = true
	for piece: Dictionary in data["fronts"] + data["pockets"]:
		var id: String = piece["id"]
		if shops.has(id):
			piece["door"] = "shops/" + id
			piece["spawn"] = id
			piece["interior"] = SHOP_DIR + id + ".tscn"
			ok = _build_room(id, shops[id], piece["name"]) and ok
	ok = _build_street(data) and ok
	for room: String in ROOMS:
		ok = _build_room(room) and ok
	quit(0 if ok else 1)


static func _v(cell: Array) -> Vector2:
	return Vector2(float(cell[0]), float(cell[1])) * TILE


## {name -> Rect2i} of every street, sidewalks included.
func _street_rects(data: Dictionary) -> Dictionary[String, Rect2i]:
	var rects: Dictionary[String, Rect2i] = {}
	var ends: Dictionary[String, Vector2i] = {}
	for entry: Dictionary in data["north_south"]:
		var width: int = int(entry["width"])
		var left: int = int(entry["x"]) - width / 2
		ends[entry["name"]] = Vector2i(left, left + width)
	for entry: Dictionary in data["east_west"]:
		var width: int = int(entry["width"])
		var top: int = int(entry["y"]) - width / 2
		ends[entry["name"]] = Vector2i(top, top + width)
	for entry: Dictionary in data["north_south"]:
		var x: Vector2i = ends[entry["name"]]
		var from: int = ends[entry["from"]].x
		var to: int = ends[entry["to"]].y if entry.has("to") else int(entry["to_y"])
		rects[entry["name"]] = Rect2i(x.x, from, x.y - x.x, to - from)
	for entry: Dictionary in data["east_west"]:
		var y: Vector2i = ends[entry["name"]]
		var from: int = ends[entry["from"]].x
		var to: int = ends[entry["to"]].y
		rects[entry["name"]] = Rect2i(from, y.x, to - from, y.y - y.x)
	return rects


func _build_street(data: Dictionary) -> bool:
	const Parts := preload("res://tools/level_parts.gd")
	var size := Vector2i(int(data["size"][0]), int(data["size"][1]))
	var rects: Dictionary[String, Rect2i] = _street_rects(data)
	var open: Array[Rect2i] = []
	var roads: Array[Rect2i] = []
	var paved: Array[Rect2i] = []
	var streets: Array[Dictionary] = []
	var signs: Array[Dictionary] = []
	for group: String in ["north_south", "east_west"]:
		for entry: Dictionary in data[group]:
			var rect: Rect2i = rects[entry["name"]]
			open.append(rect)
			roads.append(rect)
			var a: Vector2
			var b: Vector2
			if group == "north_south":
				a = Vector2(rect.position.x + rect.size.x / 2.0, rect.position.y)
				b = Vector2(a.x, rect.end.y)
			else:
				a = Vector2(rect.position.x, rect.position.y + rect.size.y / 2.0)
				b = Vector2(rect.end.x, a.y)
			streets.append({"id": String(entry["name"]).to_snake_case(), "name": entry["name"], "sign": entry["sign"],
					"width": float(entry["width"]), "points": PackedVector2Array([a, b])})
	# Kissena leaves Main at 41st, heading southeast in steps.
	var k: Dictionary = data["kissena"]
	var main: Rect2i = rects[k["from_x"]]
	var avenue: Rect2i = rects[k["from_y"]]
	var last := Vector2.ZERO
	for i: int in int(k["steps"]):
		var step := Rect2i(main.end.x - 4 + 3 * i, avenue.end.y + 3 * i, int(k["width"]), 3)
		step.size.x = int(k["width"]) + 3
		open.append(step)
		paved.append(step)
		last = Vector2(step.get_center())
	var kissena_start := Vector2(main.position.x + main.size.x / 2.0, avenue.position.y + avenue.size.y / 2.0)
	streets.append({"id": "kissena_blvd", "name": "Kissena Blvd", "sign": "KISSENA BLVD", "width": float(k["width"]),
			"points": PackedVector2Array([kissena_start, Vector2(main.end.x, avenue.end.y), last])})
	for ns: Dictionary in data["north_south"]:
		for ew: Dictionary in data["east_west"]:
			var a: Rect2i = rects[ns["name"]]
			var b: Rect2i = rects[ew["name"]]
			if a.intersects(b):
				signs.append({"at": Vector2i(a.end.x, b.position.y + 1) * TILE + Vector2i(-12, -4),
						"across": ew["sign"], "down": ns["sign"]})

	# The loading court and its two alleys.
	var court: Dictionary = data["court"]
	var yard: Rect2i = _rect(court["yard"])
	for rect: Rect2i in [yard, _rect(court["alleys"][0]), _rect(court["alleys"][1])]:
		open.append(rect)
		paved.append(rect)

	# Pockets: a front facing south, set back off a north-south street.
	var pocket_fronts: Array[Dictionary] = []
	for entry: Dictionary in data["pockets"]:
		var road: Rect2i = rects[entry["street"]]
		var wide: int = int(entry.get("wide", 0))
		if entry.has("art"):
			var probe: Node2D = (load(KIT + String(entry["art"]) + ".tscn") as PackedScene).instantiate()
			wide = ceili((probe.get_node(^"Art") as Sprite2D).texture.get_width() / float(TILE))
			probe.free()
		var front_y: int = int(entry["y"])
		var pocket := Rect2i(road.end.x if entry["side"] == "east" else road.position.x - wide - 1, front_y, wide + 1, 4)
		open.append(pocket)
		paved.append(pocket)
		var piece: Dictionary = entry.duplicate()
		piece["foot"] = Vector2i(pocket.position.x + pocket.size.x / 2, front_y)
		piece["wide"] = wide
		pocket_fronts.append(piece)

	# Named fronts on the north side of an avenue.
	var all_fronts: Array[Dictionary] = []
	for entry: Dictionary in data["fronts"]:
		var piece: Dictionary = entry.duplicate()
		var road: Rect2i = rects[entry["on"]]
		if entry.has("art"):
			var probe: Node2D = (load(KIT + String(entry["art"]) + ".tscn") as PackedScene).instantiate()
			var texture: Texture2D = (probe.get_node(^"Art") as Sprite2D).texture
			piece["wide"] = ceili(texture.get_width() / float(TILE))
			probe.free()
		piece["foot"] = Vector2i(int(entry["x"]), road.position.y)
		all_fronts.append(piece)
	all_fronts.append_array(pocket_fronts)

	var taken: Array[Rect2i] = []
	for piece: Dictionary in all_fronts:
		var foot: Vector2i = piece["foot"]
		var box := Rect2i(foot.x - int(piece["wide"]) / 2, foot.y - FRONT_TALL, int(piece["wide"]), FRONT_TALL)
		for other: Rect2i in open:
			assert(not other.intersects(box), "%s overlaps open ground %s %s" % [piece["id"], other, box])
		for other: Rect2i in taken:
			assert(not other.intersects(box), "%s overlaps another front" % piece["id"])
		taken.append(box)
	# The service door's facade on the yard's north wall.
	var service_x: int = int(court["service_door_x"])
	taken.append(Rect2i(service_x - 4, yard.position.y - 5, 8, 5))

	var fill_fronts: Array[Rect2] = []
	var fill_doors: PackedVector2Array = PackedVector2Array()
	for ew: Dictionary in data["east_west"]:
		var road: Rect2i = rects[ew["name"]]
		var x: int = road.position.x
		while x + FILL.x <= road.end.x:
			var box := Rect2i(x, road.position.y - FILL.y, FILL.x, FILL.y)
			if _clear(box, open, taken) and box.position.y >= 0:
				fill_fronts.append(Rect2(box.position * TILE, box.size * TILE))
				if fill_fronts.size() % 3 == 0:
					fill_doors.append(Vector2((x + FILL.x / 2.0) * TILE, road.position.y * TILE))
			x += FILL.x
	var sides: Array[Dictionary] = []
	for ns: Dictionary in data["north_south"]:
		var road: Rect2i = rects[ns["name"]]
		for street_side: int in [1, -1]:
			var x: int = road.position.x - SIDE_DEPTH if street_side == 1 else road.end.x
			var y: int = road.position.y
			while y + SIDE_LENGTH <= road.end.y:
				var box := Rect2i(x, y, SIDE_DEPTH, SIDE_LENGTH)
				if _clear(box, open, taken) and not fill_fronts.any(func(r: Rect2) -> bool:
						return r.intersects(Rect2(box.position * TILE, box.size * TILE))):
					sides.append({"rect": Rect2(box.position * TILE, box.size * TILE), "street_side": street_side})
				y += SIDE_LENGTH

	var root := Node2D.new()
	root.set_script(load("res://src/levels/queens/flushing_street.gd"))
	root.name = "Flushing"
	var ground := Node2D.new()
	ground.set_script(load("res://src/world/neighborhood/queens_ground.gd"))
	ground.name = "Streets"
	ground.z_index = -10
	Parts.own(root, root, ground)
	var solids: Array[Rect2i] = _solids(size, open)
	var walls := StaticBody2D.new()
	walls.name = "Blocks"
	walls.collision_mask = 0
	Parts.own(root, root, walls)
	for i: int in solids.size():
		var rect := Rect2(solids[i].position * TILE, solids[i].size * TILE)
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
	ground.set(&"streets", _pixels(roads))
	ground.set(&"paved", _pixels(paved))
	var rail: Dictionary = data["rail"]
	var rails: Array[Rect2] = [Rect2(0, (int(rail["y"]) - int(rail["height"]) / 2) * TILE, size.x * TILE, int(rail["height"]) * TILE)]
	ground.set(&"rails", rails)
	var notes: Array[Dictionary] = [
		{"text": "LOADING COURT", "at": Vector2(yard.get_center()) * TILE},
		{"text": "LIRR", "at": Vector2(main.position.x - 6, int(rail["y"])) * TILE},
		{"text": "MAIN ST & KISSENA BLVD", "at": Vector2(main.position.x + main.size.x / 2.0, avenue.end.y + 14) * TILE},
	]
	ground.set(&"notes", notes)
	var frontage := Node2D.new()
	frontage.set_script(load("res://src/world/neighborhood/flushing_frontage.gd"))
	frontage.name = "Frontage"
	frontage.z_index = -9
	frontage.set(&"fronts", fill_fronts)
	frontage.set(&"sides", sides)
	var bridges: Array[Rect2] = []
	for ns: Dictionary in data["north_south"]:
		var road: Rect2i = rects[ns["name"]]
		if road.position.y < int(rail["y"]) and road.end.y > int(rail["y"]):
			bridges.append(Rect2(road.position.x * TILE, rails[0].position.y, road.size.x * TILE, rails[0].size.y))
	frontage.set(&"bridges", bridges)
	Parts.own(root, root, frontage)
	Parts.add_bounds(root, Vector2(size * TILE))
	var world := Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	Parts.own(root, root, world)

	var car_road: Rect2i = rects[data["car"]["street"]]
	var car_x: int = int(data["car"]["x"])
	var car_at := Vector2(car_x, car_road.end.y - 4) * TILE
	var car_spawn := Vector2(car_x, car_road.position.y + 1.5) * TILE
	var bus: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/transit/q14.json")) as Dictionary)["stops"][1]
	var bus_spawn := Vector2(bus["arrive"][0], bus["arrive"][1])
	var player: Node2D = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	player.position = bus_spawn
	Parts.own(root, world, player)
	player.unique_name_in_owner = true
	Parts.add_follower(root, world, player)
	Parts.add_spawn(root, world, &"q14", bus_spawn, Vector2.DOWN)
	Parts.add_spawn(root, world, &"car", car_spawn, Vector2.DOWN)

	var prompts: Dictionary = {}
	var places: Array[Dictionary] = []
	var doors: Array[PackedVector2Array] = []
	for piece: Dictionary in all_fronts:
		var foot: Vector2i = piece["foot"]
		var at := Vector2(foot * TILE)
		var node_name: String = String(piece["id"]).to_pascal_case()
		var node: Node2D
		var door_x: float = 0.0
		if piece.has("art"):
			node = (load(KIT + String(piece["art"]) + ".tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
			var entrance: Node2D = node.get_node_or_null(^"Entrance") as Node2D
			if entrance != null:
				door_x = entrance.position.x
		else:
			node = Node2D.new()
			node.set_script(load("res://src/world/neighborhood/flushing_front.gd"))
			node.set(&"sign_text", piece["sign"])
			node.set(&"width", float(int(piece["wide"]) * TILE - 8))
			node.set(&"wall", WALLS[absi(String(piece["sign"]).hash()) % WALLS.size()])
		node.name = node_name
		node.position = at
		Parts.own(root, world, node)
		if piece.has("door"):
			var target: String = piece["door"]
			var scene: String = (ARCADE_DIR if target.begins_with("arcade") else VENUES) + target + ".tscn"
			var spawn: String = String(piece["spawn"]).trim_prefix("arcade_")
			var door_name: String = "Door_" + String(piece["id"])
			if piece.has("interior") or piece["id"] == "flushing_club":
				spawn = "entrance"
			Parts.add_door(root, world, door_name, Rect2(at.x + door_x - 24.0, at.y, 48.0, 12.0), scene, StringName(spawn))
			Parts.add_spawn(root, world, StringName(String(piece["spawn"])), at + Vector2(door_x, 40.0), Vector2.DOWN)
			# Level already offers a prompt for a mapped interior.
			if not piece.has("interior"):
				prompts[door_name] = piece["name"]
		else:
			_anchor(Parts, root, world, node_name + "Door", at + Vector2(door_x, 0), "Enter %s" % piece["name"])
		var place: Dictionary = {"id": piece["id"], "name": piece["name"], "kind": piece["kind"], "map": "flushing",
				"cell": foot, "interior": piece.get("interior", ""), "known": piece.get("known", false)}
		places.append(place)
		var way := PackedVector2Array([at + Vector2(door_x, 8.0), at + Vector2(door_x, 40.0)])
		if piece.has("street"):
			var road: Rect2i = rects[piece["street"]]
			var walk_x: float = (road.end.x - 1.0) if piece["side"] == "west" else (road.position.x + 1.0)
			way.append(Vector2(walk_x * TILE, at.y + 40.0))
		else:
			way[1] = Vector2(way[1].x, (foot.y + 1.0) * TILE)
		doors.append(way)
	for at: Vector2 in fill_doors:
		doors.append(PackedVector2Array([at + Vector2(0, 8), at + Vector2(0, TILE)]))
	# The court, the rail crossing and the corner are places on the map too.
	places.append({"id": "loading_court", "name": "Loading court", "kind": "landmark", "map": "flushing",
			"cell": Vector2i(yard.position.x + yard.size.x / 2, yard.position.y + yard.size.y / 2), "interior": "", "known": true})
	places.append({"id": "lirr_crossing", "name": "LIRR crossing", "kind": "landmark", "map": "flushing",
			"cell": Vector2i(int(main.position.x + main.size.x / 2.0), int(rail["y"])), "interior": "", "known": true})

	# The service door into the arcade's back corridor.
	var back := Node2D.new()
	back.set_script(load("res://src/world/neighborhood/flushing_front.gd"))
	back.name = "ServiceDoor"
	back.position = Vector2(service_x, yard.position.y) * TILE
	back.set(&"sign_text", "DELIVERIES")
	back.set(&"width", 7.0 * TILE)
	back.set(&"wall", Color("5e5a5e"))
	Parts.own(root, world, back)
	var service_at: Vector2 = back.position
	Parts.add_door(root, world, "Door_arcade_service", Rect2(service_at.x - 24.0, service_at.y, 48.0, 12.0),
			ARCADE_DIR + "arcade_service.tscn", &"north")
	Parts.add_spawn(root, world, &"arcade_court", service_at + Vector2(0, 40.0), Vector2.DOWN)

	for i: int in signs.size():
		var post := Node2D.new()
		post.set_script(load("res://src/world/neighborhood/queens_sign.gd"))
		post.name = "Corner%d" % i
		post.position = Vector2(signs[i]["at"])
		post.set(&"across", signs[i]["across"])
		post.set(&"down", signs[i]["down"])
		Parts.own(root, world, post)
	_park(Parts, root, world, car_at)

	var marks: Array[Dictionary] = []
	var subway: PackedVector2Array = PackedVector2Array()
	for i: int in data["subway"].size():
		var cell: Array = data["subway"][i]["cell"]
		var at: Vector2 = _v(cell) + Vector2(16, 16)
		var stair := Node2D.new()
		stair.set_script(load("res://src/world/neighborhood/subway_stair.gd"))
		stair.name = "Subway%d" % (i + 1)
		stair.position = at
		Parts.own(root, world, stair)
		_anchor(Parts, root, world, "SubwayDoor%d" % (i + 1), at, "Take the 7")
		subway.append(at + Vector2(0, 8))
		marks.append({"kind": "subway", "map": "flushing", "cell": Vector2i(int(cell[0]), int(cell[1]))})

	var bus_stops: Array[Dictionary] = []
	var waits: PackedVector2Array = PackedVector2Array()
	for i: int in data["bus_stops"].size():
		var stop: Dictionary = data["bus_stops"][i]
		var cell := Vector2i(int(stop["cell"][0]), int(stop["cell"][1]))
		var at := Vector2(cell * TILE) + Vector2(16, 24)
		var pole: Node2D = (load("res://src/world/props/street_prop.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		pole.set_script(load("res://src/world/props/bus_stop.gd"))
		pole.name = "BusStop%d" % (i + 1)
		pole.position = at
		pole.set(&"texture", load("res://assets/placeholder/props/bus_stop.png"))
		pole.set(&"base", Vector2i(12, 84))
		pole.set(&"footprint_radius", 3.0)
		pole.set(&"routes", PackedStringArray(stop["routes"]))
		Parts.own(root, world, pole)
		for n: int in [-2, -1, 1, 2]:
			waits.append(at + Vector2(n * 22.0, 4.0))
		bus_stops.append({"map": "flushing", "cell": cell, "side": stop["side"],
				"routes": PackedStringArray(stop["routes"]), "name": stop["name"]})

	# Sidewalks, one line down each side of every street.
	var routes: Array[PackedVector2Array] = []
	for ns: Dictionary in data["north_south"]:
		var road: Rect2i = rects[ns["name"]]
		for x: float in [road.position.x + 1.0, road.end.x - 1.0]:
			routes.append(PackedVector2Array([Vector2(x, road.position.y + 1) * TILE, Vector2(x, road.end.y - 1) * TILE]))
	for ew: Dictionary in data["east_west"]:
		var road: Rect2i = rects[ew["name"]]
		for y: float in [road.position.y + 1.0, road.end.y - 1.0]:
			routes.append(PackedVector2Array([Vector2(road.position.x + 1, y) * TILE, Vector2(road.end.x - 1, y) * TILE]))
	var groups: PackedVector2Array = PackedVector2Array([
		Vector2(main.end.x - 1, rects["Roosevelt Ave"].position.y - 14) * TILE,
		Vector2(main.position.x + 1, rects["39th Ave"].end.y + 20) * TILE,
		Vector2(rects["Roosevelt Ave"].position.x + 300, rects["Roosevelt Ave"].position.y + 1) * TILE,
		Vector2(main.position.x + 1, rects["38th Ave"].end.y + 12) * TILE,
		Vector2(main.end.x - 1, rects["37th Ave"].end.y + 40) * TILE,
		Vector2(yard.position.x + 4, yard.end.y - 3) * TILE,
		Vector2(rects["Prince St"].end.x - 1, 400) * TILE,
		Vector2(rects["Roosevelt Ave"].position.x + 440, rects["Roosevelt Ave"].end.y - 1) * TILE,
	])
	var deliveries: Array[PackedVector2Array] = []
	for piece: Dictionary in all_fronts:
		if piece["id"] in ["main_street_deli", "golden_dragon_bbq", "shanghai_johnnys", "kowloon_bakery", "modells"]:
			var at := Vector2((piece["foot"] as Vector2i) * TILE)
			deliveries.append(PackedVector2Array([at + Vector2(96, 40), at + Vector2(-96, 40)]))
	deliveries.append(PackedVector2Array([Vector2(yard.position.x + 3, yard.position.y + 6) * TILE,
			Vector2(yard.end.x - 3, yard.position.y + 10) * TILE]))
	var crowd := Node2D.new()
	crowd.set_script(load("res://src/world/pedestrians/pedestrian_director.gd"))
	crowd.name = "Pedestrians"
	crowd.set(&"routes", routes)
	crowd.set(&"doors", doors)
	crowd.set(&"subway", subway)
	crowd.set(&"waits", waits)
	crowd.set(&"groups", groups)
	crowd.set(&"deliveries", deliveries)
	Parts.own(root, world, crowd)

	_zones(Parts, root, world, data, rects, subway, waits, yard)

	root.set(&"door_prompts", prompts)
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
		err = ResourceSaver.save(packed, STREET_SCENE)
		_steady(STREET_SCENE)
	root.free()

	var hood := Neighborhood.new()
	hood.id = &"flushing"
	hood.display_name = data["name"]
	hood.music_cue = StringName(String(data["music"]))
	hood.maps["flushing"] = {"scene": STREET_SCENE, "blockout": "", "origin": Vector2i.ZERO, "size": size}
	hood.streets.assign(streets)
	hood.places.assign(places)
	hood.marks.assign(marks)
	hood.bus_stops.assign(bus_stops)
	for room: String in ROOMS:
		hood.interiors[ARCADE_DIR + room + ".tscn"] = "arcade"
	for point: Dictionary in data["arrivals"]:
		hood.arrivals.append({"id": point["id"], "name": point["name"], "map": "flushing", "spawn": point["id"]})
	if err == OK:
		err = ResourceSaver.save(hood, TABLE_DIR + "flushing.tres")
	var northern: Rect2i = rects["Northern Blvd"]
	var south: Rect2i = rects["41st Ave"]
	print("flushing: %s, %dx%d tiles, %d blocks, %d filler fronts, %d side strips; Northern to 41st %d tiles = %.0f s walking"
			% [error_string(err), size.x, size.y, solids.size(), fill_fronts.size(), sides.size(),
			south.position.y - northern.position.y, (south.position.y - northern.position.y) / TILES_PER_SECOND])
	return err == OK


static func _clear(box: Rect2i, open: Array[Rect2i], taken: Array[Rect2i]) -> bool:
	return not open.any(func(r: Rect2i) -> bool: return r.intersects(box)) \
			and not taken.any(func(r: Rect2i) -> bool: return r.intersects(box))


## A doorway that says it is closed until its inside exists.
func _anchor(Parts: GDScript, root: Node, world: Node2D, anchor_name: String, at: Vector2, verb: String,
		line: String = "") -> void:
	var area := Area2D.new()
	area.set_script(load("res://src/world/neighborhood/storefront_anchor.gd"))
	area.name = anchor_name
	area.position = at
	area.set(&"prompt_verb", verb)
	area.set(&"line", line)
	Parts.own(root, world, area)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = Vector2(48, 24)
	shape.shape = box
	shape.position = Vector2(0, 0)
	Parts.own(root, area, shape)


## Where James's recordings will play (docs/flushing/FL01_AUDIO_REQUEST.md).
func _zones(Parts: GDScript, root: Node, world: Node2D, data: Dictionary, rects: Dictionary[String, Rect2i],
		subway: PackedVector2Array, waits: PackedVector2Array, yard: Rect2i) -> void:
	var zones: Array[Array] = []
	for at: Vector2 in subway:
		zones.append(["subway_entrance", Rect2(at - Vector2(128, 96), Vector2(256, 192))])
	for i: int in range(0, waits.size(), 4):
		zones.append(["bus_stop", Rect2(waits[i] - Vector2(96, 64), Vector2(288, 128))])
	var main: Rect2i = rects["Main St"]
	var roosevelt: Rect2i = rects["Roosevelt Ave"]
	zones.append(["main_and_roosevelt", Rect2(main.position * TILE, main.size * TILE).grow(0).intersection(
			Rect2(0, (roosevelt.position.y - 8) * TILE, data["size"][0] * TILE, (roosevelt.size.y + 16) * TILE))])
	for entry: Dictionary in data["fronts"] + data["pockets"]:
		if entry["id"] in ["shanghai_johnnys", "golden_dragon_bbq", "flushing_dumplings"]:
			var y: float = (int(entry["y"]) if entry.has("y") else roosevelt.position.y) * TILE
			var x: float = (float(entry["x"]) * TILE) if entry.has("x") else 0.0
			if entry.has("street"):
				var road: Rect2i = rects[entry["street"]]
				x = (road.end.x + 4 if entry["side"] == "east" else road.position.x - 4) * TILE
			zones.append(["restaurant_exhaust", Rect2(x - 160, y - 32, 320, 128)])
	zones.append(["loading_court", Rect2(yard.position * TILE, yard.size * TILE)])
	var rail: Dictionary = data["rail"]
	zones.append(["lirr_crossing", Rect2(main.position.x * TILE - 256, (int(rail["y"]) - 8) * TILE, main.size.x * TILE + 512, 16 * TILE)])
	for i: int in zones.size():
		add_zone(Parts, root, world, "Zone%d_%s" % [i, zones[i][0]], StringName(String(zones[i][0])), zones[i][1])


static func add_zone(Parts: GDScript, root: Node, parent: Node, zone_name: String, zone_id: StringName, rect: Rect2) -> void:
	var zone := Area2D.new()
	zone.set_script(load("res://src/world/audio_zone.gd"))
	zone.name = zone_name
	zone.position = rect.get_center()
	zone.set(&"zone_id", zone_id)
	Parts.own(root, parent, zone)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	Parts.own(root, zone, shape)


# ---- the arcade ---------------------------------------------------------------

## Rooms in tiles. "doors": [name, rect, target scene, spawn]; "spawns":
## [id, cell, facing]; "solid": rects nobody walks through; "draw": shapes.
static func _room_plan(room: String) -> Dictionary:
	var here: String = ARCADE_DIR
	match room:
		"arcade_ground":
			return {"size": Vector2i(28, 18), "floor": Color("9a8f7c"), "zone": "shopping_arcade",
				"doors": [["DoorFront", Rect2(12, 17, 3, 1), STREET_SCENE, "arcade_front", "Roosevelt Ave"],
						["DoorMain", Rect2(27, 8, 1, 3), STREET_SCENE, "arcade_main", "Main St"],
						["StairsUp", Rect2(2, 1, 3, 1.5), here + "arcade_second.tscn", "stairs", "Upstairs"],
						["StairsDown", Rect2(23, 1, 3, 1.5), here + "arcade_basement.tscn", "stairs", "Downstairs"],
						["DoorRear", Rect2(13, 1, 2, 0.5), here + "arcade_service.tscn", "south", "Back corridor"]],
				"spawns": [["front", Vector2(13.5, 15.8), Vector2.UP], ["main", Vector2(25.6, 9.6), Vector2.LEFT],
						["stairs_up", Vector2(3.5, 4.2), Vector2.DOWN], ["stairs_down", Vector2(24.5, 4.2), Vector2.DOWN],
						["rear", Vector2(14, 3.2), Vector2.DOWN]],
				"solid": [["stall", Rect2(5, 5, 5, 2), "shop stall"], ["stall", Rect2(5, 11, 5, 2), "shop stall"],
						["stall", Rect2(17, 5, 5, 2), "shop stall"], ["stall", Rect2(17, 11, 5, 2), "shop stall"]],
				"draw": [["stairs", Rect2(2, 1, 3, 3), "UPSTAIRS"], ["stairs", Rect2(23, 1, 3, 3), "BASEMENT"],
						["door", Rect2(13, 0.3, 2, 1), "SERVICE"], ["door", Rect2(12, 17, 3, 1), "ROOSEVELT AVE"],
						["door", Rect2(27, 8, 1, 3), "MAIN ST"]]}
		"arcade_second":
			return {"size": Vector2i(28, 18), "floor": Color("7c8a80"), "zone": "pool_hall",
				"doors": [["StairsDown", Rect2(2, 1, 3, 1.5), here + "arcade_ground.tscn", "stairs_up", "Downstairs"]],
				"spawns": [["stairs", Vector2(3.5, 4.2), Vector2.DOWN]],
				"solid": [["pool", Rect2(3, 7, 5, 3), "pool hall"], ["pool", Rect2(3, 12, 5, 3), ""],
						["pool", Rect2(9, 7, 4, 3), ""], ["partition", Rect2(15, 1, 0.5, 8), ""],
						["desk", Rect2(19, 8, 5, 1.5), "travel agency"]],
				"draw": [["stairs", Rect2(2, 1, 3, 3), "STAIRS"], ["poster", Rect2(19, 2, 2, 2), "travel"],
						["poster", Rect2(23, 2, 2, 2), ""], ["door", Rect2(9, 0.3, 2, 1), "OFFICE"], ["door", Rect2(12, 0.3, 2, 1), "OFFICE"],
						["window", Rect2(3, 16.9, 5, 1.1), "Main & Roosevelt"], ["window", Rect2(11, 16.9, 5, 1.1), ""],
						["window", Rect2(19, 16.9, 5, 1.1), "Roosevelt Ave"]],
				"look": [Vector2(5.5, 16.2), Vector2(13.5, 16.2)]}
		"arcade_basement":
			return {"size": Vector2i(28, 18), "floor": Color("8a5a4a"), "zone": "basement_restaurant",
				"doors": [["StairsUp", Rect2(23, 1, 3, 1.5), here + "arcade_ground.tscn", "stairs_down", "Upstairs"]],
				"spawns": [["stairs", Vector2(24.5, 4.2), Vector2.DOWN]],
				"solid": [["counter", Rect2(2, 3, 10, 2), "kitchen"], ["table", Rect2(4, 8, 3, 2), "restaurant"],
						["table", Rect2(10, 8, 3, 2), ""], ["table", Rect2(16, 8, 3, 2), ""],
						["table", Rect2(4, 13, 3, 2), ""], ["table", Rect2(10, 13, 3, 2), ""], ["table", Rect2(16, 13, 3, 2), ""]],
				"draw": [["stairs", Rect2(23, 1, 3, 3), "STAIRS"]]}
	return {"size": Vector2i(20, 12), "floor": Color("6c6a66"), "zone": "",
		"doors": [["DoorSouth", Rect2(9, 11, 2, 1), here + "arcade_ground.tscn", "rear", "Arcade"],
				["DoorNorth", Rect2(9, 1, 2, 0.5), STREET_SCENE, "arcade_court", "Loading court"]],
		"spawns": [["south", Vector2(10, 9.6), Vector2.UP], ["north", Vector2(10, 3.4), Vector2.DOWN]],
		"solid": [["shutter", Rect2(2, 3, 4, 2), "stock"], ["shutter", Rect2(14, 3, 4, 2), "stock"],
				["counter", Rect2(2, 8, 4, 2), ""]],
		"draw": [["door", Rect2(9, 0.3, 2, 1), "LOADING COURT"], ["door", Rect2(9, 11, 2, 1), "ARCADE"]]}


## Registers come first. Their staff lanes extend to the back wall.
func _shop_plan(id: String, spec: Dictionary) -> Dictionary:
	var fixtures: Array[Array] = []
	for row: Array in spec["fixtures"]:
		fixtures.append([row[0], Rect2(Vector2(row[1], row[2]) / TILE, Vector2(row[3], row[4]) / TILE), ""])
	var size: Array = spec.get("size", [20, 12])
	var center: float = size[0] * 0.5
	return {"size": Vector2i(size[0], size[1]), "solid": fixtures, "draw": [],
			"zone": "shopping_arcade" if spec.has("catalog") else "basement_restaurant",
			"spawns": [["entrance", Vector2(center, size[1] - 2.5), Vector2.UP]],
			"doors": [["ExitDoor", Rect2(center - 1.5, size[1] - 1, 3, 0.5), STREET_SCENE, id]]}


func _catalog(id: String, title: String, spec: Dictionary) -> Resource:
	var shop: Resource = load("res://src/items/shop_data.gd").new()
	if spec.has("catalog"):
		shop = load("res://data/shops/%s.tres" % spec["catalog"]).duplicate()
	else:
		for item: String in spec["items"]:
			shop.stock.append(load("res://data/items/%s.tres" % item))
	shop.id = StringName(id)
	shop.display_name = title
	return shop


func _build_room(room: String, spec: Dictionary = {}, title: String = "") -> bool:
	const Parts := preload("res://tools/level_parts.gd")
	var shop: bool = not spec.is_empty()
	var dest: String = (SHOP_DIR if shop else ARCADE_DIR) + room + ".tscn"
	var plan: Dictionary = _shop_plan(room, spec) if shop else _room_plan(room)
	var cells: Vector2i = plan["size"]
	var size := Vector2(cells * TILE)
	var root := Node2D.new()
	if shop:
		root.set_script(load(SHOP_DIR + "flushing_shop.gd"))
		root.set(&"music_cue", StringName(spec.get("music", "")))
		if spec.has("second"):
			var second: Dictionary = spec["second"]
			root.set(&"second_shop", _catalog(room + "_second", title + " · " + second["label"], second))
			root.set(&"second_staff", load("res://assets/sprites/flushing/%s.frames.tres" % second["look"]))
		root.set(&"shop", _catalog(room, title, spec))
		root.set(&"staff_frames", load("res://assets/sprites/flushing/%s.frames.tres" % spec["look"]))
	else:
		root.set_script(load("res://src/levels/queens/arcade_room.gd"))
		root.set(&"room_size", size)
		root.set(&"floor_color", plan["floor"])
	root.name = room.to_pascal_case()
	var features: Array[Dictionary] = []
	var rows: Array = plan["draw"] + plan["solid"]
	for entry: Array in rows:
		var rect: Rect2 = entry[1]
		features.append({"kind": entry[0], "rect": Rect2(rect.position * TILE, rect.size * TILE), "text": entry[2]})
	root.set(&"features", features)
	Parts.add_bounds(root, size)
	var walls := StaticBody2D.new()
	walls.name = "Walls"
	walls.collision_mask = 0
	Parts.own(root, root, walls)
	var solid: Array[Rect2] = [Rect2(0, 0, cells.x, 1), Rect2(0, 0, 0.5, cells.y), Rect2(cells.x - 0.5, 0, 0.5, cells.y),
			Rect2(0, cells.y - 0.5, cells.x, 0.5)]
	if shop:
		solid[0].size.y = 3
		for index: int in range(2 if spec.has("second") else 1):
			var desk: Rect2 = plan["solid"][index][1]
			solid.append(Rect2(desk.position.x, 3, desk.size.x, desk.position.y - 3))
	for entry: Array in plan["solid"]:
		solid.append(entry[1])
	for i: int in solid.size():
		var rect := Rect2(solid[i].position * TILE, solid[i].size * TILE)
		var box := RectangleShape2D.new()
		box.size = rect.size
		var shape := CollisionShape2D.new()
		shape.name = "Wall%d" % i
		shape.shape = box
		shape.position = rect.get_center()
		Parts.own(root, walls, shape)
	var world := Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	Parts.own(root, root, world)
	var first: Array = plan["spawns"][0]
	var player: Node2D = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	player.position = (first[1] as Vector2) * TILE
	Parts.own(root, world, player)
	player.unique_name_in_owner = true
	Parts.add_follower(root, world, player)
	for entry: Array in plan["spawns"]:
		Parts.add_spawn(root, world, StringName(String(entry[0])), (entry[1] as Vector2) * TILE, entry[2])
	for entry: Array in plan["doors"]:
		var rect: Rect2 = entry[1]
		Parts.add_door(root, world, entry[0], Rect2(rect.position * TILE, rect.size * TILE), entry[2], StringName(String(entry[3])))
	for at: Vector2 in plan.get("look", []):
		_anchor(Parts, root, world, "Window%d" % int(at.x), at * TILE, "Look out",
				"PLACEHOLDER: the view down to Main and Roosevelt.")
	if String(plan["zone"]) != "":
		add_zone(Parts, root, world, "Zone_" + String(plan["zone"]), StringName(String(plan["zone"])), Rect2(Vector2.ZERO, size))
	var camera: Camera2D = (load("res://src/camera/game_camera.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	Parts.own(root, root, camera)
	camera.unique_name_in_owner = true
	camera.set(&"target", player)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = maxi(int(size.x), 640)
	camera.limit_bottom = maxi(int(size.y), 360)
	var box_layer: CanvasLayer = Parts.add_dialogue_box(root, player)
	Parts.add_menus(root, player)
	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, dest)
		_steady(dest)
	root.free()
	print("%s: %s" % [room, error_string(err)])
	return err == OK


## The engine hands out random ids on every save. Name them from what they are
## instead, so building again changes nothing that didn't change.
static func _steady(path: String) -> void:
	var text: String = FileAccess.get_file_as_string(path)
	var names := RegEx.create_from_string('\\[(ext_resource|sub_resource)[^\\]]* id="([^"]+)"')
	var count: int = 0
	var renames: Array[Array] = []
	for found: RegExMatch in names.search_all(text):
		count += 1
		var kind: String = found.get_string(2).get_slice("_", 0)
		renames.append([found.get_string(2), "%s_fl%04d" % [kind, count]])
	for pair: Array in renames:
		text = text.replace('"%s"' % pair[0], '"%s"' % pair[1])
	var nodes := RegEx.create_from_string('\\[node name="([^"]+)"([^\\n]*?) unique_id=(\\d+)')
	var parent := RegEx.create_from_string('parent="([^"]*)"')
	var out: String = ""
	var from: int = 0
	for found: RegExMatch in nodes.search_all(text):
		var under: RegExMatch = parent.search(found.get_string(2))
		var key: String = (under.get_string(1) if under != null else "") + "/" + found.get_string(1)
		out += text.substr(from, found.get_start(3) - from) + str(absi(("%s:%s" % [path, key]).hash()) % 2147483647)
		from = found.get_end(3)
	out += text.substr(from)
	FileAccess.open(path, FileAccess.WRITE).store_string(out)
