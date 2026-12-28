class_name WorldValidator
extends RefCounted
## Development checks that a neighborhood holds together, for any
## [Neighborhood] table, not just Whitestone's (ADR 0031): every exit leads to
## a spawn that exists, nobody arrives inside an exit or a wall, every exit,
## person and prompt can be walked to, side-story spots point at real nodes,
## and every named arrival point works.
##
## Scenes are loaded and measured with the player's own collision circle, so
## what passes here can be walked in the game. Returns problems as readable
## lines; an empty list means the neighborhood is sound. Run it with
## [code]tools/validate_world.gd[/code]; the test suite runs it too.

const STEP: float = 8.0
## A map of more tiles than this is walked on a grid twice as coarse.
const BIG_MAP_TILES: int = 8000
const HUGE_MAP_TILES: int = 200000
## The player's feet circle (player.tscn), a touch small because
## move_and_slide lets it brush what it slides along.
const FEET_RADIUS: float = 9.5
const FEET_OFFSET := Vector2(0.0, -8.0)
## Walls, props and people (the player's collision mask).
const SOLID_MASK: int = 0b101
## How far in front of the feet the facing probe reaches.
const REACH: float = 28.0

var tree: SceneTree
var problems := PackedStringArray()
## The walking grid, in pixels. The neighborhoods outside Whitestone are far
## bigger and their ways are all wide, so they are walked on a coarser one.
var step: float = STEP

## scene path -> {spawn ids}, filled as scenes are read.
var _spawns: Dictionary[String, PackedStringArray] = {}
## scene path -> the street seams that lead into it: {spawn, open, east_west}.
var _seams_in: Dictionary[String, Array] = {}


func _init(for_tree: SceneTree) -> void:
	tree = for_tree


func validate(hood: Neighborhood) -> PackedStringArray:
	problems = PackedStringArray()
	var coarse: bool = hood.maps.values().any(func(map: Dictionary) -> bool:
		return (map["size"] as Vector2i).x * (map["size"] as Vector2i).y > BIG_MAP_TILES)
	step = STEP * 2.0 if coarse else STEP
	# Flushing is several hundred tiles each way: walk it a tile at a time.
	if hood.maps.values().any(func(map: Dictionary) -> bool:
			return (map["size"] as Vector2i).x * (map["size"] as Vector2i).y > HUGE_MAP_TILES):
		step = 32.0
	_check_table(hood)
	var scenes := PackedStringArray()
	for map_id: String in hood.maps:
		scenes.append(hood.maps[map_id]["scene"])
	for place: Dictionary in hood.places:
		if place["interior"] != "":
			scenes.append(place["interior"])
	for path: String in hood.interiors:
		scenes.append(path)
	_collect_seams(scenes)
	for path: String in scenes:
		await check_scene(path, hood)
	return problems


func _report(path: String, text: String) -> void:
	problems.append("%s: %s" % [path.get_file().get_basename(), text])


func _check_table(hood: Neighborhood) -> void:
	var seen: Dictionary[String, bool] = {}
	for place: Dictionary in hood.places:
		if seen.has(place["id"]):
			_report(String(hood.id), "place id %s is used twice" % place["id"])
		seen[place["id"]] = true
		if not hood.maps.has(place["map"]):
			_report(String(hood.id), "place %s is on an unknown map %s" % [place["id"], place["map"]])
	for stop: Dictionary in hood.bus_stops:
		if not hood.maps.has(stop["map"]):
			_report(String(hood.id), "bus stop %s is on an unknown map" % stop["name"])
	for story: Dictionary in hood.stories:
		for stage: int in story["stages"]:
			if not hood.maps.has(story["stages"][stage]["map"]):
				_report(String(hood.id), "%s stage %d is on an unknown map" % [story["quest"], stage])
	var names: Dictionary[String, bool] = {}
	for street: Dictionary in hood.streets:
		if names.has(street["name"]):
			_report(String(hood.id), "street name %s is used twice" % street["name"])
		names[street["name"]] = true
	for map_id: String in hood.maps:
		if not ResourceLoader.exists(hood.maps[map_id]["scene"]):
			_report(String(hood.id), "map %s has no scene" % map_id)
	for arrival: Dictionary in hood.arrivals:
		var scene: String = hood.maps.get(arrival["map"], {}).get("scene", "")
		if scene == "" or not spawns_of(scene).has(String(arrival["spawn"])):
			_report(String(hood.id), "arrival %s points at a spawn that isn't there" % arrival["id"])
	for seam: Dictionary in hood.seams:
		var mirrored: bool = hood.seams.any(func(other: Dictionary) -> bool:
			return other["map"] == seam["to"] and other["to"] == seam["map"] and other["street"] == seam["street"])
		if not mirrored:
			_report(String(hood.id), "seam %s -> %s (%s) has no way back" % [seam["map"], seam["to"], seam["street"]])


## Where each [StreetSeam] puts the player on the other side: its spawn,
## slid along the curb within the seam's open range.
func _collect_seams(scenes: PackedStringArray) -> void:
	_seams_in = {}
	for path: String in scenes:
		if not ResourceLoader.exists(path):
			continue
		var root: Node = (load(path) as PackedScene).instantiate()
		for node: Node in _all(root):
			var seam: StreetSeam = node as StreetSeam
			if seam != null:
				if not _seams_in.has(seam.target_level):
					_seams_in[seam.target_level] = []
				_seams_in[seam.target_level].append({"spawn": seam.target_spawn,
						"open": seam.open_range, "east_west": seam.runs_east_west})
		root.free()


## The spawn ids a scene declares, without adding it to the tree.
func spawns_of(path: String) -> PackedStringArray:
	if not _spawns.has(path):
		var ids := PackedStringArray()
		if ResourceLoader.exists(path):
			var root: Node = (load(path) as PackedScene).instantiate()
			for node: Node in _all(root):
				if node is SpawnPoint:
					ids.append(String((node as SpawnPoint).id))
			root.free()
		_spawns[path] = ids
	return _spawns[path]


## Loads one level and walks it. [param hood] is only used for its story spots.
func check_scene(path: String, hood: Neighborhood = null) -> void:
	if not ResourceLoader.exists(path):
		_report(path, "scene does not exist")
		return
	var level: Node = (load(path) as PackedScene).instantiate()
	tree.root.add_child(level)
	for i: int in 3:
		await tree.physics_frame
	var space: PhysicsDirectSpaceState2D = (level as Node2D).get_world_2d().direct_space_state
	var doors: Array[Door] = []
	var spawns: Array[SpawnPoint] = []
	var talkers: Array[Interactable] = []
	for node: Node in _all(level):
		if node is Door:
			doors.append(node)
		elif node is SpawnPoint:
			spawns.append(node)
		elif node is Interactable:
			# Hidden ones too: a later story stage will show them.
			talkers.append(node)
		if node is Npc:
			var sprite: Node2D = node.get_node(^"%Sprite") as Node2D
			if not is_equal_approx(sprite.global_scale.x, MapScale.CHARACTER):
				_report(path, "%s is drawn at %.2fx, not the characters' %.2fx"
						% [node.name, sprite.global_scale.x, MapScale.CHARACTER])
	if spawns.is_empty():
		_report(path, "has no spawn point")
	var seen_ids: Dictionary[StringName, bool] = {}
	for spawn: SpawnPoint in spawns:
		if seen_ids.has(spawn.id):
			_report(path, "spawn id %s is used twice" % spawn.id)
		seen_ids[spawn.id] = true
		if not _open_at(space, spawn.global_position + FEET_OFFSET):
			_report(path, "spawn %s is inside something solid" % spawn.id)
		for door: Door in doors:
			if _touches(door, spawn.global_position + FEET_OFFSET, FEET_RADIUS + 1.0):
				_report(path, "spawn %s is inside exit %s, a transition loop" % [spawn.id, door.name])
	for seam: Dictionary in _seams_in.get(path, []):
		for spawn: SpawnPoint in spawns:
			if spawn.id != seam["spawn"]:
				continue
			for along: float in [seam["open"].x, seam["open"].y]:
				var at: Vector2 = spawn.global_position
				if seam["east_west"]:
					at.y = along
				else:
					at.x = along
				if not _open_at(space, at + FEET_OFFSET):
					_report(path, "walking in at %s can land inside something solid" % spawn.id)
				for door: Door in doors:
					if _touches(door, at + FEET_OFFSET, FEET_RADIUS):
						_report(path, "walking in at %s can land inside exit %s" % [spawn.id, door.name])
	for door: Door in doors:
		if not ResourceLoader.exists(door.target_level):
			_report(path, "exit %s leads to a missing scene" % door.name)
		elif not spawns_of(door.target_level).has(String(door.target_spawn)):
			_report(path, "exit %s wants spawn %s, which %s doesn't have"
					% [door.name, door.target_spawn, door.target_level.get_file()])
	# Walk from each spawn; all of them should be in one connected area.
	var reached: Dictionary[Vector2i, bool] = {}
	for spawn: SpawnPoint in spawns:
		var start: Vector2i = _cell(spawn.global_position + FEET_OFFSET)
		if reached.is_empty():
			reached = _flood(space, start)
		elif not reached.has(start):
			_report(path, "spawn %s is cut off from spawn %s" % [spawn.id, spawns[0].id])
	if not reached.is_empty():
		for door: Door in doors:
			# A grid point can stop up to a step short of a wall the player
			# slides right up to, so allow that much.
			if not reached.keys().any(func(c: Vector2i) -> bool: return _touches(door, Vector2(c) * step, FEET_RADIUS + step)):
				_report(path, "exit %s can't be walked to" % door.name)
		for talker: Interactable in talkers:
			if not _near(reached, talker, REACH):
				_report(path, "%s/%s at %s can't be walked up to" % [talker.get_parent().name, talker.name, talker.global_position])
		if hood != null:
			_check_stories(path, hood, level, reached)
	level.free()
	await tree.process_frame


func _check_stories(path: String, hood: Neighborhood, level: Node, reached: Dictionary[Vector2i, bool]) -> void:
	var map_id: String = hood.map_id_of(path)
	for story: Dictionary in hood.stories:
		for stage: int in story["stages"]:
			var spot: Dictionary = story["stages"][stage]
			if spot["map"] != map_id:
				continue
			var at: Vector2 = (Vector2(spot["cell"] as Vector2i) + Vector2(0.5, 0.5)) * Neighborhood.TILE
			var wanted: String = spot.get("node", "")
			if wanted != "":
				var found: Node = level.find_child(wanted, true, false)
				if found == null:
					_report(path, "%s stage %d points at %s, which isn't there" % [story["quest"], stage, wanted])
					continue
				at = (found as Node2D).global_position
			var within: float = maxf(float(spot.get("area", 0.0)) * Neighborhood.TILE, REACH * 2.0)
			if not reached.keys().any(func(c: Vector2i) -> bool: return (Vector2(c) * step).distance_to(at) <= within):
				_report(path, "%s stage %d can't be walked to" % [story["quest"], stage])


func _flood(space: PhysicsDirectSpaceState2D, start: Vector2i) -> Dictionary[Vector2i, bool]:
	var reached: Dictionary[Vector2i, bool] = {start: true}
	var queue: Array[Vector2i] = [start]
	var probe := _probe()
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + way
			if reached.has(next) or absi(next.x) > 2000 or absi(next.y) > 2000:
				continue
			probe.transform = Transform2D(0.0, Vector2(next) * step)
			if space.intersect_shape(probe, 1).is_empty():
				reached[next] = true
				queue.append(next)
		if reached.size() > 400000:
			problems.append("walkable area is unbounded from %s" % str(Vector2(start) * step))
			break
	return reached


func _probe() -> PhysicsShapeQueryParameters2D:
	var circle := CircleShape2D.new()
	circle.radius = FEET_RADIUS
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.collision_mask = SOLID_MASK
	return query


func _open_at(space: PhysicsDirectSpaceState2D, at: Vector2) -> bool:
	var query := _probe()
	query.transform = Transform2D(0.0, at)
	return space.intersect_shape(query, 1).is_empty()


func _cell(at: Vector2) -> Vector2i:
	return Vector2i((at / step).round())


## True if a circle at [param at] overlaps any of [param area]'s shapes.
static func _touches(area: Area2D, at: Vector2, radius: float) -> bool:
	for child: Node in area.get_children():
		var shape_node: CollisionShape2D = child as CollisionShape2D
		if shape_node != null and shape_node.shape != null:
			var rect: Rect2 = shape_node.global_transform * shape_node.shape.get_rect()
			if at.distance_to(at.clamp(rect.position, rect.end)) < radius:
				return true
	return false


func _near(reached: Dictionary[Vector2i, bool], area: Area2D, within: float) -> bool:
	for child: Node in area.get_children():
		var shape_node: CollisionShape2D = child as CollisionShape2D
		if shape_node == null or shape_node.shape == null:
			continue
		var rect: Rect2 = (shape_node.global_transform * shape_node.shape.get_rect()).grow(within)
		var from: Vector2i = _cell(rect.position)
		var to: Vector2i = _cell(rect.end)
		for y: int in range(from.y, to.y + 1):
			for x: int in range(from.x, to.x + 1):
				if reached.has(Vector2i(x, y)):
					return true
	return false


static func _all(node: Node) -> Array[Node]:
	var out: Array[Node] = [node]
	for child: Node in node.get_children():
		out.append_array(_all(child))
	return out
