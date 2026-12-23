extends Node
## Driver for tests/smoke/prologue_smoke.gd; see there.

const Walkthrough := preload("res://tests/support/prologue_walkthrough.gd")
const P := preload("res://src/levels/prologue/prologue_scene.gd")

var _out: String = "user://prologue_smoke"
var _game_state: GameStateNode


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred(args.size() > 1 and args[1] == "wait")


func _run(other_branch: bool) -> void:
	var tree: SceneTree = get_tree()
	_game_state = tree.root.get_node(^"GameState") as GameStateNode
	await _kitchens(tree)
	_game_state.reset()
	tree.change_scene_to_file(_game_state.TITLE_SCENE)
	for i: int in 60:
		await tree.process_frame
		if tree.current_scene is TitleScreen:
			break
	await _shot("0_title")
	(tree.current_scene as TitleScreen).choose(0)
	var walk: RefCounted = Walkthrough.new(tree)
	walk.set(&"on_beat", func(beat: String) -> void: await _shot(beat))
	var options: Dictionary = {"ride": "come_up", "take_tape": true, "exit": "stay"}
	if other_branch:
		options = {"ride": "wait", "socks_first": true, "take_tape": false, "exit": "follow", "tapes": [1, 0, 1, 1]}
	await walk.call(&"run", options)
	for i: int in 2000:
		await tree.process_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == _game_state.FIRST_LEVEL:
			break
	for i: int in 90:
		await tree.process_frame
	await _shot("8_150th_street_2002")
	var report := FileAccess.open(_out.path_join("transcript.txt"), FileAccess.WRITE)
	report.store_string("\n".join(walk.get(&"transcript")))
	report.store_string("\n\nFAILURES:\n" + "\n".join(walk.get(&"failures")))
	report.close()
	print("prologue smoke: %d lines, %d failures -> %s" % [(walk.get(&"transcript") as PackedStringArray).size(),
			(walk.get(&"failures") as PackedStringArray).size(), ProjectSettings.globalize_path(_out)])
	tree.quit(0 if (walk.get(&"failures") as PackedStringArray).is_empty() else 1)


## The DiStefano kitchen, 1990 evening and 2002, from the one camera.
func _kitchens(tree: SceneTree) -> void:
	for stage: String in ["evening", "2002"]:
		_game_state.reset()
		_game_state.set_flag(P.STAGE_FLAG, stage)
		_game_state.set_location(P.MALBA_HOUSE, &"kitchen" if stage == "evening" else &"back_step")
		tree.change_scene_to_file(P.MALBA_HOUSE)
		for i: int in 240:
			await tree.process_frame
		await _shot("kitchen_%s" % ("1990" if stage == "evening" else "2002"))


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(_out.path_join(name + ".png"))
