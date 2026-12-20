extends Node
## Driver for tests/smoke/gantry_smoke.gd; see there.

const PRESETS: Array[StringName] = [&"main_story", &"phase_ii", &"phase_iii"]
const NAMES: Array[String] = ["1_movement_i_just_business", "2_movement_ii_collateral_damage", "3_movement_iii_his_fathers_son"]

var _out: String = "user://gantry_smoke"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	var music: Node = get_tree().root.get_node(^"MusicManager")
	music.set_process(false)
	for i: int in PRESETS.size():
		var finale: GantryFinale = (load("res://src/levels/gantry/gantry_finale.tscn") as PackedScene).instantiate()
		finale.preset = GantrySetup.load_preset(PRESETS[i])
		finale.skip_dialogue = true
		finale.turn_delay = 0.6
		get_tree().root.add_child(finale)
		for n: int in 240:
			if finale.combat != null and finale.combat.boss_hud != null:
				break
			await get_tree().process_frame
		for n: int in 90:
			await get_tree().process_frame
		await _shot(NAMES[i])
		finale.queue_free()
		await get_tree().process_frame
	get_tree().quit(0)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(name + ".png"))
