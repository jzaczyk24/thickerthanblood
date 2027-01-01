extends Node
## See tools/capture_challenge_art.gd. Uses the development slots, never the
## game's save.

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const SELECT: String = "res://src/dev/dev_select.tscn"
const BOUTS: Dictionary[StringName, String] = {
	&"bp_astoria_exhibition": "retired_boxer", &"bp_astoria_mastery": "sparring_partner",
	&"bp_wrestling_bout_1": "wrestler_1", &"bp_wrestling_bout_2": "wrestler_2",
	&"bp_wrestling_bout_3": "wrestler_3", &"bp_wrestling_championship": "wrestling_champion",
	&"bp_whitestone_mastery": "mastery_whitestone", &"bp_flushing_mastery": "mastery_flushing_1",
	&"bp_jackson_heights_mastery": "mastery_jackson_heights",
	&"bp_jamaica_mastery": "mastery_jamaica", &"bp_lic_mastery": "mastery_lic",
}

var _out: String = ""


func _ready() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	await _gallery()
	for id: StringName in BOUTS:
		get_tree().change_scene_to_file(Slices.start_boss(id))
		await _frames(420)
		_save(BOUTS[id])
		if id == &"bp_flushing_mastery":
			# Targeting, with all four up.
			var combat: CombatScene = get_tree().current_scene.get(&"combat")
			combat.choose(0)
			combat.highlight(3)
			await _frames(20)
			_save("flushing_targeting")
	await _speaking()
	MusicManager.stop(0.0)
	DevBuild.leave()
	get_tree().quit()


func _gallery() -> void:
	Slices.set(&"gallery_return", true)
	get_tree().change_scene_to_file(SELECT)
	await _frames(20)
	var menu: Node = get_tree().current_scene
	menu.call(&"_show_bouts")
	var rows: Array = menu.get(&"rows")
	for i: int in rows.size():
		if rows[i]["label"] == "Wrestling Championship":
			menu.set(&"_selected", i)
	(menu as Control).queue_redraw()
	await _frames(10)
	_save("gallery_bouts")
	for i: int in rows.size():
		if rows[i].has("foe"):
			menu.set(&"_selected", i)
			(menu as Control).queue_redraw()
			await _frames(6)
			_save("gallery_%s" % String(rows[i]["label"]).to_snake_case())


func _speaking() -> void:
	var box: DialogueBox = (load("res://src/ui/dialogue_box.tscn") as PackedScene).instantiate() as DialogueBox
	box.portraits = DialoguePortraits.PARTY_2002
	var layer := CanvasLayer.new()
	layer.layer = 100
	get_tree().root.add_child(layer)
	layer.add_child(box)
	var win: PackedStringArray = Challenges.find(&"astoria_exhibition").win_lines
	box.play(DialogueScript.parse("== start\n" + win[1] + "\n"))
	await _frames(240)
	_save("boxer_speaking")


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
