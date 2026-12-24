extends TestCase
## Task 20: the one save slot. A full round trip, plus a missing, corrupt,
## truncated and wrong-version file.

const LEVEL: String = GameStateNode.FIRST_LEVEL
const ALEX: String = "res://data/characters/alex.tres"

var _old_path: String


func before_each() -> void:
	_old_path = SaveGame.path
	SaveGame.path = "user://test_save.json"
	SaveGame.delete()


func after_each() -> void:
	SaveGame.delete()
	DirAccess.remove_absolute(SaveGame.path + ".tmp")
	SaveGame.path = _old_path


func _state() -> GameStateNode:
	var state := GameStateNode.new()
	scratch.add_child(state)
	return state


## A state with something of everything in it.
func _played() -> GameStateNode:
	var state: GameStateNode = _state()
	state.money = 1234
	state.set_flag(&"met_counter_guy")
	state.set_flag(&"visits", 3)
	state.set_flag(&"pro_kitchen_choice", "stay")
	state.set_flag(&"ratio", 0.5)
	state.party.add_member(CharacterState.new(load(ALEX) as CharacterData))
	state.inventory.add(ItemCatalog.find(&"pizza_slice"), 2)
	state.inventory.add(ItemCatalog.find(&"spark_cola"))
	state.player.take_damage(25)
	state.player.spend_stamina(7)
	state.set_location(LEVEL, &"freddys_front")
	return state


func test_item_catalog_finds_every_kind() -> void:
	assert_true(ItemCatalog.find(&"pizza_slice") != null, "consumable")
	assert_true(ItemCatalog.find(&"secondhand_stereo") != null, "keepsake")
	assert_true(ItemCatalog.find(&"car_stereo") != null, "valuable")
	assert_true(ItemCatalog.find(&"no_such_thing") == null, "unknown id")
	var any_gear: EquipmentData = EquipmentCatalog.get_all()[0]
	assert_eq(ItemCatalog.find(any_gear.id), any_gear, "equipment too")


func test_round_trip_restores_everything() -> void:
	var before: GameStateNode = _played()
	var data: Dictionary = SaveGame.snapshot(before, Vector2(400, 2000), Vector2.LEFT)
	assert_true(SaveGame.write(data), "written")
	assert_true(SaveGame.exists(), "exists")
	var after: GameStateNode = _state()
	assert_true(SaveGame.restore(after, SaveGame.read()), "restored")
	assert_eq(after.money, 1234)
	assert_eq(after.get_flag(&"met_counter_guy"), true)
	assert_eq(after.get_flag(&"visits"), 3)
	assert_eq(typeof(after.get_flag(&"visits")), TYPE_INT, "ints stay ints")
	assert_eq(after.get_flag(&"pro_kitchen_choice"), "stay")
	assert_eq(after.get_flag(&"ratio"), 0.5)
	assert_eq(after.get_flags().size(), before.get_flags().size(), "no flag lost or invented")
	assert_eq(after.player.health, before.player.health)
	assert_eq(after.player.stamina, before.player.stamina)
	assert_eq(after.party.members.size(), 2, "Alex is back")
	assert_true(after.party.get_member(&"alex") != null, "Alex by id")
	assert_eq(after.inventory.get_count(ItemCatalog.find(&"pizza_slice")), 2)
	assert_eq(after.inventory.get_count(ItemCatalog.find(&"spark_cola")), 1)
	assert_eq(after.level_path, LEVEL)
	assert_eq(after.spawn, &"freddys_front")
	assert_true(after.has_return_point, "stands where they saved")
	assert_vec_almost_eq(after.return_position, Vector2(400, 2000))
	assert_vec_almost_eq(after.return_facing, Vector2.LEFT)


func test_round_trip_restores_worn_gear_and_health_with_it() -> void:
	var before: GameStateNode = _state()
	before.set_location(LEVEL, &"")
	var gear: EquipmentData
	for piece: EquipmentData in EquipmentCatalog.get_all():
		if before.player.why_cannot_wear(piece) == "" and not piece.unique and not piece.tags.has(&"mastery"):
			gear = piece
			break
	assert_true(gear != null, "some wearable piece exists")
	before.party.acquire(gear)
	assert_true(before.party.equip(before.player, gear), "worn")
	var worn_before: int = before.player.get_worn().size()
	var health_before: int = before.player.health
	var after: GameStateNode = _state()
	assert_true(SaveGame.restore(after, SaveGame.snapshot(before, Vector2.ZERO, Vector2.DOWN)), "restored")
	assert_eq(after.player.get_worn().size(), worn_before, "still wearing it")
	assert_true(after.player.find_slot(gear) >= 0, "the same piece")
	assert_eq(after.player.health, health_before)
	assert_true(after.inventory.get_count(gear) == before.inventory.get_count(gear), "bag matches")


func test_restore_replaces_what_was_there() -> void:
	var data: Dictionary = SaveGame.snapshot(_played(), Vector2.ZERO, Vector2.DOWN)
	var other: GameStateNode = _state()
	other.set_flag(&"left_over")
	other.money = 7
	other.inventory.add(ItemCatalog.find(&"sandwich"), 5)
	assert_true(SaveGame.restore(other, data))
	assert_true(not other.is_flag_set(&"left_over"), "old flags gone")
	assert_eq(other.money, 1234)
	assert_eq(other.inventory.get_count(ItemCatalog.find(&"sandwich")), 0, "old bag gone")


func test_missing_file_reads_as_no_save() -> void:
	assert_true(not SaveGame.exists())
	assert_true(SaveGame.read().is_empty())


func test_corrupt_files_read_as_no_save_and_never_crash() -> void:
	var good: String = JSON.stringify(SaveGame.snapshot(_played(), Vector2.ZERO, Vector2.DOWN))
	var bad: Array[String] = [
		"", "not json at all", "[1, 2, 3]", "{}", "null",
		good.substr(0, good.length() / 2),
		good.replace("\"version\":%d" % SaveGame.VERSION, "\"version\":99"),
		good.replace("\"members\"", "\"nobody\""),
		good.replace(LEVEL, "res://no/such/level.tscn"),
	]
	for text: String in bad:
		var file: FileAccess = FileAccess.open(SaveGame.path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		assert_true(SaveGame.read().is_empty(), "unusable: " + text.left(40))
		assert_true(not SaveGame.exists(), "no Continue for: " + text.left(40))


func test_restore_refuses_unusable_data_and_keeps_state() -> void:
	var state: GameStateNode = _played()
	assert_true(not SaveGame.restore(state, {}), "empty")
	assert_true(not SaveGame.restore(state, {"version": SaveGame.VERSION, "money": 5}), "missing parts")
	assert_eq(state.money, 1234, "untouched")
	assert_true(state.is_flag_set(&"met_counter_guy"), "untouched flags")


func test_unknown_items_in_a_save_are_skipped() -> void:
	var data: Dictionary = SaveGame.snapshot(_played(), Vector2.ZERO, Vector2.DOWN)
	(data["bag"] as Dictionary)["removed_in_a_later_version"] = 3
	var after: GameStateNode = _state()
	assert_true(SaveGame.restore(after, data), "still loads")
	assert_eq(after.inventory.get_count(ItemCatalog.find(&"pizza_slice")), 2)


func test_second_save_replaces_the_first() -> void:
	var state: GameStateNode = _played()
	assert_true(SaveGame.write(SaveGame.snapshot(state, Vector2.ZERO, Vector2.DOWN)))
	state.money = 99
	assert_true(SaveGame.write(SaveGame.snapshot(state, Vector2.ZERO, Vector2.DOWN)))
	assert_eq(int(SaveGame.read()["money"]), 99)
	assert_true(not FileAccess.file_exists(SaveGame.path + ".tmp"), "no temp file left")


func test_item_menu_saves_where_the_player_stands() -> void:
	GameState.reset()
	GameState.set_location(LEVEL, &"")
	GameState.money = 555
	var player: Player = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate()
	scratch.add_child(player)
	player.global_position = Vector2(300, 1900)
	player.facing = Vector2.UP
	var menu := ItemMenu.new()
	menu.player = player
	scratch.add_child(menu)
	menu.open()
	var row: int = Array(menu.get_options()).find("Save game")
	assert_true(row >= 0, "a Save game row")
	menu._on_pick(row)
	assert_eq(menu.get_message(), "Game saved.")
	var data: Dictionary = SaveGame.read()
	assert_eq(int(data["money"]), 555)
	assert_eq(float((data["location"] as Dictionary)["x"]), 300.0)
	assert_eq(float((data["location"] as Dictionary)["facing_y"]), -1.0)
	GameState.reset()


func test_item_menu_refuses_to_save_during_a_fight() -> void:
	GameState.reset()
	GameState.set_location(LEVEL, &"")
	GameState.encounter = EncounterData.new()
	var player: Player = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate()
	scratch.add_child(player)
	var menu := ItemMenu.new()
	menu.player = player
	scratch.add_child(menu)
	menu.open()
	assert_true(not menu.save_game(), "refused")
	assert_eq(menu.get_message(), "Can't save here.")
	assert_true(not SaveGame.exists(), "nothing written")
	GameState.reset()
