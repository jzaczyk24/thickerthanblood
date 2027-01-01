extends Node
## See tools/capture_transit.gd.

const FOUR: Array[StringName] = [&"player", &"alex", &"tina", &"darius"]

var out: String


func _ready() -> void:
	# Outlives the scene changes, and keeps going while an insert pauses.
	process_mode = Node.PROCESS_MODE_ALWAYS
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	_run.call_deferred()


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var slices: GDScript = load("res://src/dev/dev_slices.gd")
	var transit: GDScript = load("res://src/dev/transit.gd")
	await _scene("res://src/dev/dev_select.tscn")
	var select: Node = get_tree().current_scene
	await _shot("dev_slices_list")
	var rows: Array = select.get(&"rows")
	for i: int in rows.size():
		if rows[i]["label"] == "Transit sequences":
			select.call(&"choose", i)
			break
	await _frames(4)
	await _shot("dev_transit_page")

	# Every plate of every trip, over the street the party leaves from.
	var path: String = slices.call(&"start_custom", &"flushing", FOUR, &"player")
	await _scene(path)
	var trips: Dictionary = TransitInsert.data()["trips"]
	for trip: String in trips:
		var line: String = "Q14" if trip.begins_with("q14:") else String(select_line(trip))
		TransitInsert.depart(get_tree(), trip, line, trip.get_slice(">", 1), Callable())
		var name: String = trip.replace(">", "_to_").replace(":", "_")
		var count: int = TransitInsert.current.plates.size()
		for plate: int in count:
			await _frames(30)
			await _shot("insert_%s_%d_%s" % [name, plate + 1, TransitInsert.current.plates[plate]])
			await _frames(int(TransitInsert.SECONDS * 60.0) - 30 + 2)
		await _frames(10)

	# The far end of real rides, four walking.
	for ride: Array in [["flushing", "jackson", "7 to Jackson Heights"], ["jackson", "jamaica", "E"],
			["jamaica", "main", "Q44 to Flushing"], ["flushing", "astoria", "7 to Queensboro Plaza"]]:
		transit.call(&"travel", get_tree(), ride[1], ride[0], ride[2])
		for i: int in 900:
			await get_tree().physics_frame
			if not TransitInsert.running():
				break
		await _frames(60)
		await _shot("arrive_%s_from_%s" % [ride[1], ride[0]])
	get_tree().quit()


func select_line(trip: String) -> String:
	return (load("res://src/dev/dev_select.gd") as GDScript).call(&"_trip_line", trip)


func _scene(path: String) -> void:
	get_tree().change_scene_to_file(path)
	await _frames(40)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _shot(shot: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i: int in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, shot])
	RenderingServer.render_loop_enabled = false
	print("shot ", shot)
