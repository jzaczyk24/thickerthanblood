extends Node
## Driver for tests/smoke/music_smoke.gd; see there.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const PIZZERIA: String = "res://src/levels/pizzeria/pizzeria.tscn"

var _out: String = "user://music_smoke"
var _record := AudioEffectRecord.new()
var _log := PackedStringArray()
var _t0: int = 0
var _music: MusicManagerNode
var _game_state: GameStateNode
var _started: Array[String] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	_music = get_tree().root.get_node(^"MusicManager") as MusicManagerNode
	_game_state = get_tree().root.get_node(^"GameState") as GameStateNode
	_music.cue_started.connect(func(key: StringName) -> void:
		_started.append(String(key))
		_note("cue_started %s" % key))
	_music.cue_stopped.connect(func(key: StringName) -> void: _note("cue_stopped %s" % key))
	_music.one_shot_finished.connect(func(key: StringName) -> void: _note("one_shot_finished %s" % key))
	AudioServer.add_bus_effect(0, _record)
	_record.set_recording_active(true)
	_t0 = Time.get_ticks_msec()

	_note("== title")
	get_tree().change_scene_to_file(_game_state.TITLE_SCENE)
	await _wait_scene(_game_state.TITLE_SCENE)
	await _sample(4.0)
	await _shot("1_title")

	_note("== dev: 2002 street")
	(get_tree().current_scene as TitleScreen).choose(2)  # DEV: 2002 STREET (New Game opens the 1990 prologue now)
	await _wait_scene(STREET)
	await _sample(4.0)
	await _shot("2_street")
	var overlay: DebugOverlay = get_tree().current_scene.find_child("DebugOverlay", true, false) as DebugOverlay
	if overlay != null and overlay.soundtrack_panel != null:
		overlay.soundtrack_panel.visible = true
		await _shot("2b_soundtrack_panel")
		overlay.soundtrack_panel.visible = false

	_note("== into Freddy's")
	var before: float = _music.get_position()
	await _walk_onto(get_tree().current_scene.find_child("PizzeriaDoor", true, false) as Node2D)
	await _wait_scene(PIZZERIA)
	await _sample(3.0)
	await _shot("3_pizzeria")
	_note("position kept going: %s (%.2f -> %.2f)" % [_music.get_position() > before, before, _music.get_position()])

	_note("== back out")
	await _walk_onto(get_tree().current_scene.find_child("ExitDoor", true, false) as Node2D)
	await _wait_scene(STREET)
	await _sample(3.0)

	_note("== street fight (win)")
	_game_state.set_flag(&"sub_pizzeria_met")
	await get_tree().physics_frame
	var fight_at: float = _music.get_position()
	await _walk_onto(get_tree().current_scene.find_child("PizzeriaStreetFight", true, false) as Node2D)
	await _wait_scene(_game_state.COMBAT_SCENE)
	await _sample(2.0)
	await _shot("4_combat")
	await _fight()
	await _wait_scene(STREET)
	_note("exploration left at %.2f, back at %.2f" % [fight_at, _music.get_position()])
	await _sample(4.0)

	_note("== fight (lose)")
	var loss := EncounterData.new()
	loss.id = &"smoke_defeat"
	loss.enemies = [load("res://data/enemies/placeholder_enemy.tres") as CharacterData] as Array[CharacterData]
	_game_state.player.take_damage(_game_state.player.health - 1)
	var player: Player = get_tree().current_scene.find_child("Player", true, false) as Player
	_game_state.start_encounter(loss, player.global_position, player.facing)
	get_tree().change_scene_to_file(_game_state.COMBAT_SCENE)
	await _wait_scene(_game_state.COMBAT_SCENE)
	await _fight()
	await _wait_scene(_game_state.GAME_OVER_SCENE)
	await _shot("5_game_over")
	var piano: float = _music.manifest.get_cue(_music.config.game_over_cue).get_length()
	await _sample(piano + 4.0)

	_note("== return to title")
	(get_tree().current_scene as GameOverScreen).to_title()
	await _wait_scene(_game_state.TITLE_SCENE)
	await _sample(12.0)

	_record.set_recording_active(false)
	var wav: AudioStreamWAV = _record.get_recording()
	var wav_path: String = _out.path_join("music_smoke.wav")
	wav.save_to_wav(wav_path)
	_note("cues started in order: %s" % ", ".join(_started))
	_note("saved %s (%.1f s)" % [wav_path, wav.get_length()])
	var file := FileAccess.open(_out.path_join("timeline.txt"), FileAccess.WRITE)
	file.store_string("\n".join(_log) + "\n")
	file.close()
	_music.stop(0.0)
	await get_tree().create_timer(0.2).timeout
	get_tree().quit(0)


func _fight() -> void:
	for i: int in 2000:
		var combat: CombatScene = get_tree().current_scene as CombatScene
		if combat == null:
			return
		if combat.mode == CombatScene.Mode.COMMAND:
			combat.choose(0)
		elif combat.mode == CombatScene.Mode.ENDED:
			_note("battle over: %s" % combat.get_message())
			await _sample(1.0)
			# Once completes the results screen, again leaves it.
			combat.confirm()
			combat.confirm()
			return
		await get_tree().physics_frame


func _walk_onto(target: Node2D) -> void:
	var player: Player = get_tree().current_scene.find_child("Player", true, false) as Player
	player.global_position = target.global_position
	player.reset_physics_interpolation()
	for i: int in 4:
		await get_tree().physics_frame


func _wait_scene(path: String) -> void:
	for i: int in 600:
		if get_tree().current_scene != null and get_tree().current_scene.scene_file_path == path:
			await get_tree().process_frame
			_note("scene %s" % path.get_file())
			return
		await get_tree().process_frame
	_note("TIMEOUT waiting for %s" % path)


## Logs music state and the Master bus peak every half second.
func _sample(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().create_timer(0.5).timeout
		var peak: float = maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0))
		_note("  %-34s pos %6.2f  gain %.2f  peak %6.1f dB%s" % [
			_music.get_current_key() if _music.get_current_cue() != null else "(silence)",
			_music.get_position(), _music.get_current_gain(), peak,
			"  held:%s" % _music.get_held_cue().key if _music.get_held_cue() != null else ""])


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	var image: Image = get_tree().root.get_texture().get_image()
	image.save_png(_out.path_join("%s.png" % name))


func _note(text: String) -> void:
	var line: String = "%7.2f  %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, text]
	_log.append(line)
	print(line)
