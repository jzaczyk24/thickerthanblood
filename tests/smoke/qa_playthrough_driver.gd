extends Node
## Driver for tests/smoke/qa_playthrough.gd; see there.

const Walkthrough := preload("res://tests/support/prologue_walkthrough.gd")

var _out: String = "user://qa_playthrough"
var _game_state: GameStateNode
var _report: PackedStringArray = []
var _started: int = 0
var _audio: Node = (load("res://tests/smoke/audio_log.gd") as GDScript).new()


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	add_child(_audio)
	_run.call_deferred(args.size() > 1 and args[1] == "wait", args.size() > 1 and args[1] == "slice")


func _run(other_branch: bool, slice_only: bool = false) -> void:
	var tree: SceneTree = get_tree()
	_started = Time.get_ticks_msec()
	_game_state = tree.root.get_node(^"GameState") as GameStateNode
	_game_state.reset()
	if slice_only:
		await _slice_only(tree)
		return
	tree.change_scene_to_file(_game_state.TITLE_SCENE)
	for i: int in 60:
		await tree.process_frame
		if tree.current_scene is TitleScreen:
			break
	await _shot("00_title")
	(tree.current_scene as TitleScreen).choose(0)
	var walk: RefCounted = Walkthrough.new(tree)
	walk.set(&"walking", true)
	walk.set(&"on_beat", func(beat: String) -> void:
		_note("beat " + beat)
		await _shot(beat))
	var options: Dictionary = {"ride": "come_up", "take_tape": true, "exit": "stay"}
	if other_branch:
		options = {"ride": "wait", "socks_first": true, "take_tape": false, "exit": "follow", "tapes": [1, 0, 1, 1]}
	# Keep going after a miss: the walk places the player and carries on, so
	# one report lists every problem on the route.
	walk.set(&"keep_going", true)
	await walk.call(&"run", options)
	_note("prologue done: %d failures, walked %d px on foot" % [(walk.get(&"failures") as PackedStringArray).size(), roundi(walk.call(&"distance_walked"))])
	var slice_failures: PackedStringArray = []
	var slice_notes: PackedStringArray = []
	if tree.current_scene != null:
		# The route's save and Continue must not touch a real save.
		SaveGame.path = _out.path_join("save.json")
		var slice: RefCounted = (load("res://tests/support/route_walkthrough.gd") as GDScript).new(tree, walk)
		slice.set(&"on_beat", func(beat: String) -> void:
			_note("beat " + beat)
			await _shot(beat))
		await slice.call(&"run")
		await slice.call(&"run_route")
		slice_failures = slice.get(&"failures")
		slice_notes = slice.get(&"notes")
	var report := FileAccess.open(_out.path_join("report.txt"), FileAccess.WRITE)
	report.store_string("QA playthrough (%s branch), %d s\n\n" % ["wait" if other_branch else "come_up", (Time.get_ticks_msec() - _started) / 1000])
	report.store_string("TIMELINE\n" + "\n".join(_report))
	report.store_string("\n\n150TH STREET AND THE ROUTE\n" + "\n".join(slice_notes))
	report.store_string("\n\nWALK MISSES (approaches the route couldn't make on foot)\n" + "\n".join(walk.get(&"walk_misses")))
	report.store_string("\n\nFAILURES\n" + "\n".join(walk.get(&"failures")) + "\n" + "\n".join(slice_failures))
	report.store_string("\n\nTRANSCRIPT\n" + "\n".join(walk.get(&"transcript")))
	report.close()
	_audio.call(&"save", _out.path_join("audio.csv"))
	var total: int = (walk.get(&"failures") as PackedStringArray).size() + slice_failures.size()
	print("qa playthrough: %d failures -> %s" % [total, ProjectSettings.globalize_path(_out)])
	tree.quit(0 if total == 0 else 1)


## "slice": skip the prologue (as DEV: 2002 STREET does) and play only the
## Freddy's loop and the first fight.
func _slice_only(tree: SceneTree) -> void:
	_game_state.set_flag(&"pro_complete")
	_game_state.set_location(_game_state.FIRST_LEVEL, &"")
	tree.change_scene_to_file(_game_state.FIRST_LEVEL)
	var slice: RefCounted = (load("res://tests/support/slice_walkthrough.gd") as GDScript).new(tree, null)
	slice.set(&"on_beat", func(beat: String) -> void:
		_note("beat " + beat)
		await _shot(beat))
	await slice.call(&"run")
	var failures: PackedStringArray = slice.get(&"failures")
	var report := FileAccess.open(_out.path_join("report.txt"), FileAccess.WRITE)
	report.store_string("QA playthrough (slice only), %d s\n\nTIMELINE\n%s\n\nFREDDY'S AND THE FIRST FIGHT\n%s\n\nFAILURES\n%s\n" % [
			(Time.get_ticks_msec() - _started) / 1000, "\n".join(_report), "\n".join(slice.get(&"notes")), "\n".join(failures)])
	report.close()
	_audio.call(&"save", _out.path_join("audio.csv"))
	print("qa playthrough (slice): %d failures -> %s" % [failures.size(), ProjectSettings.globalize_path(_out)])
	tree.quit(0 if failures.is_empty() else 1)


func _note(text: String) -> void:
	if text.begins_with("beat "):
		_audio.set(&"beat", text.trim_prefix("beat "))
	var line: String = "%6.1fs  %s" % [(Time.get_ticks_msec() - _started) / 1000.0, text]
	_report.append(line)
	print(line)


func _shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(_out.path_join(name + ".png"))
