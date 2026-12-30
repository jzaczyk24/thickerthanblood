extends TestCase
## The field menu (James, playtest 05 section 1): every recruited member on
## screen from the moment they join, a command window, Equipment, Status and
## Skills, and nothing consumed or moved by backing out.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const SHOP: String = "res://src/levels/clothing_shop/clothing_shop.tscn"
const FIGHT: EncounterData = preload("res://data/encounters/pizzeria_street.tres")
const SLICE: ItemData = preload("res://data/items/pizza_slice.tres")
const JACKET: EquipmentData = preload("res://data/equipment/leather_jacket.tres")

var _old_path: String


func before_each() -> void:
	_old_path = SaveGame.path
	SaveGame.path = "user://test_field_menu_save.json"
	SaveGame.delete()


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	tree.paused = false
	SaveGame.delete()
	SaveGame.path = _old_path
	GameState.reset()


func _go_to(path: String, spawn: StringName = &"") -> Level:
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	for i: int in 60:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path \
				and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _press(action: StringName) -> void:
	Input.action_press(action)
	await tree.physics_frame
	Input.action_release(action)
	await physics_frames(2)


func _menu() -> ItemMenu:
	var menu := ItemMenu.new()
	scratch.add_child(menu)
	menu.open()
	return menu


func _faces(menu: ItemMenu) -> Array[String]:
	var out: Array[String] = []
	for node: Node in menu._view.get_children():
		if node.name.begins_with("Face_"):
			out.append(String(node.name).trim_prefix("Face_"))
	return out


func _pick(menu: ItemMenu, id: String) -> void:
	menu._on_pick((menu._rows as Array).find(id))


func _assert_both_shown(level: Level, when: String) -> void:
	await _press(&"menu_open")
	assert_true(level.item_menu.is_open(), "menu opens %s" % when)
	assert_eq(_faces(level.item_menu), ["player", "alex"] as Array[String], "both brothers %s" % when)
	await _press(&"menu_open")
	await physics_frames(3)
	assert_true(not level.item_menu.is_open() and level.player.controls_enabled, "closed %s" % when)


func test_both_brothers_show_on_arrival_and_stay() -> void:
	GameState.reset()
	var level: Level = await _go_to(STREET, &"arrival")
	await _assert_both_shown(level, "on arrival, before any fight")
	level = await _go_to(SHOP, &"entrance")
	await _assert_both_shown(level, "inside a shop")
	level = await _go_to(STREET, &"clothing_shop_front")
	await _assert_both_shown(level, "back on the street")
	GameState.start_encounter(FIGHT, level.player.global_position, level.player.facing)
	GameState.finish_encounter(true)
	level = await _go_to(STREET)
	await _assert_both_shown(level, "after a fight")
	assert_true(level.item_menu.open_relationships() != null)
	level.item_menu.relationships.close()
	await physics_frames(3)
	level.item_menu.close()
	await physics_frames(3)
	var data: Dictionary = SaveGame.snapshot(GameState, level.player.global_position, level.player.facing)
	assert_true(SaveGame.write(data), "saved")
	GameState.reset()
	assert_true(SaveGame.restore(GameState, SaveGame.read()), "loaded")
	level = await _go_to(GameState.level_path)
	await _assert_both_shown(level, "after loading a save")


func test_the_world_is_paused_while_open() -> void:
	var level: Level = await _go_to(STREET, &"arrival")
	await _press(&"menu_open")
	assert_true(tree.paused, "paused")
	await _press(&"cancel")
	await physics_frames(3)
	assert_true(not tree.paused, "running again")
	assert_true(level.item_menu.location_text().begins_with("Whitestone · "), level.item_menu.location_text())


func test_rows_follow_the_party_and_show_no_empty_ones() -> void:
	var menu: ItemMenu = _menu()
	assert_eq(_faces(menu), ["player"] as Array[String])
	menu.close()
	for id: StringName in [&"alex", &"tina", &"darius"] as Array[StringName]:
		GameState.join_party(id)
	menu.open()
	assert_eq(_faces(menu), ["player", "alex", "tina", "darius"] as Array[String])


func test_reduced_hp_long_names_and_ko() -> void:
	var alex: CharacterState = GameState.join_party(&"alex")
	var long_data: CharacterData = alex.data.duplicate() as CharacterData
	long_data.display_name = "Alessandro Bartholomew DiStefano the Third"
	alex.data = long_data
	alex.take_damage(alex.get_max_health())
	GameState.player.take_damage(GameState.player.get_max_health() - 1)
	var menu: ItemMenu = _menu()
	var said: Array[String] = []
	for node: Node in menu._view.get_children():
		if node is Label:
			said.append((node as Label).text)
	assert_true(said.has("▲ KO"), "KO labelled")
	assert_true(said.has("▲ LOW HP"), "low HP labelled")
	assert_true(said.has(long_data.display_name), "long name, clipped by its box")
	GameState.inventory.add(SLICE)
	_pick(menu, "items")
	menu._on_pick(0)
	menu._on_pick(1)
	assert_eq(menu.get_message(), "Not needed right now.", "food does nothing for the knocked out")
	assert_eq(GameState.inventory.get_count(SLICE), 1, "not consumed")


func test_backing_out_never_consumes_or_moves_anything() -> void:
	GameState.join_party(&"alex")
	GameState.player.take_damage(30)
	GameState.inventory.add(SLICE)
	GameState.party.acquire(JACKET)
	var menu: ItemMenu = _menu()
	_pick(menu, "items")
	var items: int = menu.get_selected()
	menu._on_pick(0)
	assert_eq(menu.mode, ItemMenu.Mode.PICK)
	menu._back()
	assert_eq(menu.mode, ItemMenu.Mode.ITEMS)
	assert_eq(menu.get_selected(), items, "on the same item")
	menu._back()
	assert_eq(menu.mode, ItemMenu.Mode.MAIN)
	assert_eq(menu.get_options()[menu.get_selected()], "Items", "on the command it came from")
	_pick(menu, "equipment")
	menu._on_pick(1)  # Alex
	menu._on_pick(int(EquipmentData.Slot.TOP))
	menu._back()
	menu._back()
	menu._back()
	assert_eq(menu.mode, ItemMenu.Mode.MAIN)
	assert_eq(menu.get_options()[menu.get_selected()], "Equipment")
	assert_eq(GameState.inventory.get_count(SLICE), 1)
	assert_eq(GameState.inventory.get_count(JACKET), 1)
	assert_true(GameState.party.get_wearer(JACKET) == null)


func test_shoulders_change_member_and_keep_the_section_and_slot() -> void:
	GameState.join_party(&"alex")
	var menu: ItemMenu = _menu()
	await physics_frames(2)
	_pick(menu, "equipment")
	menu._on_pick(0)  # Sergio
	menu._select(int(EquipmentData.Slot.FOOTWEAR))
	await _press(&"menu_next")
	assert_eq(menu.mode, ItemMenu.Mode.EQUIP, "still Equipment")
	assert_eq(menu.get_member().data.id, &"alex")
	assert_eq(menu.get_selected(), int(EquipmentData.Slot.FOOTWEAR), "same slot")
	await _press(&"menu_prev")
	assert_eq(menu.get_member().data.id, &"player")
	await _press(&"move_right")
	assert_eq(menu.get_selected(), int(EquipmentData.Slot.FOOTWEAR) + 1, "right: the next column")
	await _press(&"move_down")
	assert_eq(menu.get_selected(), int(EquipmentData.Slot.WEAPON), "down: same column")


func test_status_and_skills() -> void:
	for id: StringName in [&"alex", &"tina", &"darius"] as Array[StringName]:
		GameState.join_party(id)
	var menu: ItemMenu = _menu()
	for i: int in 4:
		menu._show_main()
		_pick(menu, "status")
		menu._on_pick(i)
		assert_eq(menu.mode, ItemMenu.Mode.STATUS)
		var m: CharacterState = menu.get_member()
		assert_true(menu._footer.text.contains("XP %d" % m.xp) and menu._footer.text.contains("LCK"))
		menu._show_skills()
		assert_true(menu.get_options().size() > 2, "%s has skills" % m.data.display_name)
		assert_true(menu.get_options()[0].ends_with("SP"), menu.get_options()[0])
		var last: int = menu.get_options().size() - 2
		assert_true(menu.get_options()[last].begins_with("Ultimate: "), menu.get_options()[last])
		menu._select(last)
		assert_true(menu._footer.text.begins_with("Needs "), "unlock condition: " + menu._footer.text)
	menu.member_index = 1
	menu._show_skills()
	var calls: Array = Array(menu.get_options()).filter(func(o: String) -> bool: return o.begins_with("Call: "))
	assert_eq(calls.size(), 6, "Alex's six contacts")


func test_disabled_commands_say_why() -> void:
	var menu: ItemMenu = _menu()
	assert_eq(menu.why_disabled("save"), "Can't save here.")
	assert_eq(menu.why_disabled("map"), "No map here.")
	_pick(menu, "map")
	assert_eq(menu.get_message(), "No map here.")
	assert_eq(menu.mode, ItemMenu.Mode.MAIN)


func test_alex_takes_the_shared_jacket_and_keeps_it_through_a_save() -> void:
	var alex: CharacterState = GameState.join_party(&"alex")
	GameState.party.acquire(JACKET)
	var before: int = alex.get_stats().defense
	var sergio: int = GameState.player.get_stats().defense
	var menu: ItemMenu = _menu()
	_pick(menu, "equipment")
	menu._on_pick(1)
	menu._on_pick(int(EquipmentData.Slot.TOP))
	menu._on_pick((menu._rows as Array).find(JACKET))
	assert_eq(alex.get_equipped(EquipmentData.Slot.TOP), JACKET)
	assert_eq(GameState.inventory.get_count(JACKET), 0, "the one shared copy")
	menu._back()
	menu._on_pick(0)  # Sergio
	menu._on_pick(int(EquipmentData.Slot.TOP))
	assert_true(not (menu._rows as Array).has(JACKET), "nothing to take twice")
	assert_eq(GameState.player.get_stats().defense, sergio)
	menu._back()
	await physics_frames(2)
	await _press(&"menu_next")
	assert_true(menu.get_options().has("Top: Leather jacket"), "back on Alex, still worn")
	GameState.level_path = STREET
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))
	GameState.reset()
	assert_true(SaveGame.restore(GameState, SaveGame.read()))
	var combatant: CharacterState = GameState.get_encounter_fighters(FIGHT)[1]
	assert_eq(combatant.data.id, &"alex")
	assert_eq(combatant.get_stats().defense, before + JACKET.modifiers.defense, "the fighter has it")


func test_an_incompatible_item_is_explained_and_stays_put() -> void:
	GameState.join_party(&"alex")
	var gear: EquipmentData = JACKET.duplicate() as EquipmentData
	gear.allowed_characters = [&"player"] as Array[StringName]
	GameState.inventory.add(gear)
	var menu: ItemMenu = _menu()
	_pick(menu, "equipment")
	menu._on_pick(1)
	menu._on_pick(int(EquipmentData.Slot.TOP))
	var row: int = (menu._rows as Array).find(gear)
	assert_true(menu.get_options()[row].ends_with("(can't)"))
	menu._select(row)
	assert_true(menu._footer.text.contains("Only Sergio can wear"), menu._footer.text)
	menu._on_pick(row)
	assert_true(menu.get_message().contains("Only Sergio"), menu.get_message())
	assert_eq(GameState.inventory.get_count(gear), 1)


func test_two_accessory_slots() -> void:
	var chain: EquipmentData = load("res://data/equipment/heirlooms/ettores_watch.tres") as EquipmentData
	var other: EquipmentData = chain.duplicate() as EquipmentData
	other.id = &"test_second_accessory"
	other.display_name = "Second Accessory"
	other.unique = false
	GameState.party.acquire(chain)
	GameState.party.acquire(other)
	var menu: ItemMenu = _menu()
	for pair: Array in [[EquipmentData.Slot.ACCESSORY_1, chain], [EquipmentData.Slot.ACCESSORY_2, other]]:
		_pick(menu, "equipment") if menu.mode == ItemMenu.Mode.MAIN else menu._show_equip()
		menu._on_pick(int(pair[0]))
		menu._on_pick((menu._rows as Array).find(pair[1]))
	assert_eq(GameState.player.get_equipped(EquipmentData.Slot.ACCESSORY_1), chain)
	assert_eq(GameState.player.get_equipped(EquipmentData.Slot.ACCESSORY_2), other)


func test_formation_alone_offers_no_reorder() -> void:
	GameState.reset()
	var menu: ItemMenu = _menu()
	_pick(menu, "formation")
	assert_eq(menu.mode, ItemMenu.Mode.FORMATION)
	assert_eq(menu.formation_blocked(), "Walking alone: there is nothing to reorder.")
	menu._on_pick(0)
	assert_eq(menu.move_step, ItemMenu.Move.PERSON, "nothing to pick up")
	menu._back()
	assert_eq(menu.mode, ItemMenu.Mode.MAIN)


func test_formation_explains_a_story_lock() -> void:
	GameState.join_party(&"alex")
	GameState.travel.join(&"alex")
	GameState.travel.lock(&"test", "Alex stays close for now.")
	var menu: ItemMenu = _menu()
	_pick(menu, "formation")
	menu._on_pick(1)
	assert_eq(menu.move_step, ItemMenu.Move.PERSON)
	assert_eq(menu.get_message(), "Alex stays close for now.")
	assert_eq(GameState.travel.leader(), &"player")


func test_reordering_the_walk_leaves_equipment_targets_alone() -> void:
	var alex: CharacterState = GameState.join_party(&"alex")
	GameState.travel.join(&"alex")
	GameState.party.acquire(JACKET)
	assert_true(GameState.travel.reorder([&"alex", &"player"]))
	var menu: ItemMenu = _menu()
	_pick(menu, "equipment")
	assert_eq(menu.get_party().members[0].data.id, &"player", "the roster keeps its order")
	menu._on_pick(1)
	menu._on_pick(int(EquipmentData.Slot.TOP))
	menu._on_pick((menu._rows as Array).find(JACKET))
	assert_eq(alex.get_equipped(EquipmentData.Slot.TOP), JACKET)
	assert_true(GameState.player.get_equipped(EquipmentData.Slot.TOP) != JACKET)
