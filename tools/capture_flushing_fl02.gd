extends SceneTree
## The FL02 proof points A to F as native 640x360 frames with the HUD, from a
## fresh Flushing slice. Seeded jumps, for iteration and art reference only:
## final review evidence is walked. Prints where the party stands at each.
##
##   godot --path . --fixed-fps 60 --resolution 640x360 -s res://tools/capture_flushing_fl02.gd -- <out_dir>

const TILE: float = 32.0
const STREET: String = "res://src/levels/queens/streets/flushing.tscn"
const ARCADE: String = "res://src/levels/queens/arcade/arcade_ground.tscn"
const SEED: int = 2002
## {name, tile the brothers stand on}
const STREET_SPOTS: Array[Array] = [
	["B1_stop_west", Vector2(588, 559.8)],
	["B2_north_side", Vector2(588, 551)],
	["C1_overtime", Vector2(378, 551.5)],
	["C2_stairs_and_main", Vector2(371, 558.5)],
	["D1_arcade_approach", Vector2(343, 551.5)],
	["E1_main_exit", Vector2(359.5, 473)],
	["E2_main_north", Vector2(359.5, 462)],
	["E3_main_south", Vector2(359.5, 485)],
]
const ROOM_SPOTS: Array[Array] = [
	["D2_music_and_bags", Vector2(8, 9)],
	["D3_watches_and_phones", Vector2(20, 9)],
]

var _out: String = "user://fl02"


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	seed(SEED)
	var slices: GDScript = load("res://src/dev/dev_slices.gd")
	change_scene_to_file(String(slices.call(&"start", &"flushing")))
	await process_frame
	await process_frame
	await _shot("A1_first_frame")
	await _wait(300)
	await _shot("A2_five_seconds")
	for spot: Array in STREET_SPOTS:
		await _jump(spot[1])
		await _shot(spot[0])
	change_scene_to_file(ARCADE)
	await _wait(10)
	for spot: Array in ROOM_SPOTS:
		await _jump(spot[1])
		await _shot(spot[0])
	var state: Node = root.get_node(^"GameState")
	state.call(&"set_location", "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn", &"q14")
	change_scene_to_file("res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn")
	await _wait(90)
	await _shot("F1_whitestone_stop")
	state.call(&"set_location", STREET, &"q14")
	change_scene_to_file(STREET)
	await _wait(90)
	await _shot("F2_back_by_q14")
	quit()


func _jump(tile: Vector2) -> void:
	var player: Node2D = current_scene.get_node(^"World/Player")
	player.global_position = tile * TILE
	current_scene.get_node(^"GameCamera").call(&"snap_to_target")
	await _wait(240)


func _wait(frames: int) -> void:
	# Only frames that get saved are drawn: a software renderer is slow. Needs
	# --fixed-fps 60, and must go if the game ever gets GPU particles.
	RenderingServer.render_loop_enabled = false
	for i: int in frames:
		if i == frames - 5:
			RenderingServer.render_loop_enabled = true
		await process_frame
	RenderingServer.render_loop_enabled = true


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(_out.path_join(shot_name + ".png"))
	var player: Node2D = current_scene.get_node(^"World/Player")
	var alex: Node2D = current_scene.get_node(^"World/Alex")
	print("%s %dx%d sergio %s alex %s" % [shot_name, image.get_width(), image.get_height(),
			player.global_position, alex.global_position])
