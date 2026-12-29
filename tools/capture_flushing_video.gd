extends SceneTree
## Plays a short traversal through Flushing with the player's own input, for
## Godot's movie writer: up Roosevelt, into the arcade, out onto Main Street.
##
##   godot --path . --fixed-fps 30 --write-movie out.avi -s res://tools/capture_flushing_video.gd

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
				and _player().global_position.distance_to(goal) > 8.0 and stuck < 60:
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


func _go() -> void:
	var slices: GDScript = load("res://src/dev/dev_slices.gd")
	change_scene_to_file(String(slices.call(&"start", &"flushing")))
	for i: int in 30:
		await process_frame
	_player().global_position = Vector2(385, 551) * 32.0
	current_scene.get_node(^"World/Alex").set(&"global_position", _player().global_position + Vector2(40, 0))
	for i: int in 90:
		await process_frame
	await _drive([Vector2(343, 551), Vector2(343, 548)], true)
	await _drive([Vector2(13.8, 9.6), Vector2(30, 9.6)])
	print("now in ", current_scene.scene_file_path)
	await _drive([Vector2(366, 473), Vector2(366, 551), Vector2(372, 553)], true)
	for i: int in 90:
		await process_frame
	quit()
