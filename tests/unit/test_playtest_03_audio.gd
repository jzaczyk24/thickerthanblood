extends TestCase
## Playtest 03, item 5: the title's alternate opening, the Malba house cue under
## the 2002 kitchen, and the map's music coming back after both fights.

const Walkthrough := preload("res://tests/support/prologue_walkthrough.gd")
const HOUSE: StringName = &"malba_sunday"
const STREET: String = GameStateNode.FIRST_LEVEL
const ROAD: String = "res://src/levels/whitestone/12th_ave_west.tscn"
const FIGHTS: Array[Array] = [
	[STREET, "res://data/encounters/pizzeria_street.tres"],
	[ROAD, "res://data/encounters/pinche_gato_tough_guys.tres"],
]

var _old_path: String


func before_each() -> void:
	_old_path = SaveGame.path
	SaveGame.path = "user://test_playtest_03_audio.json"
	SaveGame.delete()
	GameState.reset()
	MusicManager.stop(0.0)
	MusicManager.clear_overrides()


func after_each() -> void:
	SaveGame.delete()
	SaveGame.path = _old_path
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	MusicManager.clear_overrides()
	GameState.reset()


func _await_scene(path: String, frames: int = 600) -> Node:
	for i: int in frames:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _go(path: String, stage: StringName = &"", spawn: StringName = &"") -> void:
	GameState.set_flag(PrologueScene.STAGE_FLAG, String(stage))
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	await _await_scene(path)


func _playing_render() -> String:
	for player: AudioStreamPlayer in MusicManager.get_players():
		if player.playing and player.stream != null:
			return player.stream.resource_path
	return ""


func test_before_eleven_audio_first_b_is_kept() -> void:
	var cue: MusicCue = MusicManager.manifest.get_cue(&"before_eleven")
	var master: AudioStreamOggVorbis = load(cue.path) as AudioStreamOggVorbis
	assert_almost_eq(master.get_length(), 3637895.0 / 48000.0, 0.01, "the 24-bar recording")
	assert_true(master.loop, "still loops")
	assert_almost_eq(master.loop_offset, 0.0, 0.001, "loop from sample zero")


func test_title_plays_james_mix_unless_another_render_is_set() -> void:
	var cue: MusicCue = MusicManager.manifest.get_cue(&"before_eleven_refinement")
	assert_true(MusicManager.config.title_render.is_empty(), "use the cue's own master")
	assert_almost_eq(MusicManager.config.title_volume_db, -3.4, 0.001, "approved title trim")
	assert_eq(MusicManager.get_render_path(cue), cue.path)
	var master: AudioStreamOggVorbis = load(cue.path) as AudioStreamOggVorbis
	assert_almost_eq(master.get_length(), 5153684.0 / 48000.0, 0.01, "the 34-bar recording")
	assert_true(master.loop, "title loops")
	assert_almost_eq(master.loop_offset, 0.0, 0.001, "loop from sample zero")
	MusicManager.play_title()
	assert_eq(MusicManager.get_current_key(), &"before_eleven_refinement")
	assert_eq(_playing_render(), cue.path)
	# The one config line that swaps in another render.
	var derived: String = "res://assets/music/derived/17-Before-Eleven-drum-opening.ogg"
	MusicManager.stop(0.0)
	MusicManager.config.title_render = derived
	MusicManager.play_title()
	assert_eq(_playing_render(), derived)
	var other: MusicCue = MusicManager.manifest.get_cue(&"on_sight")
	assert_eq(MusicManager.get_render_path(other), other.path, "title only")
	MusicManager.config.title_render = ""


func test_house_cue_under_both_kitchen_endings_the_card_and_the_drive() -> void:
	for choice: String in ["stay", "follow"]:
		GameState.reset()
		MusicManager.stop(0.0)
		var cards: Array[StringName] = []
		var note := func(node: Node) -> void:
			if node.name == "ChapterCard":
				cards.append(MusicManager.get_current_key())
		tree.node_added.connect(note)
		await _go(PrologueScene.MALBA_HOUSE, &"2002", &"back_step")
		assert_eq(MusicManager.get_current_key(), HOUSE, "%s: under the kitchen" % choice)
		assert_eq(MusicManager.manifest.get_cue(HOUSE).id, 24)
		var walk: RefCounted = Walkthrough.new(tree)
		await walk.call(&"twelve_years_later", {"exit": choice, "leave": false})
		tree.node_added.disconnect(note)
		assert_eq(GameState.get_flag(&"pro_kitchen_choice"), choice)
		assert_eq(cards, [HOUSE] as Array[StringName], "%s: over the chapter card" % choice)
		assert_eq(MusicManager.get_current_key(), HOUSE, "%s: and after it" % choice)
		var bus: int = AudioServer.get_bus_index(&"Music")
		assert_eq(AudioServer.get_bus_effect_count(bus), 0, "Alex's stereo effects are gone")
		# Save, quit, Continue.
		var saved: Dictionary = SaveGame.snapshot(GameState, Vector2(400, 290), Vector2.LEFT)
		GameState.reset()
		MusicManager.stop(0.0)
		MusicManager.play_title()
		assert_true(SaveGame.restore(GameState, saved))
		tree.change_scene_to_file(GameState.level_path)
		await tree.process_frame
		await _await_scene(PrologueScene.MALBA_HOUSE)
		assert_eq(MusicManager.get_current_key(), HOUSE, "%s: after reload" % choice)
		# Out the back: no cut to silence; Whitestone crossfades from it.
		walk = Walkthrough.new(tree)
		await walk.call(&"settle")
		await walk.call(&"place", Walkthrough.MALBA_BACK_DOOR, Vector2.UP)
		assert_true(await walk.call(&"reach", TravelHome.SCENE), "the drive")
		assert_eq(MusicManager.get_current_key(), HOUSE, "%s: carries into the drive" % choice)
		await _await_scene(STREET, 1200)
		assert_eq(MusicManager.get_current_key(), &"150th_street", "%s: Whitestone" % choice)


func test_map_music_returns_cleanly_after_both_fights() -> void:
	for fight: Array in FIGHTS:
		GameState.reset()
		MusicManager.stop(0.0)
		MusicManager.clear_overrides()
		await _go(fight[0])
		assert_eq(MusicManager.get_current_key(), &"150th_street")
		GameState.set_location(fight[0], &"")
		GameState.start_encounter(load(fight[1]) as EncounterData, Vector2(400, 300), Vector2.DOWN)
		tree.change_scene_to_file(GameState.COMBAT_SCENE)
		var combat: CombatScene = await _await_scene(GameState.COMBAT_SCENE) as CombatScene
		assert_eq(MusicManager.get_current_key(), &"on_sight", "battle cue")
		combat.turn_delay = 0.0
		for foe: Combatant in combat.battle.enemies:
			foe.state.health = 1
		for i: int in 900:
			if combat.mode == CombatScene.Mode.ENDED:
				break
			if i % 4 == 0:
				Input.action_press(&"interact")
			elif i % 4 == 2:
				Input.action_release(&"interact")
			await tree.physics_frame
		Input.action_release(&"interact")
		assert_eq(combat.battle.outcome, Battle.Outcome.VICTORY)
		combat.confirm()
		await _await_scene(fight[0])
		assert_eq(MusicManager.get_current_key(), &"150th_street", "the map's cue is back")
		assert_eq(MusicManager.get_override_depth(), 0, "nothing left stacked")
		MusicManager.advance(3.0)
		assert_eq(MusicManager.get_busy_channel_count(), 1, "battle cue gone")
