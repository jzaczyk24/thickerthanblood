extends TestCase
## Whitestone as one place (ADR 0027, playtest 02 phase 2): one street table
## behind the maps, seams, signs, bus stops and neighborhood map; every
## street walks through; every other edge is visibly closed; building art
## stands on its walls.

const TABLE: String = "res://tools/data/whitestone_streets.json"
const TILE: int = 32
const RUSSO_QUEST: StringName = &"substory_01_pinche_gato"
const FEET: float = 10.0
const BRICKS: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3)]

var hood: Neighborhood
var _old_path: String


func before_each() -> void:
	GameState.reset()
	hood = load("res://data/neighborhoods/whitestone.tres")
	_old_path = SaveGame.path
	SaveGame.path = "user://test_neighborhood.json"


func after_each() -> void:
	_let_go()
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	SaveGame.delete()
	SaveGame.path = _old_path
	MusicManager.stop(0.0)
	GameState.reset()


func _let_go() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)


func _go(map_id: String, spawn: StringName = &"") -> Level:
	return await _go_to(hood.maps[map_id]["scene"] as String, spawn)


func _go_to(path: String, spawn: StringName = &"") -> Level:
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	return await _await_scene(path)


func _await_scene(path: String) -> Level:
	for i: int in 180:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _place(level: Level, at: Vector2) -> void:
	level.player.global_position = at
	level.player.reset_physics_interpolation()
	await physics_frames(2)


func _blockout(map_id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/data/%s_blockout.json" % hood.maps[map_id]["blockout"]))


# ---- one table -------------------------------------------------------------------

func test_the_resource_matches_the_street_table() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	assert_eq(hood.maps.size(), (table["maps"] as Dictionary).size())
	for map_id: String in table["maps"]:
		var size: Array = table["maps"][map_id]["size"]
		var ground: Array = _blockout(map_id)["ground"]
		assert_eq(Vector2i((ground[0] as String).length(), ground.size()), Vector2i(int(size[0]), int(size[1])), "%s size" % map_id)
		assert_eq(hood.maps[map_id]["size"], Vector2i(int(size[0]), int(size[1])))
	var streets: Array = table["streets"]
	for i: int in streets.size():
		assert_eq(hood.streets[i]["name"], streets[i]["name"])
		assert_eq(hood.streets[i]["sign"], streets[i]["sign"])
		assert_eq((hood.streets[i]["points"] as PackedVector2Array).size(), (streets[i]["points"] as Array).size())


func test_every_street_on_the_map_is_road_you_can_walk() -> void:
	var ground: Dictionary[String, Array] = {}
	var solid: Dictionary[String, Dictionary] = {}
	for map_id: String in hood.maps:
		var data: Dictionary = _blockout(map_id)
		ground[map_id] = data["ground"]
		solid[map_id] = _solids(data)
	for street: Dictionary in hood.streets:
		var points: PackedVector2Array = street["points"]
		for i: int in points.size() - 1:
			var steps: int = ceili(points[i].distance_to(points[i + 1]))
			# A tile short of each end: the end may be the edge itself.
			for step: int in range(2, steps - 1):
				var at: Vector2 = points[i].lerp(points[i + 1], float(step) / steps)
				var found: bool = false
				for map_id: String in hood.maps:
					var cell := Vector2i((at - hood.map_origin(map_id)).floor())
					var size: Vector2i = hood.maps[map_id]["size"]
					if Rect2i(Vector2i.ZERO, size).has_point(cell):
						found = (ground[map_id][cell.y] as String)[cell.x] in "alhvzsRLBT." and not solid[map_id].has(cell)
				assert_true(found, "%s at %s is open street" % [street["name"], at])


func test_places_and_stories_stand_where_the_table_says() -> void:
	for map_id: String in hood.maps:
		var level: Node = (load(hood.maps[map_id]["scene"] as String) as PackedScene).instantiate()
		for place: Dictionary in hood.places:
			if place["map"] != map_id or place["interior"] == "":
				continue
			var door: Door = null
			for node: Node in level.find_children("*", "Area2D", true, false):
				if node is Door and (node as Door).target_level == place["interior"]:
					door = node
			assert_true(door != null, "%s has a door" % place["name"])
			if door != null:
				assert_true(door.position.distance_to(Vector2(place["cell"] as Vector2i) * TILE + Vector2(16, 16)) < 64.0, "%s at its door" % place["name"])
		for story: Dictionary in hood.stories:
			assert_true(Quests.find(story["quest"] as StringName) != null)
			for stage: int in story["stages"]:
				var spot: Dictionary = story["stages"][stage]
				if spot["map"] == map_id and spot["node"] != "":
					var who: Node2D = level.find_child(spot["node"] as String, true, false) as Node2D
					assert_true(who != null and who.position.distance_to(Vector2(spot["cell"] as Vector2i) * TILE + Vector2(16, 16)) < 96.0,
							"%s stage %d at %s" % [story["quest"], stage, spot["node"]])
		level.free()


# ---- seams -----------------------------------------------------------------------

func test_the_streets_that_meet_are_joined() -> void:
	var joins: Array[String] = []
	for seam: Dictionary in hood.seams:
		joins.append("%s>%s:%s" % [seam["map"], seam["to"], seam["street"]])
	for want: String in ["12th_west>149th:149th_st", "149th>14th_west:149th_st", "150th>12th_west:12th_rd", "150th>12th_east:12th_rd",
			"150th>14th_west:14th_ave", "150th>14th_east:14th_ave", "150th>14th_road:14th_rd", "14th_east>14th_road:150th_pl",
			"14th_east>14th_road:clintonville_st", "12th_east>clintonville:clintonville_st", "clintonville>14th_east:clintonville_st",
			"150th_north>150th:150th_st", "150th_north>12th_ave_west:12th_ave", "150th_north>12th_ave_east:12th_ave",
			"12th_ave_west>149th_north:149th_st", "149th_north>12th_west:149th_st",
			"12th_ave_east>clintonville_north:clintonville_st", "clintonville_north>12th_east:clintonville_st"]:
		assert_true(joins.has(want), want)
		var ends: PackedStringArray = want.get_slice(":", 0).split(">")
		assert_true(joins.has("%s>%s:%s" % [ends[1], ends[0], want.get_slice(":", 1)]), "%s and back" % want)
	assert_eq(joins.size(), 36)


## Every pixel of every seam puts you down on open ground, clear of the way
## back and of anything solid.
func test_every_step_of_every_seam_arrives_on_open_ground() -> void:
	for map_id: String in hood.maps:
		var level: Level = await _go(map_id)
		for seam: Dictionary in hood.seams:
			if seam["to"] != map_id:
				continue
			var from: Node = (load(hood.maps[seam["map"]]["scene"] as String) as PackedScene).instantiate()
			var way: StreetSeam = null
			for node: Node in from.find_children("*", "Area2D", true, false):
				if node is StreetSeam and (node as StreetSeam).target_level == level.scene_file_path and String(node.name).ends_with(seam["street"] as String):
					way = node
			assert_true(way != null, "%s to %s" % [seam["map"], map_id])
			var spawn: SpawnPoint = level.find_spawn(way.target_spawn)
			assert_true(spawn != null, "spawn %s in %s" % [way.target_spawn, map_id])
			var circle := CircleShape2D.new()
			circle.radius = FEET - 0.5
			var query := PhysicsShapeQueryParameters2D.new()
			query.shape = circle
			query.collision_mask = 1 | 4
			query.collide_with_areas = false
			query.exclude = [level.player.get_rid()]
			for along: int in range(ceili(way.open_range.x), floori(way.open_range.y) + 1, 6):
				var at := Vector2(spawn.position.x, along) if way.runs_east_west else Vector2(along, spawn.position.y)
				query.transform = Transform2D(0.0, at + Vector2(0, -8))
				var hits: Array[Dictionary] = level.get_world_2d().direct_space_state.intersect_shape(query, 1)
				assert_true(hits.is_empty(), "%s from %s at %s: blocked by %s" % [map_id, seam["map"], at,
						hits[0]["collider"] if not hits.is_empty() else null])
			from.free()


## Walks out of every seam, off centre and with Alex behind, and checks the
## place on the curb, the heading and Alex all carry over.
func test_every_seam_walks_through_and_keeps_your_place() -> void:
	for seam: Dictionary in hood.seams:
		var level: Level = await _go(seam["map"] as String)
		var origin: Vector2 = hood.map_origin(seam["map"] as String)
		var size: Vector2 = Vector2(hood.maps[seam["map"]]["size"] as Vector2i) * TILE
		var span: Vector2i = seam["span"]
		var edge: String = seam["edge"]
		var action: StringName = {"left": &"move_left", "right": &"move_right", "top": &"move_up", "bottom": &"move_down"}[edge]
		var heading: Vector2 = {"left": Vector2.LEFT, "right": Vector2.RIGHT, "top": Vector2.UP, "bottom": Vector2.DOWN}[edge]
		var east_west: bool = heading.x != 0.0
		# On the far lane, off centre, so a fixed spawn would show.
		var along: float = (span.y - 3 - (origin.y if east_west else origin.x)) * TILE + 11.0
		var start := Vector2(along, along)
		if east_west:
			start.x = 130.0 if edge == "left" else size.x - 130.0
		else:
			start.y = 130.0 if edge == "top" else size.y - 130.0
		await _place(level, start)
		var name_: String = "%s > %s by %s" % [seam["map"], seam["to"], seam["street"]]
		var next: String = hood.maps[seam["to"]]["scene"]
		await _hold(action, next, name_)
		var there: Level = await _await_scene(next)
		if there == null:
			return
		var at: Vector2 = there.player.global_position
		var shared: Vector2 = hood.to_shared(seam["to"] as String, at) * TILE
		var left: Vector2 = origin * TILE + start
		assert_true(absf((shared.y - left.y) if east_west else (shared.x - left.x)) < 2.0, "%s keeps the lane (%s, %s)" % [name_, left, shared])
		assert_eq(there.player.facing, heading, "%s keeps the heading" % name_)
		var alex: Node2D = there.get_node(^"World/Alex")
		assert_true(alex.global_position.distance_to(at - heading * 40.0) < 12.0, "%s: Alex is behind (%s, %s)" % [name_, alex.global_position, at])
		await physics_frames(20)
		assert_true(tree.current_scene == there, "%s: stays there" % name_)


## James, 2026-12-24: the neighborhood reaches 12th Avenue. Up 149th Street
## from 12th Road, east along 12th Avenue, down 150th Street to the old map.
func test_north_to_12th_avenue_and_back_down_150th() -> void:
	var here: Level = await _go("12th_west", &"from_150th")
	await _place(here, Vector2(18 * 32 + 16, 12 * 32))
	here = await _walk_out(Vector2.INF, &"move_up", "149th_north")
	here = await _walk_out(Vector2.INF, &"move_up", "12th_ave_west")
	await _place(here, Vector2(94 * 32, 13 * 32 + 16))
	here = await _walk_out(Vector2.INF, &"move_right", "150th_north")
	await _place(here, Vector2(27 * 32 + 16, 59 * 32))
	here = await _walk_out(Vector2.INF, &"move_down", "150th")
	assert_true(here != null)


## James's acceptance route: Mrs. Russo's block to 14th Avenue by 149th,
## back the same way, then along 14th over 150th to Clintonville.
func test_the_acceptance_route_on_foot() -> void:
	var here: Level = await _go("12th_ave_west", &"from_150th_north")
	await _place(here, Vector2(64 * 32, 13 * 32))
	here = await _walk_out(Vector2(18 * 32 + 16, 13 * 32), &"move_down", "149th_north")
	here = await _walk_out(Vector2.INF, &"move_down", "12th_west")
	here = await _walk_out(Vector2.INF, &"move_down", "149th")
	here = await _walk_out(Vector2.INF, &"move_down", "14th_west")
	assert_true(here.player.global_position.y < 100.0, "came in at the top of 14th Avenue west")
	here = await _walk_out(Vector2.INF, &"move_up", "149th")
	here = await _walk_out(Vector2.INF, &"move_up", "12th_west")
	here = await _walk_out(Vector2.INF, &"move_up", "149th_north")
	here = await _walk_out(Vector2.INF, &"move_up", "12th_ave_west")
	here = await _walk_out(Vector2.INF, &"move_down", "149th_north")
	here = await _walk_out(Vector2.INF, &"move_down", "12th_west")
	here = await _walk_out(Vector2.INF, &"move_down", "149th")
	here = await _walk_out(Vector2.INF, &"move_down", "14th_west")
	await _steer(here, Vector2(here.player.global_position.x, 15 * 32 + 16))
	here = await _walk_out(Vector2.INF, &"move_right", "150th")
	here = await _walk_out(Vector2(40 * 32, 60 * 32 + 16), &"move_right", "14th_east")
	await _steer(here, Vector2(86 * 32 + 16, 13 * 32))
	here = await _walk_out(Vector2.INF, &"move_up", "clintonville")
	assert_eq(here.neighborhood_map.current_street(), "Clintonville St")
	here = await _walk_out(Vector2.INF, &"move_up", "12th_east")


## Tile flood fill over all the maps at once: every seam, shop door and story
## spot can be reached from Freddy's on foot.
func test_everything_is_reachable_from_freddys() -> void:
	var solid: Dictionary[Vector2i, bool] = {}
	var known: Dictionary[Vector2i, bool] = {}
	for map_id: String in hood.maps:
		var origin := Vector2i(hood.map_origin(map_id))
		var data: Dictionary = _blockout(map_id)
		for cell: Vector2i in _solids(data):
			solid[origin + cell] = true
		var size: Vector2i = hood.maps[map_id]["size"]
		for y: int in size.y:
			for x: int in size.x:
				known[origin + Vector2i(x, y)] = true
	var queue: Array[Vector2i] = [Vector2i(27, 55)]
	var seen: Dictionary[Vector2i, bool] = {queue[0]: true}
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next: Vector2i = at + step
			if known.has(next) and not solid.has(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	for seam: Dictionary in hood.seams:
		var span: Vector2i = seam["span"]
		var origin := Vector2i(hood.map_origin(seam["map"] as String))
		var size: Vector2i = hood.maps[seam["map"]]["size"]
		var middle: int = (span.x + span.y) / 2
		var at: Vector2i = {"left": Vector2i(origin.x, middle), "right": Vector2i(origin.x + size.x - 1, middle),
			"top": Vector2i(middle, origin.y), "bottom": Vector2i(middle, origin.y + size.y - 1)}[seam["edge"]]
		assert_true(seen.has(at), "%s to %s" % [seam["map"], seam["to"]])
	for place: Dictionary in hood.places:
		var cell: Vector2i = Vector2i(hood.map_origin(place["map"] as String)) + (place["cell"] as Vector2i)
		assert_true([Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(step: Vector2i) -> bool: return seen.has(cell + step)),
				"%s can be reached" % place["name"])


## Where no street carries on, the edge is something you can see: a wall,
## hedge or barricade, never open lawn or road with an invisible stop.
func test_every_other_edge_is_visibly_closed() -> void:
	for map_id: String in hood.maps:
		var data: Dictionary = _blockout(map_id)
		var solid: Dictionary[Vector2i, bool] = _solids(data)
		var size: Vector2i = hood.maps[map_id]["size"]
		var origin := Vector2i(hood.map_origin(map_id))
		for y: int in size.y:
			for x: int in size.x:
				if x > 0 and x < size.x - 1 and y > 0 and y < size.y - 1:
					continue
				var open: bool = false
				for seam: Dictionary in hood.seams:
					if seam["map"] != map_id:
						continue
					var span: Vector2i = seam["span"]
					var edge: String = seam["edge"]
					var on_edge: bool = {"left": x == 0, "right": x == size.x - 1, "top": y == 0, "bottom": y == size.y - 1}[edge]
					var along: int = y + origin.y if edge in ["left", "right"] else x + origin.x
					open = open or (on_edge and along >= span.x and along <= span.y)
				assert_true(open or solid.has(Vector2i(x, y)), "%s edge cell (%d, %d)" % [map_id, x, y])
		var level: Node = (load(hood.maps[map_id]["scene"] as String) as PackedScene).instantiate()
		assert_eq(level.find_children("Barricade*", "", true, false).size(), (data["barriers"] as Array).size(), "%s barricades are drawn" % map_id)
		level.free()


func test_an_old_save_inside_a_new_wall_wakes_up_on_open_ground() -> void:
	var path: String = hood.maps["12th_west"]["scene"]
	GameState.set_location(path, &"")
	GameState.return_position = Vector2(3 * 32, 7 * 32)
	GameState.has_return_point = true
	tree.change_scene_to_file(path)
	var level: Level = await _await_scene(path)
	var walls: TileMapLayer = level.get_node(^"World/Buildings")
	assert_eq(walls.get_cell_source_id(walls.local_to_map(level.player.global_position + Vector2(0, -8))), -1)
	assert_true(level.player.global_position.distance_to(Vector2(96, 224)) < 200.0, "nearby")


# ---- signs and stops -------------------------------------------------------------

func test_corner_signs_name_the_streets_that_meet_there() -> void:
	var total: int = 0
	for map_id: String in hood.maps:
		var level: Node = (load(hood.maps[map_id]["scene"] as String) as PackedScene).instantiate()
		var lamps: Array[StreetProp] = []
		for node: Node in level.find_children("*", "Node2D", true, false):
			var prop: StreetProp = node as StreetProp
			if prop != null and prop.texture != null and prop.texture.resource_path.ends_with("lamp_150.png"):
				lamps.append(prop)
		for lamp: StreetProp in lamps:
			var signs: LampSign = lamp.get_node_or_null(^"Sign") as LampSign
			assert_true(signs != null, "%s %s has its names" % [map_id, lamp.name])
			if signs == null:
				continue
			total += 1
			var near: Array[String] = []
			for street: Dictionary in hood.streets_at(hood.to_shared(map_id, lamp.position)):
				near.append(street["sign"])
			for text: String in signs.names():
				assert_true(near.has(text), "%s %s says %s, streets there: %s" % [map_id, lamp.name, text, near])
			assert_true(signs.names().size() == 2 or near.size() == 1, "%s %s names both streets" % [map_id, lamp.name])
			if map_id not in ["150th", "150th_north"]:
				assert_true(not signs.names().has("150 ST"), "no 150 ST away from 150th")
		level.free()
	assert_true(total >= 30, "corners signed: %d" % total)


func test_bus_stops_are_poles_with_their_routes() -> void:
	var level: Level = await _go("150th")
	var stops: Array[Node] = level.find_children("BusStop*", "", true, false)
	assert_eq(stops.size(), hood.bus_stops.size())
	for i: int in stops.size():
		var stop: BusStop = stops[i] as BusStop
		assert_true(stop != null, "a pole, not a block")
		assert_eq(stop.routes, hood.bus_stops[i]["routes"])
		assert_eq((stop.get_node(^"Route") as Label).text, " ".join(hood.bus_stops[i]["routes"] as PackedStringArray))
		assert_true(stop.has_node(^"Interactable"))
	assert_eq((stops[1] as BusStop).routes, PackedStringArray(["Q14"]), "the woman's stop")


## The old placeholder stood in the middle of the one-tile sidewalk.
func test_you_can_walk_past_the_q14_stop() -> void:
	var level: Level = await _go("150th")
	await _place(level, Vector2(908, 2440))
	Input.action_press(&"move_down")
	await physics_frames(75)
	_let_go()
	assert_true(level.player.global_position.y > 2600.0, "past the pole (at %s)" % level.player.global_position)


# ---- building art ----------------------------------------------------------------

func test_every_window_sits_wholly_on_one_wall() -> void:
	var count: int = 0
	for map_id: String in hood.maps:
		var level: Node = (load(hood.maps[map_id]["scene"] as String) as PackedScene).instantiate()
		var owner_of: Dictionary[Vector2i, int] = _owners(_blockout(map_id))
		var art: Node = level.find_child("StreetArt", true, false)
		if art == null:
			art = level.find_children("Structures", "TileMapLayer", true, false)[0].get_parent()
		var walls: TileMapLayer = art.get_node(^"Structures")
		for node: Node in art.get_node(^"Facades").get_children():
			if not String(node.name).begins_with("Window"):
				continue
			count += 1
			var window: Sprite2D = node
			var rect := Rect2(window.position, window.texture.get_size())
			var first := Vector2i((rect.position / TILE).floor())
			var last := Vector2i(((rect.end - Vector2(0.01, 0.01)) / TILE).floor())
			for y: int in range(first.y, last.y + 1):
				for x: int in range(first.x, last.x + 1):
					var cell := Vector2i(x, y)
					assert_true(walls.get_cell_atlas_coords(cell) in BRICKS and owner_of.get(cell, -1) == owner_of.get(first, -2),
							"%s %s hangs off its wall at %s" % [map_id, window.name, cell])
		level.free()
	assert_true(count > 200, "%d windows checked" % count)


## Every building shows a wall below its roof on every column, and a parapet
## wherever the roof ends.
func test_every_roof_stands_on_a_wall_and_has_an_edge() -> void:
	for map_id: String in hood.maps:
		var level: Node = (load(hood.maps[map_id]["scene"] as String) as PackedScene).instantiate()
		var owner_of: Dictionary[Vector2i, int] = _owners(_blockout(map_id))
		var walls: TileMapLayer = level.find_children("Structures", "TileMapLayer", true, false)[0]
		var edges: TileMapLayer = walls.get_parent().get_node(^"RoofEdges")
		for cell: Vector2i in owner_of:
			if walls.get_cell_source_id(cell) == -1:
				continue # Freddy's, drawn by James.
			var mine: int = owner_of[cell]
			if owner_of.get(cell + Vector2i.DOWN, -1) != mine:
				assert_true(walls.get_cell_atlas_coords(cell) in BRICKS or walls.get_cell_atlas_coords(cell) == Vector2i(5, 3), "%s wall at %s" % [map_id, cell])
			if owner_of.get(cell + Vector2i.UP, -1) != mine:
				assert_true(edges.get_cell_source_id(cell) != -1, "%s roof edge at %s" % [map_id, cell])
		level.free()


# ---- the neighborhood map --------------------------------------------------------

func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _pad(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_map_button_clashes_with_nothing() -> void:
	for event: InputEvent in InputMap.action_get_events(&"map_open"):
		for action: StringName in InputMap.get_actions():
			if action != &"map_open" and not String(action).begins_with("ui_"):
				assert_true(not InputMap.action_has_event(action, event), "%s also on %s" % [event.as_text(), action])


func test_m_opens_the_map_and_escape_closes_only_the_map() -> void:
	var level: Level = await _go("150th")
	var map: NeighborhoodMap = level.neighborhood_map
	assert_true(map.tag_text().contains("M  Map"), "the button is on screen until it's used: %s" % map.tag_text())
	_key(KEY_M, true)
	await physics_frames(2)
	_key(KEY_M, false)
	assert_true(map.is_open(), "M opens it")
	var at: Vector2 = level.player.global_position
	Input.action_press(&"move_down")
	Input.action_press(&"interact")
	await physics_frames(10)
	_let_go()
	assert_eq(level.player.global_position, at, "nobody moves while it's open")
	assert_true(map.is_open(), "interact doesn't close it")
	_key(KEY_ESCAPE, true)
	await physics_frames(5)
	assert_true(not map.is_open())
	assert_true(not level.player.controls_enabled, "held until Escape is let go")
	_key(KEY_ESCAPE, false)
	await physics_frames(5)
	assert_true(level.player.controls_enabled)
	assert_true(not level.item_menu.is_open(), "Escape didn't also open the item menu")
	assert_true(not map.tag_text().contains("Map"), "the hint has done its job")


func test_pad_y_opens_and_y_or_b_closes() -> void:
	var level: Level = await _go("14th_east")
	var map: NeighborhoodMap = level.neighborhood_map
	for closer: JoyButton in [JOY_BUTTON_Y, JOY_BUTTON_B]:
		_pad(JOY_BUTTON_Y, true)
		await physics_frames(2)
		_pad(JOY_BUTTON_Y, false)
		await physics_frames(2)
		assert_true(map.is_open(), "Y opens it")
		assert_eq(map.button_name(), "Y", "shows the pad's button")
		_pad(closer, true)
		await physics_frames(2)
		_pad(closer, false)
		await physics_frames(4)
		assert_true(not map.is_open(), "%d closes it" % closer)
		assert_true(level.player.controls_enabled)


func test_map_waits_for_menus_and_talk() -> void:
	var level: Level = await _go("150th")
	level.item_menu.open()
	level.neighborhood_map.open()
	assert_true(not level.neighborhood_map.is_open(), "not over the item menu")
	level.item_menu.close()
	await physics_frames(3)
	level.dialogue_box.play(DialogueScript.parse("== start\nA: hi\n"))
	level.neighborhood_map.open()
	assert_true(not level.neighborhood_map.is_open(), "not over a conversation")


func test_map_knows_where_you_are() -> void:
	var level: Level = await _go("12th_west", &"from_150th")
	var map: NeighborhoodMap = level.neighborhood_map
	assert_vec_almost_eq(map.player_spot(), hood.map_origin("12th_west") + level.player.global_position / 32.0, 0.01)
	assert_eq(map.current_street(), "12th Rd")
	var inside: Level = await _go_to("res://src/levels/pizzeria/pizzeria.tscn", &"entrance")
	assert_vec_almost_eq(inside.neighborhood_map.player_spot(), Vector2(26.5, 55.5), 0.01)
	inside.neighborhood_map.open()
	assert_true(inside.neighborhood_map.is_open(), "opens in the shops too")
	var home: Level = await _go_to("res://src/levels/prologue/morales_house.tscn")
	assert_true(home.neighborhood_map == null, "no 2002 map in 1990")


func test_shops_show_up_once_seen() -> void:
	var level: Level = await _go("14th_west", &"from_150th")
	var deli: Dictionary = hood.place_inside("res://src/levels/whitestone/deli.tscn")
	assert_true(not level.neighborhood_map.is_found(deli), "not from the far end of the block")
	await _place(level, Vector2(40 * 32, 10 * 32 + 16))
	assert_true(level.neighborhood_map.is_found(deli), "walked past it")
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))
	GameState.reset()
	assert_true(SaveGame.restore(GameState, SaveGame.read()))
	assert_true(level.neighborhood_map.is_found(deli), "and after Continue")


func _pinche(map: NeighborhoodMap) -> Dictionary:
	for mark: Dictionary in map.story_marks():
		if mark["quest"] == RUSSO_QUEST:
			return mark
	return {}


## Mrs. Russo is marked from the start; Pippo never is before he's found.
func test_map_points_to_mrs_russo_without_giving_pippo_away() -> void:
	var level: Level = await _go("150th", &"pizzeria_front")
	var map: NeighborhoodMap = level.neighborhood_map
	var driveway: Vector2 = hood.map_origin("12th_ave_west") + Vector2(53.5, 24.5)
	var mark: Dictionary = _pinche(map)
	assert_eq(mark["kind"], "new")
	assert_eq(mark["at"], hood.map_origin("12th_ave_west") + Vector2(64.5, 9.5), "her house, north side of 12th Ave")
	assert_true(map.objectives().is_empty(), "nothing said about a cat yet")
	for stage: int in [1, 2, 3, 4, 5, 6]:
		GameState.set_flag(Quests.stage_flag(RUSSO_QUEST), stage)
		assert_true(SaveGame.write(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))
		GameState.reset()
		assert_true(SaveGame.restore(GameState, SaveGame.read()))
		mark = _pinche(map)
		assert_eq(map.objectives(), PackedStringArray([Quests.objective(RUSSO_QUEST)]), "stage %d objective after Continue" % stage)
		match stage:
			1, 4:
				assert_true(mark.is_empty(), "stage %d: nobody has said where" % stage)
			2:
				assert_true(mark["area"] > 10.0, "somewhere down 12th Ave, not the driveway")
			3, 5:
				assert_vec_almost_eq(mark["at"], driveway, 0.1)
			6:
				assert_eq(mark["at"], hood.map_origin("12th_ave_west") + Vector2(64.5, 9.5))
	GameState.set_flag(Quests.done_flag(RUSSO_QUEST))
	assert_true(_pinche(map).is_empty() and map.objectives().is_empty(), "done")


func test_no_placeholder_text_on_the_map() -> void:
	var level: Level = await _go("14th_east")
	for quest: String in ["lawn_chair_summit", "communion_money", "barbers_story"]:
		GameState.set_flag(Quests.stage_flag(StringName(quest)), 1)
	for line: String in level.neighborhood_map.objectives():
		assert_true(not line.contains("PLACEHOLDER"), line)
	for place: Dictionary in hood.places:
		assert_true(not String(place["name"]).contains("PLACEHOLDER"))


# ---- helpers ---------------------------------------------------------------------

func _solids(data: Dictionary) -> Dictionary[Vector2i, bool]:
	var out: Dictionary[Vector2i, bool] = {}
	for entry: Array in data["solids"]:
		out[Vector2i(int(entry[0]), int(entry[1]))] = true
	return out


func _owners(data: Dictionary) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}
	for entry: Array in data["solids"]:
		if int(entry[4]) >= 0:
			out[Vector2i(int(entry[0]), int(entry[1]))] = int(entry[4])
	return out


func _hold(action: StringName, next: String, what: String, max_frames: int = 1600) -> void:
	Input.action_press(action)
	for i: int in max_frames:
		await tree.physics_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == next:
			break
	Input.action_release(action)
	var stuck: Level = tree.current_scene as Level
	assert_true(stuck != null and stuck.scene_file_path == next, "%s: walked through (at %s)" % [what,
			stuck.player.global_position if stuck != null else Vector2.INF])


## Walks straight at [param to] with the real controls, both axes at once
## until one is done.
func _steer(level: Level, to: Vector2, max_frames: int = 1600) -> void:
	for i: int in max_frames:
		var gap: Vector2 = to - level.player.global_position
		if gap.abs().x < 3.0 and gap.abs().y < 3.0:
			break
		_let_go()
		if absf(gap.x) >= 3.0:
			Input.action_press(&"move_right" if gap.x > 0.0 else &"move_left")
		if absf(gap.y) >= 3.0:
			Input.action_press(&"move_down" if gap.y > 0.0 else &"move_up")
		await tree.physics_frame
	_let_go()
	assert_true(level.player.global_position.distance_to(to) < 6.0, "walked to %s (at %s)" % [to, level.player.global_position])


## Steers to [param via] (unless it's INF), then holds [param action] until
## the walk reaches [param next].
func _walk_out(via: Vector2, action: StringName, next: String) -> Level:
	var level: Level = tree.current_scene as Level
	if via != Vector2.INF:
		await _steer(level, via)
	var scene: String = hood.maps[next]["scene"]
	await _hold(action, scene, "to " + next)
	return await _await_scene(scene)


## The map screen's ground is drawn from the LDtk project
## (tools/ldtk/map_image.py): it must cover the same tiles as the table.
func test_the_map_ground_picture_covers_the_neighborhood_and_its_streets() -> void:
	var picture := load(NeighborhoodMapPage.GROUND_IMAGE % hood.id) as Texture2D
	assert_true(picture != null, "no ground picture")
	var bounds: Rect2 = hood.bounds()
	var scale: float = picture.get_width() / bounds.size.x
	assert_eq(picture.get_height(), roundi(bounds.size.y * scale))
	var image: Image = picture.get_image()
	for street: Dictionary in hood.streets:
		var points: PackedVector2Array = street["points"]
		var at: Vector2 = (points[0].lerp(points[1], 0.5) - bounds.position) * scale
		assert_true(image.get_pixelv(Vector2i(at)).a > 0.9, "%s is off the picture" % street["name"])
