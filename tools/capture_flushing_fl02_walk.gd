extends SceneTree
## FL02's proofs A to E walked in one run with the player's own input, no
## teleports, for Godot's movie writer: the Q14 stop, west along Roosevelt, the
## crossing, the arcade's four counters, Main Street and back through.
##
##   godot --path . --fixed-fps 30 --write-movie out.avi -s res://tools/capture_flushing_fl02_walk.gd

const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]


func _initialize() -> void:
	_go.call_deferred()


func _player() -> Node2D:
	return current_scene.get_node(^"World/Player")


## Walks through [param points] (tiles), stopping if a door takes them elsewhere.
func _drive(points: Array[Vector2], running: bool = false) -> void:
	for point: Vector2 in points:
		var here: String = current_scene.scene_file_path
		var goal: Vector2 = point * 32.0
		var stuck: int = 0
		while current_scene != null and current_scene.scene_file_path == here \
				and _player().global_position.distance_to(goal) > 8.0 and stuck < 45:
			var before: Vector2 = _player().global_position
			var gap: Vector2 = goal - before
			for pair: Array in [[&"move_left", -gap.x], [&"move_right", gap.x], [&"move_up", -gap.y], [&"move_down", gap.y]]:
				if pair[1] > 4.0:
					Input.action_press(pair[0])
				else:
					Input.action_release(pair[0])
			if running:
				Input.action_press(&"run")
			await physics_frame
			if current_scene != null and current_scene.scene_file_path == here:
				stuck = stuck + 1 if _player().global_position.distance_to(before) < 0.5 else 0
		for action: StringName in KEYS:
			Input.action_release(action)
		if current_scene == null or current_scene.scene_file_path != here:
			for i: int in 40:
				await process_frame
			return


func _wait(seconds: float) -> void:
	for i: int in int(seconds * 30.0):
		await process_frame


func _go() -> void:
	var slices: GDScript = load("res://src/dev/dev_slices.gd")
	change_scene_to_file(String(slices.call(&"start", &"flushing")))
	await _wait(6.0)
	# West along the arrival side, then across to the shops.
	await _drive([Vector2(590, 559.8), Vector2(588, 551.5)])
	await _wait(3.0)
	await _drive([Vector2(400, 551.5), Vector2(385, 551.5)], true)
	await _drive([Vector2(378, 551.5)])
	await _wait(3.0)
	# The stairs and Main: wait at the kerb, then cross.
	await _drive([Vector2(373, 553)])
	await _wait(5.0)
	await _drive([Vector2(358, 553), Vector2(358, 551.5), Vector2(343, 551.5)])
	await _wait(3.0)
	await _drive([Vector2(343, 547)])
	# Inside: music and bags, then watches and phones.
	await _drive([Vector2(11.5, 14.0), Vector2(8.0, 14.0)])
	await _wait(3.0)
	await _drive([Vector2(11.5, 14.0), Vector2(16.0, 14.0), Vector2(20.0, 14.0)])
	await _wait(3.0)
	await _drive([Vector2(16.0, 14.0), Vector2(16.0, 8.5), Vector2(20.0, 8.5)])
	await _wait(2.0)
	await _drive([Vector2(8.0, 8.5)])
	await _wait(3.0)
	await _drive([Vector2(13.0, 9.6), Vector2(30, 9.6)])
	# Main: one screen north and south, then back through to Roosevelt.
	await _drive([Vector2(361, 473.5)])
	await _wait(4.0)
	var map := InputEventAction.new()
	map.action = &"map_open"
	map.pressed = true
	Input.parse_input_event(map)
	await _wait(3.0)
	var release := InputEventAction.new()
	release.action = &"map_open"
	Input.parse_input_event(release)
	await _wait(0.2)
	Input.parse_input_event(map.duplicate())
	await _wait(0.2)
	# The controls stay held until the button is let go.
	Input.parse_input_event(release.duplicate())
	await _wait(1.0)
	await _drive([Vector2(361, 462)])
	await _wait(2.0)
	await _drive([Vector2(361, 485)])
	await _wait(2.0)
	# Back in by the Main door.
	await _drive([Vector2(361, 473.5), Vector2(355, 473.5), Vector2(355, 470)])
	print("back inside: ", current_scene.scene_file_path)
	await _drive([Vector2(13.5, 9.6), Vector2(13.5, 20)])
	await _wait(5.0)
	print("done in ", current_scene.scene_file_path)
	quit()
