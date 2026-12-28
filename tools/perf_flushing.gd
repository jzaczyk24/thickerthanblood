extends SceneTree
## Frame times in Flushing at each pedestrian density, standing at Main and
## Roosevelt. Run in a window for rendered figures, or headless for game
## logic alone.
##
##   godot --path . --disable-vsync -s res://tools/perf_flushing.gd

const STREET: String = "res://src/levels/queens/streets/flushing.tscn"
const FRAMES: int = 600


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var density: GDScript = load("res://src/world/pedestrians/pedestrian_density.gd")
	change_scene_to_file(STREET)
	for i: int in 30:
		await process_frame
	var player: Node2D = current_scene.get_node(^"World/Player")
	player.global_position = Vector2(360, 551) * 32.0
	var crowd: Node = current_scene.get_node(^"World/Pedestrians")
	var rendered: bool = DisplayServer.get_name() != "headless"
	print("mode: %s, renderer: %s" % ["rendered" if rendered else "headless (game logic only)",
			RenderingServer.get_video_adapter_name() if rendered else "none"])
	Engine.max_fps = 0
	for id: StringName in [&"off", &"low", &"normal", &"high"]:
		density.call(&"set_id", id)
		for i: int in 180:
			await physics_frame
		var times: PackedFloat32Array = PackedFloat32Array()
		var near: int = 0
		var last: int = Time.get_ticks_usec()
		for i: int in FRAMES:
			await process_frame
			var now: int = Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
			near += int(crowd.call(&"near_count"))
		times.sort()
		var total: float = 0.0
		for ms: float in times:
			total += ms
		print("%-6s nearby %4.1f  frame ms avg %.2f  95th %.2f  worst %.2f"
				% [id, near / float(FRAMES), total / FRAMES, times[int(FRAMES * 0.95)], times[-1]])
	quit()
