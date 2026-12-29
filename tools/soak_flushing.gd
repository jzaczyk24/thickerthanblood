extends SceneTree
## Drives the brothers through Flushing's traffic with the player's own input
## (FL02): diagonal runs, doubling back, a minute standing in the road, pause,
## scene changes and repeated crossings. Logs contact, queues and recovery.
## Nothing is despawned to make a number look better.
##
##   godot --headless --path . --fixed-fps 60 -s res://tools/soak_flushing.gd

const TILE: float = 32.0
const KEYS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"run"]
const STREET: String = "res://src/levels/queens/streets/flushing.tscn"
const ARCADE: String = "res://src/levels/queens/arcade/arcade_ground.tscn"

var _clips: int = 0
var _driven: int = 0
var _queue: int = 0
var _most: int = 0
var _overlaps: int = 0
var _stalled: Array[String] = []


func _initialize() -> void:
	_go.call_deferred()


func _player() -> Node2D:
	return current_scene.get_node(^"World/Player")


func _traffic() -> Node:
	return current_scene.get_node(^"World/Traffic")


func _tick() -> void:
	await physics_frame
	if current_scene == null or current_scene.scene_file_path != STREET:
		return
	_most = maxi(_most, int(_traffic().call(&"vehicle_count")))
	_queue = maxi(_queue, int(_traffic().get(&"max_queue")))


## Holds the input towards [param tile] until there or stuck.
func _drive(tile: Vector2, running: bool = true) -> void:
	var goal: Vector2 = tile * TILE
	var stuck: int = 0
	while _player().global_position.distance_to(goal) > 8.0 and stuck < 45:
		var before: Vector2 = _player().global_position
		var gap: Vector2 = goal - before
		for pair: Array in [[&"move_left", -gap.x], [&"move_right", gap.x], [&"move_up", -gap.y], [&"move_down", gap.y]]:
			if pair[1] > 4.0:
				Input.action_press(pair[0])
			else:
				Input.action_release(pair[0])
		if running:
			Input.action_press(&"run")
		await _tick()
		stuck = stuck + 1 if _player().global_position.distance_to(before) < 0.5 else 0
	if stuck >= 45:
		_stalled.append("on the way to %s at %s" % [tile, _player().global_position / TILE])
	_release()


func _release() -> void:
	for action: StringName in KEYS:
		Input.action_release(action)


func _stand(seconds: float) -> void:
	for i: int in int(seconds * 60.0):
		await _tick()


## Counts what the level counted before it is left.
func _bank() -> void:
	_clips += int(_traffic().get(&"clip_ticks"))
	_driven += int(_traffic().get(&"driven_into"))
	_overlaps += int(current_scene.get_node(^"World/Pedestrians").get(&"overlaps"))


func _moving() -> int:
	var count: int = 0
	for lane: Array in (_traffic().get(&"lanes") as Dictionary).values():
		for vehicle: Node2D in lane:
			count += 1 if float(vehicle.get(&"speed")) > 1.0 else 0
	return count


func _open(start: Vector2) -> void:
	change_scene_to_file(STREET)
	for i: int in 30:
		await process_frame
	_player().global_position = start * TILE


func _go() -> void:
	var slices: GDScript = load("res://src/dev/dev_slices.gd")
	change_scene_to_file(String(slices.call(&"start", &"flushing")))
	for i: int in 30:
		await process_frame
	await _open(Vector2(372, 559.5))
	print("diagonal runs across Main and Roosevelt")
	for i: int in 6:
		await _drive(Vector2(358, 550.5))
		await _drive(Vector2(372, 559.5))
	print("doubling back in front of a car")
	for i: int in 20:
		await _drive(Vector2(380, 555.5), false)
		await _drive(Vector2(380, 559.5))
	print("standing in the eastbound lane for a minute")
	await _drive(Vector2(380, 557.2))
	await _stand(60.0)
	var held: int = int(_traffic().call(&"vehicle_count"))
	var queued: int = _moving()
	await _drive(Vector2(380, 560))
	var recovered: float = -1.0
	for i: int in 600:
		await _tick()
		var lane: Array = (_traffic().get(&"lanes") as Dictionary)["roosevelt_eb"]
		if lane.any(func(v: Node2D) -> bool: return float(v.get(&"speed")) > 40.0):
			recovered = i / 60.0
			break
	print("  vehicles while camped %d (moving %d); eastbound moving again after %.1f s" % [held, queued, recovered])
	print("standing in the crossing for twenty seconds")
	await _drive(Vector2(365.5, 555.5))
	await _stand(20.0)
	await _drive(Vector2(372, 559.5))
	await _stand(8.0)
	print("  moving after clearing: %d" % _moving())
	print("pause")
	var spots: Array = []
	for lane: Array in (_traffic().get(&"lanes") as Dictionary).values():
		for vehicle: Node2D in lane:
			spots.append(vehicle.position)
	paused = true
	for i: int in 120:
		await process_frame
	var still: int = 0
	for lane: Array in (_traffic().get(&"lanes") as Dictionary).values():
		for vehicle: Node2D in lane:
			still += 1 if spots.has(vehicle.position) else 0
	paused = false
	print("  held still: %d of %d" % [still, spots.size()])
	print("scene changes")
	for i: int in 5:
		_bank()
		change_scene_to_file(ARCADE)
		for n: int in 20:
			await process_frame
		await _open(Vector2(343, 551.5))
		await _stand(2.0)
	_bank()
	print("RESULT driven-into ticks %d, walked-into ticks %d, longest queue %d, most vehicles %d, face-on-face over 0.5 s %d, stalls %s"
			% [_driven, _clips, _queue, _most, _overlaps, _stalled])
	quit()
