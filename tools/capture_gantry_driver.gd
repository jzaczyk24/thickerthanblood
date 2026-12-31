extends Node
## See tools/capture_gantry.gd. Uses the development slots, never the game's save.

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")

var _out: String = ""


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	await _fields()
	await _confrontation()
	await _fights()
	await _storyboard()
	DevBuild.leave()
	get_tree().quit()


func _fields() -> void:
	Slices.start_gantry(&"gp01_day")
	for time: StringName in GantryParkPlan.TIMES:
		GantryPark.forced_time = time
		for map: StringName in GantryParkPlan.MAPS:
			await _open(GantryParkPlan.scene_of(map), &"entrance", 240)
			_save("map_%s_%s" % [time, map])


func _confrontation() -> void:
	Slices.start_gantry(&"gp01_before")
	await _open(GantryParkPlan.scene_of(&"arena"), &"entrance", 60)
	var park := get_tree().current_scene as GantryPark
	park.player.global_position = GantryParkPlan.CONFRONTATION_SPOT + Vector2(0, 46)
	park.player.facing = Vector2.UP
	park.player.reset_physics_interpolation()
	park.field_party.place(park.player.global_position, [Vector2(-40, 14), Vector2(40, 14), Vector2(0, 30)])
	await _frames(30)
	_save("confrontation_arrival")
	park.ask_to_begin()
	await _frames(90)
	_save("confrontation_confirm")


func _fights() -> void:
	for id: StringName in [&"gp01_i", &"gp01_ii", &"gp01_iii"]:
		var scene: String = Slices.start_gantry(id)
		get_tree().change_scene_to_file(scene)
		await _frames(300)
		_save("battle_%s" % String(id).trim_prefix("gp01_"))


func _storyboard() -> void:
	var scene: String = Slices.start_gantry(&"gp01_review")
	get_tree().change_scene_to_file(scene)
	await _frames(20)
	for i: int in GantryStage.SHOTS.size():
		(get_tree().current_scene).call(&"show_shot", i)
		await _frames(10)
		_save("shot_%02d" % (i + 1))


func _open(scene: String, spawn: StringName, frames: int) -> void:
	GameState.set_location(scene, spawn)
	get_tree().change_scene_to_file(scene)
	await _frames(frames)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw


func _save(stem: String) -> void:
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [_out, stem])
	print("shot ", stem)
