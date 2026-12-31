extends SceneTree
## Writes the Malba estate's thirteen scenes (src/levels/malba/rooms/) from
## [EstatePlan].
##
##   godot --headless --path . -s res://tools/build_malba_estate.gd

const Parts := preload("res://tools/level_parts.gd")
const Plan := preload("res://src/levels/malba/estate_plan.gd")
const SCREEN := Vector2(640, 360)
## His feet are a circle of radius 10 centred 8 px above his origin: walls stand
## this far outside the floor, so the origin keeps to it.
const LEFT: float = 10.0
const RIGHT: float = 10.0
const UP: float = 18.0
const DOWN: float = 2.0
## How far past an end's spot its door begins, and its thickness.
const PAST: Dictionary = {Vector2.LEFT: 18.0, Vector2.RIGHT: 18.0, Vector2.UP: 24.0, Vector2.DOWN: 8.0}
const DEPTH: float = 14.0
const BREADTH: float = 44.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(Plan.SCENE_DIR)
	var ok: bool = true
	for entry: Dictionary in Plan.ROOMS:
		ok = _save(entry) and ok
	quit(0 if ok else 1)


## The trigger for the end at [param spot] left by walking [param way].
static func door_rect(spot: Vector2, way: Vector2) -> Rect2:
	var past: float = PAST[way]
	if way.x != 0.0:
		var x: float = spot.x + past if way.x > 0.0 else spot.x - past - DEPTH
		return Rect2(x, spot.y - BREADTH / 2.0 - 8.0, DEPTH, BREADTH)
	var y: float = spot.y + past if way.y > 0.0 else spot.y - past - DEPTH
	return Rect2(spot.x - BREADTH / 2.0, y, BREADTH, DEPTH).intersection(Rect2(Vector2.ZERO, SCREEN))


## Floor plus a short mouth into every door, grown by the size of his feet.
static func _clear(id: String) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var floors: Array = Plan.room(id)["floor"]
	var mouths: Array = floors.duplicate()
	for way: Dictionary in Plan.ways(id):
		var spot: Vector2 = way["spot"]
		var to: Vector2 = spot + (way["way"] as Vector2) * 26.0
		mouths.append(Rect2(spot, Vector2.ZERO).expand(to).grow_individual(4, 4, 4, 4))
	for rect: Rect2 in mouths:
		out.append(rect.grow_individual(LEFT, UP, RIGHT, DOWN))
	return out


## Everything on screen that isn't clear, as rectangles.
static func walls(id: String) -> Array[Rect2]:
	var clear: Array[Rect2] = _clear(id)
	var xs: Array[float] = [0.0, SCREEN.x]
	var ys: Array[float] = [0.0, SCREEN.y]
	for rect: Rect2 in clear:
		for x: float in [rect.position.x, rect.end.x]:
			if x > 0.0 and x < SCREEN.x and not xs.has(x):
				xs.append(x)
		for y: float in [rect.position.y, rect.end.y]:
			if y > 0.0 and y < SCREEN.y and not ys.has(y):
				ys.append(y)
	xs.sort()
	ys.sort()
	var out: Array[Rect2] = []
	for j: int in ys.size() - 1:
		var run := Rect2()
		for i: int in xs.size() - 1:
			var cell := Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j])
			var open: bool = clear.any(func(rect: Rect2) -> bool: return rect.has_point(cell.get_center()))
			if not open:
				run = cell if not run.has_area() else run.merge(cell)
			elif run.has_area():
				out.append(run)
				run = Rect2()
		if run.has_area():
			out.append(run)
	return out


func _save(entry: Dictionary) -> bool:
	var id: String = entry["id"]
	var root := Node2D.new()
	root.set_script(load("res://src/levels/malba/estate_room.gd"))
	root.name = id.to_pascal_case()
	root.set(&"room_id", id)
	root.set(&"music_cue", &"malba_sunday")
	var ground := Node2D.new()
	ground.name = "Ground"
	ground.z_index = -10
	Parts.own(root, root, ground)
	var backdrop := Sprite2D.new()
	backdrop.name = "Backdrop"
	backdrop.centered = false
	Parts.own(root, ground, backdrop)
	var solid := StaticBody2D.new()
	solid.name = "Walls"
	solid.collision_mask = 0
	Parts.own(root, root, solid)
	var rects: Array[Rect2] = walls(id)
	for i: int in rects.size():
		var shape := CollisionShape2D.new()
		shape.name = "Wall%d" % i
		var box := RectangleShape2D.new()
		box.size = rects[i].size
		shape.shape = box
		shape.position = rects[i].get_center()
		Parts.own(root, solid, shape)
	Parts.add_bounds(root, SCREEN)
	var world := Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	Parts.own(root, root, world)
	var ways: Array[Dictionary] = Plan.ways(id)
	var start: Vector2 = ways[0]["spot"]
	var player: Node2D = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	player.position = start
	Parts.own(root, world, player)
	player.unique_name_in_owner = true
	Parts.add_follower(root, world, player)
	for way: Dictionary in ways:
		var spot: Vector2 = way["spot"]
		var out_way: Vector2 = way["way"]
		Parts.add_spawn(root, world, StringName("from_" + String(way["to"])), spot, -out_way)
		var rect: Rect2 = door_rect(spot, out_way)
		Parts.add_door(root, world, "To_" + String(way["to"]), rect, Plan.scene(way["to"]), StringName("from_" + id))
	if id == "gate":
		# Where the drive over ends.
		Parts.add_spawn(root, world, &"car", Vector2(200, 325), Vector2.RIGHT)
	var camera: Camera2D = (load("res://src/camera/game_camera.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	Parts.own(root, root, camera)
	camera.unique_name_in_owner = true
	camera.set(&"target", player)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(SCREEN.x)
	camera.limit_bottom = int(SCREEN.y)
	Parts.add_dialogue_box(root, player)
	Parts.add_menus(root, player)
	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, Plan.scene(id))
	root.free()
	print("%s: %s, %d walls, %d ways" % [id, error_string(err), rects.size(), ways.size()])
	return err == OK
