extends SceneTree
## Drives a party of four round every signalled junction of the Queens maps with
## the player's own input, on the built streets with their walkers
## (docs/traffic/QUEENS_TRAFFIC.md). Logs vehicles moving into anyone, anyone
## walking into a standing vehicle (more than 8 px in: the feet rectangle is
## wider than the body that stops at a car), queues and stalls. With "-- shots <dir>"
## it saves a frame of each junction with traffic instead.
##
##   godot --headless --path . --fixed-fps 60 -s res://tools/soak_queens_traffic.gd [-- <map>]
##   godot --path . --fixed-fps 60 --resolution 1280x720 -s res://tools/soak_queens_traffic.gd -- shots <dir> [<map> [<junction>]]

const HOODS: Array[String] = ["astoria", "jackson_heights", "jamaica", "long_island_city"]
const STREET: String = "res://src/levels/queens/streets/%s.tscn"
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]
## Round the junction, from its middle: the four corners by crosswalk and
## across the middle on both slants.
const LOOP: Array[Vector2] = [Vector2(-80, -80), Vector2(80, 80), Vector2(80, -80), Vector2(-80, -80),
		Vector2(-80, 80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80)]
const ROUNDS: int = 3

var _moved_into: int = 0
var _walked_into: int = 0
var _worst_walked: int = 0
var _walked: int = 0
var _ticks: int = 0
var _stalls: int = 0
var _at_car: int = 0
var _trapped: int = 0


func _initialize() -> void:
	_go.call_deferred()


func _state() -> Node:
	return root.get_node(^"GameState")


func _player() -> Node2D:
	return current_scene.get_node(^"World/Player")


func _traffic() -> Node:
	return current_scene.get_node(^"World/Traffic")


func _vehicles() -> Array:
	var out: Array = []
	for lane: Array in (_traffic().get(&"lanes") as Dictionary).values():
		out.append_array(lane)
	return out


func _tick() -> void:
	await physics_frame
	_ticks += 1
	var inside: bool = false
	var feet: Array = current_scene.call(&"party_feet")
	for vehicle: Node2D in _vehicles():
		var box: Rect2 = (vehicle.call(&"footprint") as Rect2).grow(-8.0)
		for i: int in feet.size():
			if box.intersects(feet[i]):
				inside = true
				if float(vehicle.get(&"speed")) > 0.0:
					_moved_into += 1
				else:
					_walked_into += 1
					_worst_walked = maxi(_worst_walked, i)
	_walked += 1 if inside else 0


func _drive(goal: Vector2) -> void:
	var stuck: int = 0
	while _player().global_position.distance_to(goal) > 8.0 and stuck < 600:
		var before: Vector2 = _player().global_position
		var gap: Vector2 = goal - before
		for pair: Array in [[&"move_left", -gap.x], [&"move_right", gap.x], [&"move_up", -gap.y], [&"move_down", gap.y]]:
			if pair[1] > 4.0:
				Input.action_press(pair[0])
			else:
				Input.action_release(pair[0])
		Input.action_press(&"run")
		await _tick()
		stuck = stuck + 1 if _player().global_position.distance_to(before) < 0.5 else 0
	for action: StringName in KEYS:
		Input.action_release(action)
	if stuck >= 600:
		_stalls += 1
		await _walk_out()


## Held up, against a car or a column: some way must still be open.
func _walk_out() -> void:
	var from: Vector2 = _player().global_position
	var beside: bool = _vehicles().any(func(v: Node2D) -> bool:
		return (v.call(&"footprint") as Rect2).grow(20.0).has_point(from + Vector2(0, -8)))
	_at_car += 1 if beside else 0
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right"]:
		Input.action_press(action)
		for i: int in 30:
			await _tick()
		Input.action_release(action)
		if _player().global_position.distance_to(from) > 24.0:
			return
	_trapped += 1


func _open(hood: String, at: Vector2) -> void:
	_state().call(&"reset")
	for id: StringName in [&"alex", &"tina", &"darius"]:
		_state().call(&"join_party", id)
		_state().get(&"travel").call(&"join", id)
	_state().call(&"set_location", STREET % hood, &"car")
	change_scene_to_file(STREET % hood)
	for i: int in 20:
		await process_frame
	# Facing up, the others stand below: off the road at a corner.
	_player().set(&"facing", Vector2.UP)
	_player().global_position = at
	for i: int in 30:
		await physics_frame


## The signalled junctions of a map's table.
func _junctions(hood: String) -> Array[Vector2]:
	var director: GDScript = load("res://src/world/traffic/traffic_director.gd")
	var probe: Node = director.new("res://data/traffic/%s.json" % hood)
	var out: Array[Vector2] = []
	for lane: Dictionary in probe.get(&"data")["lanes"]:
		for box: Dictionary in probe.call(&"boxes", lane["id"]):
			var parts: PackedStringArray = String(box["key"]).split("_")
			var at := Vector2(float(parts[0]), float(parts[1]))
			if probe.call(&"is_signalled", box["key"]) and not out.has(at):
				out.append(at)
	probe.free()
	return out


func _soak(hood: String) -> void:
	for at: Vector2 in _junctions(hood):
		await _open(hood, at + LOOP[0])
		_moved_into = 0
		_walked_into = 0
		_walked = 0
		_ticks = 0
		_stalls = 0
		_at_car = 0
		_trapped = 0
		_worst_walked = 0
		var still: Dictionary = {}
		var longest: float = 0.0
		for n: int in ROUNDS:
			for offset: Vector2 in LOOP:
				await _drive(at + offset)
				# Now and then they stop where they are, in the road or out of it.
				for i: int in 150:
					await _tick()
					for vehicle: Node2D in _vehicles():
						var id: int = vehicle.get_instance_id()
						still[id] = 0.0 if float(vehicle.get(&"speed")) > 0.0 else float(still.get(id, 0.0)) + 1.0 / 60.0
						longest = maxf(longest, still[id])
		print("RESULT %s %s party %d: %.0f s, driven_into %d, moved into %d, standing-vehicle contact ticks %d (%d frames, rearmost member %d), longest stop %.1f s, queue %d, stalls %d (%d against a car), trapped %d"
				% [hood, at, (current_scene.call(&"party_feet") as Array).size(), _ticks / 60.0, _traffic().get(&"driven_into"),
				_moved_into, _walked_into, _walked, _worst_walked, longest, _traffic().get(&"max_queue"), _stalls, _at_car, _trapped])


func _shots(out: String, only: String, first: int) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	for hood: String in HOODS:
		if only != "" and hood != only:
			continue
		var junctions: Array[Vector2] = _junctions(hood)
		for n: int in range(first, junctions.size()):
			var at: Vector2 = junctions[n]
			await _open(hood, at + Vector2(-80, 80))
			# Drawn only for the frame kept: needs --fixed-fps.
			RenderingServer.render_loop_enabled = false
			# Until a vehicle each way is near, or long enough.
			for i: int in 1800:
				await physics_frame
				var near: Dictionary = {}
				for vehicle: Node2D in _vehicles():
					if vehicle.position.distance_to(at) < 230.0:
						near[vehicle.get(&"heading")] = true
				if near.size() >= 2 or (i > 1200 and near.size() >= 1):
					break
			RenderingServer.render_loop_enabled = true
			for i: int in 5:
				await process_frame
			var path: String = "%s/%s_%d.png" % [out, hood, n]
			root.get_texture().get_image().save_png(path)
			print("shot ", path, " ", at, " vehicles ", _vehicles().size())


func _go() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	load("res://src/world/traffic/traffic_director.gd").set(&"qa_seed", 2002)
	if args.size() > 1 and args[0] == "shots":
		await _shots(args[1], args[2] if args.size() > 2 else "", int(args[3]) if args.size() > 3 else 0)
	else:
		for hood: String in HOODS:
			if args.is_empty() or args[0] == hood:
				await _soak(hood)
	quit()
