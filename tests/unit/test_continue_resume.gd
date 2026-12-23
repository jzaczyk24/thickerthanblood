extends TestCase
## Continue and fight returns (polish sprint): the street's music under rooms
## with none of their own, the Continue cue, no "new visit" effects on resume,
## a save write that never drops the old save, hidden people who can't be
## talked to, and a truck driver who waits for the lines to be read.

const STOREFRONT: String = "res://src/levels/queens/jamaica_storefront.tscn"
const BODEGA: String = "res://src/levels/bodega/bodega.tscn"
const VENUE: String = "res://src/levels/queens/underground_venue.tscn"
const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const TITLE: String = "res://src/ui/title_screen.tscn"

var _old_save_path: String
var _old_rename: Callable


func before_each() -> void:
	_old_save_path = SaveGame.path
	_old_rename = SaveGame.rename
	SaveGame.path = "user://test_continue_resume.json"
	SaveGame.delete()
	GameState.reset()
	MusicManager.stop(0.0)
	MusicManager.clear_overrides()


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	MusicManager.clear_overrides()
	SaveGame.delete()
	SaveGame.path = _old_save_path
	SaveGame.rename = _old_rename
	GameState.encounter = null
	GameState.reset()


func _await_scene(path: String) -> Node:
	for i: int in 180:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path \
				and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _go(path: String) -> Level:
	tree.change_scene_to_file(path)
	return await _await_scene(path) as Level


## As Continue or a lost-and-retried fight leaves the state.
func _resume_at(path: String) -> void:
	GameState.set_location(path, &"")
	GameState.return_position = Vector2(160, 160)
	GameState.has_return_point = true


# ---- music on Continue ----------------------------------------------------------


func _continue_into(path: String) -> void:
	GameState.set_location(path, &"")
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, Vector2(160, 160), Vector2.DOWN)))
	GameState.reset()
	tree.change_scene_to_file(TITLE)
	var title: TitleScreen = await _await_scene(TITLE) as TitleScreen
	title.choose(0)
	assert_eq(MusicManager.get_current_key(), MusicManager.config.continue_cue, "Continue cue")
	await _await_scene(path)


func _held_key() -> StringName:
	return MusicManager.get_held_cue().key if MusicManager.get_held_cue() != null else &""


func test_continue_in_a_shop_queues_the_street_after_the_confirmation() -> void:
	await _continue_into(BODEGA)
	assert_eq(MusicManager.get_current_key(), MusicManager.config.continue_cue)
	assert_eq(_held_key(), &"150th_street", "the street's, not the title")


func test_continue_in_a_venue_without_music_takes_the_street_it_was_driven_from() -> void:
	await _continue_into(VENUE)
	assert_eq(_held_key(), &"150th_street")


func test_title_music_never_stays_on_in_a_room() -> void:
	MusicManager.play_title()
	GameState.set_location(BODEGA, &"")
	await _go(BODEGA)
	assert_eq(MusicManager.get_current_key(), &"150th_street")


func test_fight_during_the_continue_cue_comes_back_to_the_street() -> void:
	MusicManager.play_confirmation(MusicManager.config.continue_cue)
	MusicManager.play_area(&"150th_street")
	MusicManager.enter_battle()
	MusicManager.end_battle(true)
	assert_eq(MusicManager.get_current_key(), &"150th_street")


# ---- save writing -----------------------------------------------------------------


func _write_money(money: int) -> bool:
	GameState.money = money
	GameState.set_location(STREET, &"")
	return SaveGame.write(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN))


func test_a_failed_rename_keeps_the_old_save() -> void:
	assert_true(_write_money(100))
	SaveGame.rename = func(_from: String, _to: String) -> Error: return FAILED
	assert_true(not _write_money(200))
	assert_eq(int(SaveGame.read().get("money", -1)), 100)


func test_where_rename_will_not_overwrite_the_save_is_still_replaced() -> void:
	assert_true(_write_money(100))
	SaveGame.rename = func(from: String, to: String) -> Error:
		if FileAccess.file_exists(to):
			return ERR_ALREADY_EXISTS
		return DirAccess.rename_absolute(from, to)
	assert_true(_write_money(200))
	assert_eq(int(SaveGame.read().get("money", -1)), 200)
	assert_true(not FileAccess.file_exists(SaveGame.path + ".bak"))


func test_a_save_caught_between_remove_and_move_is_still_read() -> void:
	assert_true(_write_money(100))
	assert_eq(DirAccess.rename_absolute(SaveGame.path, SaveGame.path + ".tmp"), OK)
	assert_eq(int(SaveGame.read().get("money", -1)), 100)
	SaveGame.delete()
	assert_true(not SaveGame.exists(), "delete takes the temporary file too")


# ---- resuming is not a visit ------------------------------------------------------


func _stock_is_in() -> void:
	Quests.advance(QuestEvents.PAID_IN_FULL, 3)
	GameState.set_flag(QuestEvents.OVERNIGHT)


func test_resuming_in_the_storefront_is_not_the_next_morning() -> void:
	_stock_is_in()
	_resume_at(STOREFRONT)
	await _go(STOREFRONT)
	assert_eq(Quests.stage(QuestEvents.PAID_IN_FULL), 3)
	assert_true(GameState.is_flag_set(QuestEvents.OVERNIGHT))


func test_resuming_on_150th_street_is_not_a_visit_to_the_stop() -> void:
	GameState.set_flag(Q14Stop.MET)
	_resume_at(STREET)
	await _go(STREET)
	assert_eq(int(GameState.get_flag(Q14Stop.VISITS, 0)), 0, "resumed")
	tree.current_scene.free()
	tree.current_scene = null
	GameState.set_location(STREET, &"")
	await _go(STREET)
	assert_eq(int(GameState.get_flag(Q14Stop.VISITS, 0)), 1, "a real visit")


# ---- hidden people ----------------------------------------------------------------


func test_a_hidden_npc_is_off_the_interact_layer() -> void:
	var npc: Npc = (load("res://src/actors/npc/npc.tscn") as PackedScene).instantiate()
	npc.visible = false
	scratch.add_child(npc)
	var talk: Interactable = npc.get_node(^"%Interactable")
	assert_eq(talk.collision_layer, 0, "hidden from the start")
	npc.set_present(true)
	assert_eq(talk.collision_layer, Interactable.LAYER_BIT)
	npc.set_present(false)
	assert_eq(talk.collision_layer, 0)
	npc.visible = true
	assert_eq(talk.collision_layer, Interactable.LAYER_BIT)
	scratch.visible = false
	assert_eq(talk.collision_layer, 0, "a hidden parent hides them too")
	scratch.visible = true


# ---- the driver -------------------------------------------------------------------


func test_the_driver_waits_for_the_lines_to_be_read() -> void:
	GameState.set_location(STREET, &"")
	var level: Level = await _go(STREET)
	var box: LootContainer = (load("res://src/world/props/loot_container.tscn") as PackedScene).instantiate()
	box.loot_id = &"test_resume_truck"
	box.contents = [load("res://data/items/blue_paper_coffee.tres") as ItemData] as Array[ItemData]
	box.present_override = [&"sergio"]
	box.is_truck = true
	box.confrontation = load("res://data/encounters/pizzeria_street.tres")
	box.confrontation_chance = 100
	level.add_child(box)
	box.interact()
	assert_true(level.dialogue_box.is_open(), "the lines are up")
	await physics_frames(5)
	assert_true(tree.current_scene == level, "still on the street")
	assert_true(GameState.encounter == null, "no fight yet")
	var talk: DialogueBox = level.dialogue_box
	for i: int in 60:
		if not is_instance_valid(talk) or not talk.is_open():
			break
		Input.action_press(&"interact")
		await physics_frames(2)
		Input.action_release(&"interact")
		await physics_frames(2)
	assert_true(GameState.encounter != null, "then the fight")
	await _await_scene(GameState.COMBAT_SCENE)
