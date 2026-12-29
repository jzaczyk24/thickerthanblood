extends SceneTree
## The Party 01 pass as one continuous run, driven by simulated controller
## events through the real input map: all four from 150th and 12th Road to
## Jimmy's with Tina in front, the Formation menu, a tight corner, the Q14,
## Overtime Sports, save and reload, then Darius alone. Walks a path found on
## the level's own collision; nothing is teleported.
##
##   godot --path . --write-movie out.avi --fixed-fps 30 --resolution 1280x720 \
##       -s res://tools/capture_party01.gd -- <stills_dir>

const CELL: float = 16.0
const WHITESTONE: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"

var _out: String = "user://party01"
var _state: Node
var _slices: GDScript


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	seed(2002)
	_state = root.get_node(^"GameState")
	_slices = load("res://src/dev/dev_slices.gd")
	change_scene_to_file("res://src/dev/dev_select.tscn")
	await _wait(10)
	current_scene.call(&"_show_custom", &"whitestone", 0)
	current_scene.call(&"_preset", [&"player", &"alex", &"tina", &"darius"])
	await _wait(20)
	current_scene.call(&"_next_leader")
	current_scene.call(&"_next_leader")
	await _wait(40)
	await _shot("01_custom_start")
	current_scene.call(&"_start_custom")
	await _wait(60)
	(load("res://src/core/dev_build.gd") as GDScript).set(&"encounters_off", true)
	await _shot("02_arrival_tina_leads")

	await _walk_to(Vector2(880, 1816))
	await _wait(60)
	await _shot("03_outside_jimmys")
	await _walk_to(Vector2(866, 1776))
	await _wait(90)
	await _shot("04_inside_jimmys")
	# To the counter, talk, leave.
	await _walk_to(_node(^"World").get_node(^"CounterGuy").get("position") + Vector2(0, 56) if _node(^"World").has_node(^"CounterGuy") else _player().global_position)
	await _face(Vector2.UP)
	await _tap(JOY_BUTTON_A)
	await _wait(45)
	await _shot("05_jimmys_counter")
	await _close_talk()
	await _leave_room()
	await _wait(60)

	# A tight corner: round the pole and back.
	for leg: Vector2 in [Vector2(880, 1900), Vector2(960, 1900), Vector2(960, 1960), Vector2(880, 1960)]:
		await _walk_to(leg)
	await _shot("06_tight_corner")
	# Change leader twice without stopping.
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await _wait(20)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _wait(12)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _shot("06a_swap_mid_stride")
	await _wait(12)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _wait(12)
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await _wait(10)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	await _wait(60)

	# Formation menu.
	await _tap(JOY_BUTTON_START)
	await _wait(15)
	await _pick("formation")
	await _wait(20)
	await _shot("07_formation")
	await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)
	await _tap(JOY_BUTTON_DPAD_UP)
	await _wait(30)
	await _shot("08_formation_preview")
	for i: int in 3:
		await _tap(JOY_BUTTON_B)
	await _wait(15)
	await _trigger(JOY_AXIS_TRIGGER_RIGHT)
	await _wait(30)
	await _trigger(JOY_AXIS_TRIGGER_LEFT)
	await _wait(30)

	await _walk_to(Vector2(912, 2480), true)
	await _face(Vector2.DOWN)
	await _wait(20)
	await _tap(JOY_BUTTON_A)
	await _wait(40)
	await _tap(JOY_BUTTON_A)
	await _wait(20)
	await _tap(JOY_BUTTON_A)
	await _wait(150)
	await _shot("09_flushing_stop")
	await _walk_to(Vector2(12096, 17648), true)
	await _wait(45)
	await _shot("10_outside_overtime")
	await _push_through(Vector2.UP)
	await _wait(60)
	await _shot("11_inside_overtime")
	for leg: Vector2 in [Vector2(208, 336), Vector2(208, 64), Vector2(368, 64), Vector2(368, 368), Vector2(608, 368)]:
		await _walk_to(leg)
	await _wait(30)
	await _shot("12a_overtime_aisles")
	await _face(Vector2.UP)
	await _tap(JOY_BUTTON_A)
	await _wait(60)
	await _shot("12_overtime_clerk")
	await _close_talk()
	await _leave_room()
	await _wait(60)
	await _shot("13_back_outside")

	var order: Array = _state.get(&"travel").call(&"present")
	await _tap(JOY_BUTTON_START)
	await _wait(10)
	await _pick("save")
	await _wait(60)
	await _shot("14_saved")
	await _tap(JOY_BUTTON_B)
	await _wait(10)
	change_scene_to_file(String(_slices.call(&"resume_custom", &"whitestone")))
	await _wait(90)
	await _shot("15_reloaded")
	print("order before save ", order, " after reload ", _state.get(&"travel").call(&"present"))

	change_scene_to_file(String(_slices.call(&"start_custom", &"flushing", [&"darius"], &"darius")))
	await _wait(60)
	await _walk_to(Vector2(18700, 17904), true)
	await _wait(30)
	await _shot("16_darius_alone")
	await _tap(JOY_BUTTON_START)
	await _wait(10)
	await _pick("formation")
	await _wait(30)
	await _shot("17_formation_solo")
	quit()


func _node(path: NodePath) -> Node:
	return current_scene.get_node(path)


func _player() -> CharacterBody2D:
	return current_scene.get_node(^"%Player") as CharacterBody2D


func _wait(frames: int) -> void:
	for i: int in frames:
		await physics_frame


func _button(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)


func _axis(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)


func _tap(button: JoyButton) -> void:
	_button(button, true)
	await _wait(4)
	_button(button, false)
	await _wait(8)


func _trigger(axis: JoyAxis) -> void:
	_axis(axis, 1.0)
	await _wait(4)
	_axis(axis, 0.0)
	await _wait(8)


func _face(way: Vector2) -> void:
	_player().set(&"facing", way)
	await _wait(2)


func _close_talk() -> void:
	for i: int in 12:
		var box: Node = current_scene.get_node_or_null(^"%DialogueBox")
		var shop: Node = current_scene.get_node_or_null(^"%ShopMenu")
		if shop != null and bool(shop.call(&"is_open")):
			await _tap(JOY_BUTTON_B)
		elif box != null and bool(box.call(&"is_open")):
			if bool(box.call(&"is_choosing")):
				await _tap(JOY_BUTTON_DPAD_DOWN)
			await _tap(JOY_BUTTON_A)
			await _wait(12)
		else:
			return


## Holds the stick one way until a door takes them.
func _push_through(way: Vector2) -> void:
	var scene: Node = current_scene
	_axis(JOY_AXIS_LEFT_X, way.x)
	_axis(JOY_AXIS_LEFT_Y, way.y)
	for i: int in 90:
		if current_scene != scene:
			break
		await _wait(1)
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	if current_scene == scene:
		print("NO DOOR going ", way, " at ", _player().global_position)
	await _wait(20)


## Walks out of a room through its first exit.
func _leave_room() -> void:
	var scene: Node = current_scene
	var rects: Array = _player().call(&"exit_rects")
	var door: Rect2 = rects[0]
	for rect: Rect2 in rects:
		if rect.get_center().y > door.get_center().y:
			door = rect
	await _walk_to(Vector2(door.get_center().x, door.position.y - 40.0))
	if current_scene == scene:
		await _push_through(Vector2.DOWN)
	await _wait(20)


## Chooses a row of the open field menu with the d-pad.
func _pick(id: String) -> void:
	var menu: Node = current_scene.get(&"item_menu")
	var target: int = (menu.get(&"_rows") as Array).find(id)
	while int(menu.call(&"get_selected")) != target:
		await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_A)


func _walk_to(goal: Vector2, run: bool = false) -> void:
	var scene: Node = current_scene
	var path: Array[Vector2] = _path(_player().global_position, goal)
	if path.is_empty():
		print("NO PATH to ", goal, " from ", _player().global_position, " in ", scene.scene_file_path)
		return
	if run:
		_button(JOY_BUTTON_B, true)
	var stuck: int = 0
	for point: Vector2 in path:
		while current_scene == scene and _player().global_position.distance_to(point) > 7.0 and stuck < 45:
			var before: Vector2 = _player().global_position
			var step: Vector2 = point - before
			_axis(JOY_AXIS_LEFT_X, signf(step.x) if absf(step.x) > 4.0 else 0.0)
			_axis(JOY_AXIS_LEFT_Y, signf(step.y) if absf(step.y) > 4.0 else 0.0)
			await physics_frame
			if current_scene != scene:
				break
			stuck = stuck + 1 if _player().global_position.distance_to(before) < 0.5 else 0
		if current_scene != scene or stuck >= 45:
			break
	if stuck >= 45:
		print("STUCK at ", _player().global_position, " going to ", goal)
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	_button(JOY_BUTTON_B, false)
	await _wait(2)


## Breadth-first over a grid of the level's collision. Exits are avoided
## unless the goal is inside one. Returns corner points only.
func _path(from: Vector2, goal: Vector2) -> Array[Vector2]:
	var player: CharacterBody2D = _player()
	var circle := CircleShape2D.new()
	circle.radius = 11.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	var exits: Array = player.call(&"exit_rects")
	var box := Rect2(from, Vector2.ZERO).expand(goal).grow(640.0)
	var start := Vector2i((from / CELL).round())
	var end := Vector2i((goal / CELL).round())
	var came: Dictionary = {start: start}
	var queue: Array[Vector2i] = [start]
	var head: int = 0
	var found: Vector2i = start
	while head < queue.size():
		var at: Vector2i = queue[head]
		head += 1
		if at.distance_to(end) <= 1.5:
			found = at
			break
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var next: Vector2i = at + step
			var point: Vector2 = Vector2(next) * CELL
			if came.has(next) or not box.has_point(point):
				continue
			query.transform = Transform2D(0.0, point + Vector2(0, -8))
			if not space.intersect_shape(query, 1).is_empty():
				continue
			if exits.any(func(r: Rect2) -> bool: return r.grow(14.0).has_point(point) and not r.grow(24.0).has_point(goal)):
				continue
			came[next] = at
			queue.append(next)
	if found == start and start.distance_to(end) > 1.5:
		return []
	var cells: Array[Vector2i] = [found]
	while cells[-1] != start:
		cells.append(came[cells[-1]])
	cells.reverse()
	var out: Array[Vector2] = []
	for i: int in range(1, cells.size() - 1):
		if cells[i] - cells[i - 1] != cells[i + 1] - cells[i]:
			out.append(Vector2(cells[i]) * CELL)
	out.append(goal)
	return out


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot_name])
	var travel: Object = _state.get(&"travel")
	print("shot ", shot_name, " at ", current_scene.get_node_or_null(^"%Player").get("global_position") if current_scene.get_node_or_null(^"%Player") != null else "-", " ", travel.call(&"present"))
