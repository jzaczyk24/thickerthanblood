extends TestCase
## Playtest 03, item 5: the title's alternate opening, the Malba house cue under
## the 2002 kitchen, and the map's music coming back after both fights.

const Walkthrough := preload("res://tests/support/prologue_walkthrough.gd")
const HOUSE: StringName = &"under_my_roof"
const STREET: String = GameStateNode.FIRST_LEVEL
const ROAD: String = "res://src/levels/whitestone/12th_road.tscn"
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


func test_title_plays_the_drum_opening_and_can_be_reverted() -> void:
	var cue: MusicCue = MusicManager.manifest.get_cue(&"before_eleven")
	var render: String = MusicManager.config.title_render
	var stream: AudioStreamOggVorbis = load(render) as AudioStreamOggVorbis
	var master: AudioStreamOggVorbis = load(cue.path) as AudioStreamOggVorbis
	assert_true(stream.loop and stream.loop_offset == 0.0, "loops from the top")
	assert_almost_eq(stream.get_length(), master.get_length(), 0.01, "the master's length")
	assert_eq(MusicManager.get_render_path(cue), render)
	MusicManager.play_title()
	assert_eq(MusicManager.get_current_key(), &"before_eleven", "still the title cue")
	assert_eq(_playing_render(), render)
	# The one config line that reverts it.
	MusicManager.stop(0.0)
	MusicManager.config.title_render = ""
	MusicManager.play_title()
	assert_eq(_playing_render(), cue.path, "James's opening")
	MusicManager.config.title_render = render
	var other: MusicCue = MusicManager.manifest.get_cue(&"on_sight")
	assert_eq(MusicManager.get_render_path(other), other.path, "title only")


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
		assert_eq(MusicManager.manifest.get_cue(HOUSE).id, 6)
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
		await walk.call(&"place", Vector2(118, 264), Vector2.UP)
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
