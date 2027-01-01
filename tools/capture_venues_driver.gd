extends Node
## See tools/capture_venues.gd.

const ROOM: String = "res://src/levels/queens/%s.tscn"

var _out: String


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var level: Level = await _enter("underground_venue")
	await _shot("lodge_1_sign")
	level.call(&"end_sign")
	level.camera.snap_to_target()
	await _shot("lodge_2_entrance")
	await _stand(level, Vector2(128, 240), Vector2.LEFT)
	await _shot("lodge_3_promoter")
	level.player.try_interact()
	await _shot("lodge_4_card")
	level = await _enter("underground_venue")
	level.call(&"end_sign")
	await _stand(level, Vector2(440, 240), Vector2.UP)
	await _shot("lodge_5_champion_side")
	for bout: String in ["wrestling_bout_1", "wrestling_championship"]:
		GameState.reset()
		for id: StringName in [&"wrestling_bout_1", &"wrestling_bout_2", &"wrestling_bout_3"]:
			GameState.set_flag(Challenges.done_flag(id))
		GameState.set_location(ROOM % "underground_venue", &"entrance")
		Challenges.begin(StringName(bout), Vector2(150, 240), Vector2.LEFT)
		await _change(Challenges.COMBAT_SCENE, 90)
		await _shot("fight_" + bout)
		GameState.encounter = null

	level = await _enter("ems_station")
	await _shot("ems_1_arrival")
	for spot: String in ["DispatchDesk", "CoffeeCounter"]:
		(level.get_node("World/" + spot) as ViewSpot).look()
		await _shot("ems_2_" + spot.to_snake_case())
		(level.get_node(^"ViewInsert") as ViewInsert).close()
		await get_tree().process_frame
	await _stand(level, Vector2(-100, 170), Vector2.UP)
	await _shot("ems_3_west_wing")
	await _stand(level, Vector2(430, 130), Vector2.UP)
	await _shot("ems_4_east_wing")
	Quests.complete(&"tina_personal_story")
	await _stand(level, Vector2(192, 290), Vector2.DOWN)
	(level.get_node(^"World/ExitDoor") as Door).use()
	await _shot("ems_5_handoff")

	level = await _enter("flushing_club")
	await _shot("club_1_entrance")
	await _stand(level, Vector2(110, 196), Vector2.UP)
	await _shot("club_2_bar")
	await _stand(level, Vector2(300, 140), Vector2.UP)
	await _shot("club_3_stage")
	get_tree().quit()


func _enter(room: String) -> Level:
	GameState.reset()
	GameState.join_party(&"alex")
	var path: String = ROOM % room
	GameState.set_location(path, &"entrance")
	await _change(path, 30)
	return get_tree().current_scene as Level


## Draw only the frames that are saved (needs --fixed-fps).
func _change(path: String, frames: int) -> void:
	RenderingServer.render_loop_enabled = false
	get_tree().change_scene_to_file(path)
	for i: int in frames:
		await get_tree().physics_frame


func _stand(level: Level, at: Vector2, facing: Vector2) -> void:
	RenderingServer.render_loop_enabled = false
	level.player.global_position = at
	level.player.facing = facing
	level.player.reset_physics_interpolation()
	level.camera.snap_to_target()
	for i: int in 60:
		await get_tree().physics_frame


func _shot(shot: String) -> void:
	RenderingServer.render_loop_enabled = false
	for i: int in 10:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot])
	print("shot ", shot)
