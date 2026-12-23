extends Node
## See tools/capture_graybox.gd.


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	await _shot(out, "00_picker", GrayboxLevel.PICKER, false)
	for hood: Neighborhood in Neighborhood.get_all():
		if not hood.graybox:
			continue
		var at: Dictionary = hood.arrival()
		var scene: String = hood.maps[at["map"]]["scene"]
		GameState.reset()
		GameState.set_flag(NeighborhoodMap.OPENED_FLAG)
		GameState.set_location(scene, StringName(String(at["spawn"])))
		await _shot(out, String(hood.id) + "_street", scene, false)
		GameState.set_location(scene, StringName(String(at["spawn"])))
		await _shot(out, String(hood.id) + "_map", scene, true)
	get_tree().quit()


func _shot(out: String, name_: String, path: String, map: bool) -> void:
	get_tree().change_scene_to_file(path)
	for i: int in 40:
		await get_tree().physics_frame
	if map:
		(get_tree().current_scene as Level).neighborhood_map.open()
	for i: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, name_])
	print("shot ", name_)
