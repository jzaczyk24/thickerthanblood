extends TestCase
## ADR 0044: an existing save is never silently discarded, and everything a
## playthrough holds survives the trip through the file.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const TITLE: String = "res://src/ui/title_screen.tscn"
const HOODS: String = "res://data/neighborhoods/"
const QUEST_ITEMS: Array[String] = ["can_of_tuna", "darius_stock", "missing_delivery"]
const FIGHT: String = "res://data/encounters/pizzeria_street.tres"

var _old_path: String
var _old_rename: Callable


func before_each() -> void:
	_old_path = SaveGame.path
	_old_rename = SaveGame.rename
	SaveGame.path = "user://test_save_hardening.json"
	_wipe()
	GameState.reset()


func after_each() -> void:
	_wipe()
	SaveGame.path = _old_path
	SaveGame.rename = _old_rename
	GameState.reset()


func _wipe() -> void:
	SaveGame.delete()
	for i: int in range(1, 10):
		DirAccess.remove_absolute(_kept(i))


func _kept(number: int) -> String:
	return "%s.unreadable-%d" % [SaveGame.path, number]


func _put(file_path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _text(file_path: String) -> String:
	return FileAccess.get_file_as_string(file_path)


func _write(money: int) -> bool:
	GameState.money = money
	if GameState.level_path.is_empty():
		GameState.set_location(STREET, &"")
	return SaveGame.write(SaveGame.snapshot(GameState, Vector2(10, 20), Vector2.LEFT))


func _money() -> int:
	return int(SaveGame.read().get("money", -1))


## Writes the live game, forgets it, and loads it back from the file.
func _round_trip() -> void:
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, Vector2(10, 20), Vector2.LEFT)))
	GameState.reset()
	assert_true(SaveGame.restore(GameState, SaveGame.read()))


# ---- round trips ------------------------------------------------------------------


func test_every_neighborhood_map_and_interior_comes_back() -> void:
	var scenes: Array[String] = []
	for file: String in DirAccess.get_files_at(HOODS):
		if not file.ends_with(".tres"):
			continue
		var hood: Neighborhood = load(HOODS + file) as Neighborhood
		for map: Dictionary in hood.maps.values():
			scenes.append(String(map["scene"]))
		for place: Dictionary in hood.places:
			if String(place.get("interior", "")) != "":
				scenes.append(String(place["interior"]))
	assert_true(scenes.size() > 13, "Queens, not only Whitestone")
	for scene: String in scenes:
		GameState.set_location(scene, &"arrival")
		_round_trip()
		assert_eq(GameState.level_path, scene)
		assert_eq(GameState.spawn, &"arrival")
		assert_true(GameState.has_return_point)
		assert_vec_almost_eq(GameState.return_position, Vector2(10, 20), 0.01)


func test_a_playthrough_comes_back_whole() -> void:
	GameState.set_location(STREET, &"")
	GameState.join_party(&"alex")
	GameState.ensure_starting_outfits()
	GameState.player.gain_xp(500)
	var xp: int = GameState.player.xp
	var level: int = GameState.player.get_level()
	var worn: Dictionary = GameState.party.save_equipment()
	for id: String in QUEST_ITEMS:
		GameState.inventory.add(load("res://data/items/quest/%s.tres" % id) as ItemData)
	var fight: EncounterData = load(FIGHT) as EncounterData
	GameState.set_flag(fight.get_won_flag())
	GameState.set_flag(Quests.stage_flag(&"lawn_chair_summit"), 2)
	GameState.set_flag(&"pro_kitchen_choice", "stay")
	var members: int = GameState.party.members.size()
	_round_trip()
	assert_eq(GameState.party.members.size(), members)
	assert_true(GameState.party.get_member(&"alex") != null)
	assert_eq(GameState.player.xp, xp)
	assert_eq(GameState.player.get_level(), level)
	assert_eq(GameState.party.save_equipment(), worn)
	for id: String in QUEST_ITEMS:
		assert_true(GameState.inventory.has(ItemCatalog.find(StringName(id))), id)
	assert_true(GameState.is_flag_set(fight.get_won_flag()), "won fight")
	assert_eq(Quests.stage(&"lawn_chair_summit"), 2)
	assert_true(not Quests.is_done(&"lawn_chair_summit"), "still mid-story")
	assert_eq(String(GameState.get_flag(&"pro_kitchen_choice")), "stay")


# ---- backup and interrupted writes ------------------------------------------------


func test_each_write_keeps_the_save_before_it() -> void:
	assert_true(_write(100))
	assert_true(_write(200))
	assert_true(_write(300))
	assert_eq(_money(), 300)
	assert_eq(int((JSON.parse_string(_text(SaveGame.path + ".prev")) as Dictionary)["money"]), 200)


func test_a_corrupt_save_falls_back_to_the_backup_and_is_kept() -> void:
	assert_true(_write(100))
	assert_true(_write(200))
	_put(SaveGame.path, "garbage")
	assert_eq(_money(), 100)
	assert_true(SaveGame.exists(), "Continue is offered")
	assert_true(_write(300))
	assert_eq(_money(), 300)
	assert_eq(_text(_kept(1)), "garbage")


func test_an_earlier_kept_file_is_never_overwritten() -> void:
	for text: String in ["first", "second", "second"]:
		_put(SaveGame.path, text)
		assert_true(_write(1))
	assert_eq(_text(_kept(1)), "first")
	assert_eq(_text(_kept(2)), "second")
	assert_true(not FileAccess.file_exists(_kept(3)), "no identical copies")


func test_a_failed_rename_loses_nothing() -> void:
	assert_true(_write(100))
	assert_true(_write(200))
	SaveGame.rename = func(_from: String, _to: String) -> Error: return FAILED
	assert_true(not _write(300))
	assert_eq(_money(), 200)


func test_a_truncated_temporary_file_is_passed_over() -> void:
	assert_true(_write(100))
	_put(SaveGame.path + ".tmp", "{\"version\":2,\"mon")
	assert_eq(_money(), 100)
	DirAccess.rename_absolute(SaveGame.path, SaveGame.path + ".prev")
	assert_eq(_money(), 100, "the backup, past the bad temporary file")


func test_a_finished_temporary_file_is_not_lost_when_the_next_write_fails() -> void:
	assert_true(_write(100))
	DirAccess.rename_absolute(SaveGame.path, SaveGame.path + ".tmp")
	SaveGame.rename = func(_from: String, _to: String) -> Error: return FAILED
	assert_true(not _write(200))
	assert_eq(int((JSON.parse_string(_text(SaveGame.path + ".prev")) as Dictionary)["money"]), 100)


# ---- newer versions and missing levels --------------------------------------------


func _newer() -> String:
	assert_true(_write(100))
	assert_true(_write(200))
	var newer: String = _text(SaveGame.path).replace("\"version\":%d" % SaveGame.VERSION, "\"version\":99")
	_put(SaveGame.path, newer)
	return newer


func test_a_newer_save_is_not_loaded_and_is_kept() -> void:
	var newer: String = _newer()
	assert_true(SaveGame.read().is_empty(), "not even the older backup")
	assert_true(SaveGame.has_unreadable())
	assert_true(_write(300))
	assert_eq(_money(), 300)
	assert_eq(_text(_kept(1)), newer)


func test_the_title_screen_says_when_the_save_cannot_be_read() -> void:
	_newer()
	var title: TitleScreen = (load(TITLE) as PackedScene).instantiate()
	scratch.add_child(title)
	assert_eq(title._options[0], "NEW GAME")
	assert_true(title._save_unreadable)
	_wipe()
	var clean: TitleScreen = (load(TITLE) as PackedScene).instantiate()
	scratch.add_child(clean)
	assert_true(not clean._save_unreadable, "no save, no note")


func test_a_missing_level_keeps_progress_and_arrives_in_whitestone() -> void:
	GameState.set_location("res://no/such/level.tscn", &"gone")
	GameState.join_party(&"alex")
	GameState.set_flag(&"met_counter_guy")
	GameState.money = 777
	_round_trip()
	assert_eq(GameState.level_path, STREET)
	assert_eq(GameState.spawn, &"arrival")
	assert_true(not GameState.has_return_point, "the old position is dropped")
	assert_eq(GameState.money, 777)
	assert_true(GameState.is_flag_set(&"met_counter_guy"))
	assert_true(GameState.party.get_member(&"alex") != null)
