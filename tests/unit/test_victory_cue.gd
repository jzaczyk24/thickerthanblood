extends TestCase
## Playtest 06: an ordinary win plays its opening phrase once while Results is
## open, then a quiet loop, and leaving brings the field music back where it was.

const STREET: EncounterData = preload("res://data/encounters/pizzeria_street.tres")
const WIN: StringName = &"paid"
const BED: StringName = &"count_up"
const FIELD: StringName = &"150th_street"

var _old_config: MusicConfig
var _old_path: String
var _started: Array[StringName] = []


func before_each() -> void:
	GameState.reset()
	GameState.set_location(GameStateNode.FIRST_LEVEL, &"")
	_old_path = SaveGame.path
	SaveGame.path = "user://test_victory_cue.json"
	SaveGame.delete()
	_old_config = MusicManager.config
	MusicManager.config = _old_config.duplicate()
	MusicManager.set_process(false)
	MusicManager.stop(0.0)
	MusicManager.play(FIELD, 0.0, 0.0, 12.0)
	_started.clear()
	MusicManager.cue_started.connect(_on_cue)


func after_each() -> void:
	MusicManager.cue_started.disconnect(_on_cue)
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.config = _old_config
	MusicManager.clear_overrides()
	MusicManager.stop(0.0)
	MusicManager.set_process(true)
	SaveGame.delete()
	SaveGame.path = _old_path
	GameState.reset()


func _on_cue(key: StringName) -> void:
	_started.append(key)


func _wins() -> int:
	return _started.count(MusicManager.config.victory_cue)


func _fight() -> CombatScene:
	var fight: EncounterData = STREET.duplicate()
	fight.id = &"victory_cue_test"
	GameState.set_flag(&"sub_pizzeria_met")
	GameState.clear_flag(fight.get_won_flag())
	GameState.start_encounter(fight, Vector2.ZERO, Vector2.DOWN)
	tree.change_scene_to_file(GameState.COMBAT_SCENE)
	for i: int in 60:
		await tree.process_frame
		if tree.current_scene is CombatScene and tree.current_scene.is_node_ready():
			break
	var combat: CombatScene = tree.current_scene as CombatScene
	combat.turn_delay = 0.0
	for i: int in 240:
		combat.fast_forward()
		if combat.mode == CombatScene.Mode.COMMAND:
			break
		await tree.process_frame
	return combat


func _finish(combat: CombatScene, won: bool) -> void:
	for fighter: Combatant in (combat.battle.enemies if won else combat.battle.party):
		fighter.state.take_damage(fighter.state.health)
	combat.battle._check_end()
	for i: int in 240:
		if combat.mode == CombatScene.Mode.ENDED:
			return
		await tree.process_frame
	fail("never ended")


func _leave(combat: CombatScene) -> void:
	combat.confirm()
	combat.confirm()
	for i: int in 90:
		await tree.process_frame
		if tree.current_scene != null and tree.current_scene != combat and tree.current_scene.is_node_ready():
			return
	fail("never left")


func test_a_missing_cue_is_skipped() -> void:
	MusicManager.config.victory_cue = &"never_composed"
	var combat: CombatScene = await _fight()
	await _finish(combat, true)
	assert_eq(MusicManager.get_current_key(), MusicManager.config.battle_cue, "battle music carries on")
	await _leave(combat)
	assert_eq(MusicManager.get_current_key(), FIELD)


func test_a_win_plays_it_once_then_the_bed_and_confirm_restores_the_field_position() -> void:
	var combat: CombatScene = await _fight()
	var saved: MusicCue = MusicManager.get_saved_cue()
	assert_eq(saved.key, FIELD)
	await _finish(combat, true)
	assert_eq([MusicManager.get_current_key(), _wins()], [WIN, 1])
	assert_eq(MusicManager.get_override_depth(), 1, "the field stays saved")
	assert_eq(MusicManager.get_current_cue().get_length(), 5.0)
	MusicManager.advance(4.9)
	assert_eq(MusicManager.get_current_key(), WIN, "the phrase plays out")
	MusicManager.advance(0.2)
	assert_eq([MusicManager.get_current_key(), _wins(), _started.count(BED)], [BED, 1, 1])
	for i: int in 12:
		MusicManager.advance(10.0)
	await physics_frames(10)
	assert_eq([MusicManager.get_current_key(), _wins(), _started.count(BED)], [BED, 1, 1], "a long idle: still looping, not restarted")
	await _leave(combat)
	assert_eq([MusicManager.get_current_key(), MusicManager.get_override_depth(), _wins()], [FIELD, 0, 1])
	assert_true(MusicManager.get_position() >= 11.9, "from where it was: %f" % MusicManager.get_position())


func test_rapid_confirm_skips_at_once() -> void:
	var combat: CombatScene = await _fight()
	await _finish(combat, true)
	await _leave(combat)
	assert_eq(MusicManager.get_current_key(), FIELD)
	MusicManager.advance(15.0)
	assert_eq([MusicManager.get_current_key(), _started.count(BED)], [FIELD, 0], "the bed never comes in late")


func test_repeated_wins_play_it_once_each() -> void:
	for n: int in [1, 2, 3]:
		var combat: CombatScene = await _fight()
		await _finish(combat, true)
		assert_eq(_wins(), n)
		await _leave(combat)
		assert_eq([MusicManager.get_current_key(), MusicManager.get_override_depth()], [FIELD, 0])


func test_a_loss_and_an_escape_never_play_it() -> void:
	var combat: CombatScene = await _fight()
	await _finish(combat, false)
	assert_eq(_wins(), 0)
	await _leave(combat)
	assert_eq(MusicManager.get_current_key(), MusicManager.config.game_over_cue)
	MusicManager.stop(0.0)
	MusicManager.play(FIELD, 0.0)
	combat = await _fight()
	combat.battle._end(Battle.Outcome.ESCAPED)
	for i: int in 240:
		if combat.mode == CombatScene.Mode.ENDED:
			break
		await tree.process_frame
	assert_eq(_wins(), 0)
	await _leave(combat)
	assert_eq(MusicManager.get_current_key(), FIELD)


func test_the_final_battle_keeps_its_own_ending() -> void:
	var combat: CombatScene = await _fight()
	combat.keep_music_on_victory = true
	await _finish(combat, true)
	assert_eq(_wins(), 0)
