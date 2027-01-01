extends Node
## See tools/capture_bosses.gd. Uses the development slots, never the game's save.

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const SELECT: String = "res://src/dev/dev_select.tscn"

var _out: String = ""


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	Slices.set(&"gallery_return", true)
	get_tree().change_scene_to_file(SELECT)
	await _frames(20)
	_save("menu_boss_gallery")
	var shots: Dictionary = {&"bp_chapter_1": "chapter_1_wrench", &"bp_chapter_2": "chapter_2_boxer",
			&"bp_chapter_3": "chapter_3_burgundy", &"bp_chapter_4": "chapter_4_green_coat",
			&"bp_viktor_i": "viktor_i", &"bp_viktor_ii": "viktor_ii", &"bp_viktor_iii": "viktor_iii"}
	for id: StringName in shots:
		get_tree().change_scene_to_file(Slices.start_boss(id))
		# Long enough for the opening lines and a command menu.
		await _frames(420)
		_save(shots[id])
	MusicManager.stop(0.0)
	DevBuild.leave()
	get_tree().quit()


## Draws only the last frames before a shot (needs --fixed-fps; no GPU
## particles in the game).
func _frames(count: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i: int in count:
		if i == count - 5:
			RenderingServer.render_loop_enabled = true
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw


func _save(stem: String) -> void:
	get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [_out, stem])
	print("shot ", stem)
