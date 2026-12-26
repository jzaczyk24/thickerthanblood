extends TestCase
## The development tools menu (docs/DEV_TOOLS.md).

const Tools: GDScript = preload("res://src/debug/dev_tools.gd")
const LEVEL: String = "res://src/levels/pizzeria/pizzeria.tscn"
const SAVE: String = "user://test_dev_tools.json"

var _real_save: String
var _level: Level


func before_each() -> void:
	GameState.reset()
	_real_save = SaveGame.path
	SaveGame.path = SAVE
	SaveGame.delete()


func after_each() -> void:
	if _level != null:
		_level.queue_free()
		_level = null
		await physics_frames(2)
	tree.paused = false
	Level.dev_tools_allowed = OS.is_debug_build
	load("res://src/debug/dev_menu.gd").set(&"show_collision", false)
	Quests.exclude_extra_dirs()
	WorldEvents.requested_fight = null
	SaveGame.delete()
	SaveGame.path = _real_save
	GameState.reset()


func _open_level() -> Node:
	_level = (load(LEVEL) as PackedScene).instantiate() as Level
	tree.root.add_child(_level)
	await physics_frames(5)
	return _level.get_node_or_null(^"DevMenu")


func _press(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(2)


func _key_f2(menu: Node) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_F2
	event.pressed = true
	menu.call(&"_input", event)


func _stick(menu: Node, button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	menu.call(&"_input", event)


func test_release_builds_get_nothing() -> void:
	Level.dev_tools_allowed = func() -> bool: return false
	var menu: Node = await _open_level()
	assert_true(menu == null, "no menu")
	assert_true(_level.get_node_or_null(^"DevCollisionView") == null, "no overlay")
	assert_true(not Tools.add_member(&"alex"), "actions refuse")
	assert_true(not Tools.toggle_flag(&"x"), "flags refuse")
	assert_true(not Tools.save_now(Vector2.ZERO, Vector2.DOWN), "no save")
	assert_true(not Tools.set_destination(LEVEL, &""), "no teleport")


func test_f2_opens_pauses_and_cancel_goes_back_then_closes() -> void:
	var menu: ListMenu = await _open_level()
	_key_f2(menu)
	await physics_frames(2)
	assert_true(menu.is_open() and tree.paused and not _level.player.controls_enabled, "open and paused")
	await _press(&"interact")
	assert_eq(menu.call(&"get_page"), &"teleport")
	await _press(&"cancel")
	assert_eq(menu.call(&"get_page"), &"root")
	await _press(&"cancel")
	await physics_frames(3)
	assert_true(not menu.is_open() and not tree.paused and _level.player.controls_enabled, "closed")
	assert_true(not (_level.get_node(^"PauseMenu") as PauseMenu).is_open(), "nothing else opened")


func test_pad_chord_needs_both_sticks_held() -> void:
	var menu: ListMenu = await _open_level()
	_stick(menu, JOY_BUTTON_LEFT_STICK, true)
	await tree.create_timer(0.8).timeout
	assert_true(not menu.is_open(), "one stick is not enough")
	_stick(menu, JOY_BUTTON_RIGHT_STICK, true)
	await physics_frames(2)
	assert_true(not menu.is_open(), "not on a tap")
	await tree.create_timer(0.9).timeout
	assert_true(menu.is_open(), "held")


func test_every_page_builds() -> void:
	var menu: ListMenu = await _open_level()
	Tools.load_dev_stories()
	GameState.set_flag(&"a_flag")
	_key_f2(menu)
	for page: Array in [[&"teleport"], [&"flags"], [&"flag", &"a_flag"], [&"stories"], [&"story", &"dev_errand"],
			[&"party"], [&"member", &"player"], [&"inventory"], [&"bag"], [&"items"], [&"equipment"],
			[&"encounters"], [&"save"], [&"confirm_save"]]:
		menu.call(&"_push", page[0], page[1] if page.size() > 1 else null)
		assert_true(menu.get_options().size() > 0, String(page[0]))


func test_teleport_targets_exist_and_have_spawns() -> void:
	var places: Array[Dictionary] = Tools.destinations()
	assert_true(places.size() > 15, "arrivals and maps")
	for place: Dictionary in places:
		assert_true(ResourceLoader.exists(place["scene"]), place["label"])
	assert_true(Tools.set_destination(places.back()["scene"], &""))
	assert_eq(GameState.level_path, places.back()["scene"])
	assert_true(GameState.spawn != &"", "first spawn found")


func test_flags() -> void:
	GameState.set_flag(&"n", 2)
	Tools.step_flag(&"n", 1)
	assert_eq(GameState.get_flag(&"n"), 3)
	Tools.toggle_flag(&"n")
	assert_true(not GameState.is_flag_set(&"n"))
	assert_true(Tools.flag_names().has(&"n"))
	Tools.clear_flag(&"n")
	assert_true(not Tools.flag_names().has(&"n"))
	GameState.set_flag(&"word", "home")
	Tools.toggle_flag(&"word")
	assert_true(not GameState.is_flag_set(&"word"))


func test_side_story_stages_reset_and_complete() -> void:
	Tools.load_dev_stories()
	Tools.step_stage(&"dev_errand", 1)
	Tools.step_stage(&"dev_errand", 1)
	Tools.step_stage(&"dev_errand", 1)
	assert_eq(Tools.story_state(&"dev_errand"), "stage 2/2")
	Tools.step_stage(&"dev_errand", -1)
	assert_eq(Quests.stage(&"dev_errand"), 1)
	assert_true(not Tools.complete_story(&"dev_errand").is_empty())
	assert_eq(Tools.story_state(&"dev_errand"), "done")
	GameState.set_flag(&"looted_gift_blue_paper_coffee")
	GameState.set_flag(&"encounter_ai_tier_1_won")
	Tools.reset_story(&"dev_errand")
	Tools.reset_story(&"dev_scrap")
	assert_eq(Quests.stage(&"dev_errand"), 0)
	assert_true(not GameState.is_flag_set(&"looted_gift_blue_paper_coffee"), "can be given again")
	assert_true(not GameState.is_flag_set(&"encounter_ai_tier_1_won"), "can be fought again")


func test_dev_dialogue_plays_and_runs_its_events() -> void:
	var menu: ListMenu = await _open_level()
	Tools.load_dev_stories()
	_key_f2(menu)
	menu.call(&"play_dialogue", &"dev_errand")
	await physics_frames(5)
	assert_true(_level.dialogue_box.is_open(), "talking")
	for i: int in 40:
		if not _level.dialogue_box.is_open():
			break
		await _press(&"interact")
	assert_eq(Quests.stage(&"dev_errand"), 1, "the script started it")


func test_party() -> void:
	assert_true(Tools.add_member(&"alex"))
	var alex: CharacterState = GameState.party.get_member(&"alex")
	assert_true(not Tools.absent_members().has(&"alex"))
	Tools.set_level(alex, 4)
	assert_eq(alex.get_level(), 4)
	Tools.set_level(alex, 2)
	assert_eq(alex.get_level(), 2)
	Tools.knock_out(alex)
	assert_true(alex.is_defeated())
	Tools.full_heal(alex)
	assert_eq(alex.health, alex.get_max_health())


func test_inventory() -> void:
	var item: ItemData = Tools.all_items()[0]
	var before: int = GameState.inventory.get_count(item)
	assert_true(Tools.add_item(item))
	assert_eq(GameState.inventory.get_count(item), before + 1)
	assert_true(Tools.remove_item(item))
	assert_eq(GameState.inventory.get_count(item), before)


func test_encounters_include_dev_and_start() -> void:
	var paths: Array[String] = Tools.encounter_paths()
	for wanted: String in ["res://data/encounters/dev/ai_tier_1.tres", "res://data/encounters/gantry/volkov.tres",
			"res://data/encounters/pizzeria_street.tres"]:
		assert_true(paths.has(wanted), wanted)
	assert_true(Tools.start_encounter(paths[0], Vector2(10, 20), Vector2.LEFT))
	assert_true(GameState.encounter != null and GameState.has_return_point)
	assert_eq(GameState.return_position, Vector2(10, 20))


func test_collision_overlay_toggles() -> void:
	var menu: Node = await _open_level()
	menu.call(&"toggle_collision")
	await physics_frames(3)
	assert_true(_level.get_node_or_null(^"DevCollisionView") != null)
	menu.call(&"toggle_collision")
	await physics_frames(3)
	assert_true(_level.get_node_or_null(^"DevCollisionView") == null)


func test_save_summary_and_save_now() -> void:
	assert_eq(Array(Tools.save_summary()), ["No readable save."])
	GameState.set_location(LEVEL, &"")
	GameState.set_flag(&"one")
	assert_true(Tools.save_now(Vector2(32, 64), Vector2.DOWN))
	var text: String = "\n".join(Tools.save_summary())
	for wanted: String in ["Version 2", "Location pizzeria", "player L1", "Flags: 1"]:
		assert_true(wanted in text, "%s in %s" % [wanted, text])
