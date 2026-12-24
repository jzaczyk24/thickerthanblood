extends Node
## See tools/capture_whitestone.gd.

const W: String = "res://src/levels/whitestone/"
const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameState.reset()
	GameState.set_flag(NeighborhoodMap.OPENED_FLAG)
	await _shot(out, "01_arrival_150th", STREET, &"arrival")
	await _shot(out, "02_freddys_door", STREET, &"pizzeria_front")
	await _shot(out, "03_clothing_door", STREET, &"clothing_shop_front")
	await _shot(out, "04_bodega_door", STREET, &"bodega_front")
	await _shot(out, "05_14th_ave_west", W + "14th_ave_west.tscn", &"")
	await _shot(out, "06_14th_ave_east", W + "14th_ave_east.tscn", &"")
	await _shot(out, "07_12th_ave", W + "12th_ave_west.tscn", &"")
	await _shot(out, "08_149th_st", W + "149th_street.tscn", &"")
	await _shot(out, "09_clintonville", W + "clintonville_street.tscn", &"")
	await _shot(out, "10_14th_road", W + "14th_road.tscn", &"")
	# Standing at an entrance, facing it: the named prompt.
	await _shot(out, "14_enter_prompt", STREET, &"clothing_shop_front", false, false, Vector2.LEFT)
	# The map, with a side story under way and places found.
	for place: Dictionary in Neighborhood.for_level(STREET).places:
		GameState.set_flag(NeighborhoodMap.found_flag(place["id"]))
	GameState.set_flag(&"quest_substory_01_pinche_gato", 3)
	await _shot(out, "11_map_outside", STREET, &"arrival", true)
	await _shot(out, "12_map_inside_shop", "res://src/levels/bodega/bodega.tscn", &"entrance", true)
	await _shot(out, "13_world_inspector", STREET, &"arrival", false, true)
	get_tree().quit()


func _shot(out: String, name_: String, path: String, spawn: StringName,
		map: bool = false, inspector: bool = false, face: Vector2 = Vector2.ZERO) -> void:
	GameState.set_location(path, spawn)
	get_tree().change_scene_to_file(path)
	for i: int in 40:
		await get_tree().physics_frame
	var level: Level = get_tree().current_scene as Level
	if face != Vector2.ZERO:
		var door: Node2D = level.get_node(^"World/ClothingShopDoor/Shape") as Node2D
		level.player.global_position = Vector2(door.global_position.x + 20.0, door.global_position.y + 8.0)
		level.player.facing = face
		for i: int in 10:
			await get_tree().physics_frame
	if map:
		level.neighborhood_map.open()
	if inspector:
		(level.get_node(^"WorldInspector") as CanvasLayer).visible = true
	for i: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, name_])
	print("shot ", name_)
