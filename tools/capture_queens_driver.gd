extends Node
## See tools/capture_queens.gd.


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	await _shot(out, "00_picker", QueensPicker.PATH, false)
	for hood: Neighborhood in Neighborhood.get_all():
		if hood.id == &"whitestone":
			continue
		var at: Dictionary = hood.arrival()
		var scene: String = hood.maps[at["map"]]["scene"]
		GameState.reset()
		GameState.set_flag(NeighborhoodMap.OPENED_FLAG)
		GameState.set_location(scene, StringName(String(at["spawn"])))
		await _shot(out, String(hood.id) + "_street", scene, false)
		GameState.set_location(scene, StringName(String(at["spawn"])))
		await _shot(out, String(hood.id) + "_map", scene, true)
		for place: Dictionary in hood.places:
			GameState.set_location(scene, &"")
			await _shot(out, "%s_%s" % [hood.id, place["id"]], scene, false,
					(Vector2(place["cell"] as Vector2i) + Vector2(0.5, 2.0)) * Neighborhood.TILE)
	get_tree().quit()


func _shot(out: String, name_: String, path: String, map: bool, at: Vector2 = Vector2.INF) -> void:
	get_tree().change_scene_to_file(path)
	for i: int in 40:
		await get_tree().physics_frame
	if at != Vector2.INF:
		var level: Level = get_tree().current_scene as Level
		level.player.global_position = at
		level.player.reset_physics_interpolation()
		level.camera.snap_to_target()
	if map:
		(get_tree().current_scene as Level).neighborhood_map.open()
	for i: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, name_])
	print("shot ", name_)
