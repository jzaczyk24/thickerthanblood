extends Node
## See tools/capture_qns02.gd. A second argument adds the close shots and rooms.

const HOODS: Array[String] = ["astoria", "jackson_heights", "jamaica", "long_island_city"]
const ROOMS: Dictionary = {
	"astoria": ["jupiter_diner", "taverna_athena", "prague_hall", "astoria_cafe", "astoria_gym"],
	"jackson_heights": ["jackson_bakery", "spice_lotus", "abuelas", "roosevelt_grocery", "jackson_heights_restaurant"],
	"jamaica": ["kingston_flame", "jamaica_grocery", "jamaica_storefront"],
	"long_island_city": ["vernon_jackson_diner", "tio_pepes", "distefano_office", "lic_warehouse"],
}


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	for hood: String in HOODS:
		var path: String = "res://src/levels/queens/streets/%s.tscn" % hood
		var world: Node = (load(path) as PackedScene).instantiate()
		var spots: Dictionary = {}
		for node: Node in world.get_node(^"World").get_children():
			if node is SubwayStair or node is BusStop or String(node.name) in ["SpiceLotus", "JacksonBakery"]:
				spots[String(node.name).to_snake_case()] = (node as Node2D).position + Vector2(0, 48)
		world.free()
		if OS.get_cmdline_user_args().size() > 1:
			for spot: String in spots:
				await _shot(out, "%s_%s" % [hood, spot], path, spots[spot])
		for spot: String in spots:
			if spot in ["spice_lotus", "jackson_bakery", "bus_stop_1", "subway_1"]:
				await _shot(out, "%s_%s_wide" % [hood, spot], path, spots[spot])
		if not OS.get_cmdline_user_args().size() > 1:
			continue
		for room: String in ROOMS[hood]:
			await _shot(out, "%s_room_%s" % [hood, room], "res://src/levels/queens/%s.tscn" % room, Vector2.INF)
	get_tree().quit()


func _shot(out: String, shot: String, path: String, at: Vector2) -> void:
	GameState.reset()
	var zoom: float = 0.4 if shot.ends_with("_wide") else 1.0
	GameState.set_flag(NeighborhoodMap.OPENED_FLAG)
	GameState.set_location(path, &"car" if at != Vector2.INF else &"entrance")
	# Draw only the frames that are saved (needs --fixed-fps).
	RenderingServer.render_loop_enabled = false
	get_tree().change_scene_to_file(path)
	for i: int in 30:
		await get_tree().physics_frame
	if at != Vector2.INF:
		var level := get_tree().current_scene as Level
		level.player.global_position = at
		level.player.reset_physics_interpolation()
		level.camera.zoom = Vector2.ONE * zoom
		level.camera.snap_to_target()
	for i: int in 20:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, shot])
	print("shot ", shot)
