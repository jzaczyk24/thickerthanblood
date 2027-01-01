extends "res://tools/build_whitestone.gd"
## Builds Gantry Plaza's eight screens from [GantryParkPlan] (GP01). Run after
## build_queens_streets.gd; the approach replaces the old overlook.

const PLAN: String = "res://src/levels/gantry_park/park_plan.gd"
const PARK_SCRIPT: String = "res://src/levels/gantry_park/gantry_park.gd"


func _initialize() -> void:
	var plan: GDScript = load(PLAN)
	DirAccess.make_dir_recursive_absolute(plan.get_script_constant_map()["SCENE_DIR"])
	for map: StringName in plan.get_script_constant_map()["MAPS"]:
		_screen(plan, map)
	quit(0 if _ok else 1)


func _screen(plan: GDScript, map: StringName) -> void:
	var size: Vector2 = plan.get_script_constant_map()["SIZE"]
	_root = Node2D.new()
	_root.set_script(load(PARK_SCRIPT))
	_root.name = "Gantry" + String(map).to_pascal_case()
	_root.set(&"map", map)
	_root.set(&"music_cue", &"eminent_domain")
	var view := Sprite2D.new()
	view.name = "Plate"
	view.texture = load(plan.call(&"plate_path", map, &"day"))
	view.centered = false
	view.z_index = -10
	Parts.own(_root, _root, view)
	Parts.add_bounds(_root, size)
	_world = Node2D.new()
	_world.name = "World"
	_world.y_sort_enabled = true
	Parts.own(_root, _root, _world)
	var walls: Array = plan.call(&"walls_of", map)
	for i: int in walls.size():
		Parts.add_feet(_root, _world, "Solid%d" % i, walls[i])

	var entrance := Vector2.ZERO
	var facing := Vector2.UP
	for door: Dictionary in plan.call(&"doors_of", map):
		var side: StringName = door["side"]
		var to: StringName = door["to"]
		Parts.add_door(_root, _world, "To_%s" % to, plan.call(&"door_rect", map, side),
				plan.call(&"scene_of", to), plan.call(&"spawn_id", map))
		var at: Vector2 = plan.call(&"arrive_at", map, side)
		Parts.add_spawn(_root, _world, plan.call(&"spawn_id", to), at, plan.call(&"facing_in", side))
		if side == &"bottom" or entrance == Vector2.ZERO:
			entrance = at
			facing = plan.call(&"facing_in", side)
	if map == &"approach":
		# Back to 49th Avenue.
		entrance = plan.call(&"arrive_at", map, &"bottom")
		facing = Vector2.UP
		Parts.add_door(_root, _world, "ExitDoor", plan.call(&"door_rect", map, &"bottom"),
				plan.get_script_constant_map()["STREET_SCENE"], plan.get_script_constant_map()["STREET_SPAWN"])
	Parts.add_spawn(_root, _world, &"entrance", entrance, facing)
	if map == &"arena":
		Parts.add_spawn(_root, _world, &"after_finale", plan.get_script_constant_map()["CONFRONTATION_SPOT"], Vector2.UP)

	_finish_level(Vector2i(20, 12))
	var camera: Camera2D = _root.find_children("*", "Camera2D", true, false)[0]
	camera.limit_right = int(size.x)
	camera.limit_bottom = int(size.y)
	_player.position = entrance
	_world.get_node(^"Alex").position = entrance - facing * 50.0
	_save(plan.call(&"scene_of", map))
