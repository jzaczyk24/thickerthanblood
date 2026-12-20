extends Node
## Driver for tests/smoke/prompt_smoke.gd; see there.

const P := preload("res://src/levels/prologue/prologue_scene.gd")

var _out: String = "user://prompt_smoke"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	var gs: Node = get_tree().root.get_node(^"GameState")
	gs.call(&"reset")
	# Past Dad's call from the garage, so nothing talks over the shots.
	gs.call(&"set_flag", &"pro_dad_asked")
	var level: PrologueScene = await _open(P.MORALES_HOUSE)
	await _stand(level, Vector2(330, 330), Vector2.DOWN)
	await _shot("prompt_0_nothing_targeted")
	var board: StoryProp = level.get_node(^"%Board")
	await _stand(level, board.global_position + Vector2(0, 30), Vector2.UP)
	await _shot("prompt_1_board_check_keyboard")
	level.interact_prompt.using_gamepad = true
	await _shot("prompt_2_board_check_gamepad")
	level.interact_prompt.using_gamepad = false
	await _stand(level, board.global_position + Vector2(0, 30), Vector2.DOWN)
	await _shot("prompt_3_turned_away")
	get_tree().quit(0)


func _open(path: String) -> PrologueScene:
	var gs: Node = get_tree().root.get_node(^"GameState")
	gs.call(&"set_location", path, &"")
	get_tree().change_scene_to_file(path)
	for i: int in 240:
		await get_tree().physics_frame
		var scene: PrologueScene = get_tree().current_scene as PrologueScene
		if scene != null and scene.is_node_ready() and i > 90:
			# Let any opening beat play out.
			while scene.dialogue_box.is_open():
				Input.action_press(&"interact")
				await get_tree().physics_frame
				Input.action_release(&"interact")
				for f: int in 3:
					await get_tree().physics_frame
			return scene
	return get_tree().current_scene as PrologueScene


func _stand(level: PrologueScene, at: Vector2, facing: Vector2) -> void:
	level.player.global_position = at
	level.player.facing = facing
	level.player.reset_physics_interpolation()
	level.camera.snap_to_target()
	for i: int in 12:
		await get_tree().physics_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(name + ".png"))
