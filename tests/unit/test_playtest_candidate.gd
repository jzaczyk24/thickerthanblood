extends TestCase
## The friends-and-family playtest build: the brothers' starting clothes,
## the kitchen New Game starts in, and what an exported build leaves closed.

const KITCHEN: String = "res://src/levels/prologue/morales_house.tscn"


func before_each() -> void:
	GameState.reset()
	SaveGame.path = "user://test_candidate_save.json"


func after_each() -> void:
	Engine.time_scale = 1.0
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	SaveGame.delete()
	SaveGame.path = "user://save.json"
	WhitestoneStreet.queens_open = true
	GameState.reset()


func _open(path: String) -> Node:
	GameState.set_location(path, &"")
	tree.change_scene_to_file(path)
	for i: int in 10:
		await tree.physics_frame
	return tree.current_scene


func _worn(id: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	for piece: EquipmentData in GameState.party.get_member(id).get_worn():
		out.append(String(piece.id))
	return out


func test_both_brothers_arrive_dressed_with_the_same_numbers() -> void:
	var sergio: StatBlock = GameState.player.get_base_stats()
	await _open(GameState.FIRST_LEVEL)
	assert_eq(_worn(&"player"), PackedStringArray(["sergio_teal_hoodie", "sergio_cargos", "sergio_white_sneakers"]))
	assert_eq(_worn(&"alex"), PackedStringArray(["alex_black_jacket", "alex_black_trousers", "alex_black_shoes"]))
	for stat: StringName in [&"max_health", &"max_stamina", &"attack", &"defense", &"speed", &"technique", &"luck"]:
		assert_eq(GameState.player.get_stats().get(stat), sergio.get(stat), "no power from clothes: %s" % stat)
	assert_true(GameState.player.get_equipped(EquipmentData.Slot.WEAPON) == null, "bare hands")
	assert_true(GameState.player.get_equipped(EquipmentData.Slot.HOLSTER) == null, "no firearm")
	assert_eq(GameState.inventory.get_items().size(), 0)


func test_the_1990_prologue_dresses_nobody() -> void:
	await _open(KITCHEN)
	assert_eq(GameState.player.get_worn().size(), 0)


func test_an_older_save_is_dressed_once_and_keeps_the_players_choice() -> void:
	# As saved before there were outfits: Alex in the party, Sergio in a
	# jacket he bought, everything else empty.
	GameState.join_party(&"alex")
	var jacket: EquipmentData = EquipmentCatalog.find(&"track_jacket")
	GameState.party.acquire(jacket)
	GameState.party.equip(GameState.player, jacket)
	GameState.set_location(GameState.FIRST_LEVEL, &"")
	var old: Dictionary = SaveGame.snapshot(GameState, Vector2(100, 100), Vector2.DOWN)
	for round: int in 2:
		assert_true(SaveGame.restore(GameState, old))
		GameState.ensure_starting_outfits()
		GameState.ensure_starting_outfits()
		assert_eq(GameState.player.get_equipped(EquipmentData.Slot.TOP).id, &"track_jacket", "his choice")
		assert_eq(_worn(&"player"), PackedStringArray(["track_jacket", "sergio_cargos", "sergio_white_sneakers"]))
		assert_eq(_worn(&"alex").size(), 3)
		assert_eq(GameState.inventory.get_items().size(), 0, "nothing spare")
		old = SaveGame.snapshot(GameState, Vector2(100, 100), Vector2.DOWN)
	# Taking something off stays taken off through a load.
	GameState.party.unequip(GameState.player, EquipmentData.Slot.BOTTOM)
	assert_true(SaveGame.restore(GameState, SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))
	GameState.ensure_starting_outfits()
	assert_true(GameState.player.get_equipped(EquipmentData.Slot.BOTTOM) == null)
	assert_eq(GameState.inventory.get_count(load("res://data/equipment/starting/sergio_cargos.tres")), 1, "one pair")


func test_sergio_can_move_every_way_from_where_new_game_puts_him() -> void:
	GameState.set_flag(&"pro_dad_asked")
	var level: PrologueScene = await _open(KITCHEN) as PrologueScene
	for i: int in 240:
		if level.player.controls_enabled and not level.dialogue_box.is_open():
			break
		await tree.physics_frame
	var start: Vector2 = level.player.global_position
	for actions: Array in [[&"move_up"], [&"move_down"], [&"move_left"], [&"move_right"],
			[&"move_up", &"move_left"], [&"move_up", &"move_right"], [&"move_down", &"move_left"],
			[&"move_down", &"move_right"]]:
		level.player.global_position = start
		level.player.reset_physics_interpolation()
		await physics_frames(2)
		for action: StringName in actions:
			Input.action_press(action)
		await physics_frames(8)
		for action: StringName in actions:
			Input.action_release(action)
		assert_true(level.player.global_position.distance_to(start) > 8.0,
				"%s moved him from %s to %s" % [actions, start, level.player.global_position])


func test_an_exported_build_keeps_the_car_on_14th_avenue() -> void:
	for open: bool in [true, false]:
		GameState.reset()
		WhitestoneStreet.queens_open = open
		var level: WhitestoneStreet = await _open("res://src/levels/whitestone/14th_ave_west.tscn") as WhitestoneStreet
		level.ask_to_drive()
		await physics_frames(5)
		var runner: DialogueRunner = level.dialogue_box.get(&"_runner")
		var said: String = str(runner.dialogue.sections) if runner != null else ""
		assert_true(level.dialogue_box.is_open())
		assert_eq(said.contains("somewhere else in Queens"), open, said)
		tree.current_scene.free()
		tree.current_scene = null
		await physics_frames(2)


func test_the_release_title_menu_has_no_developer_rows() -> void:
	var title: Node = (load("res://src/ui/title_screen.tscn") as PackedScene).instantiate()
	scratch.add_child(title)
	title.call(&"_build_rows", true, false)
	for row: String in title.get(&"_options") as PackedStringArray:
		assert_true(not row.begins_with("DEV"), row)
