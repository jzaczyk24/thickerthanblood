extends TestCase
## Regression tests for the UI and controller defects of the polish sprint.

const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")
const BoxScene: PackedScene = preload("res://src/ui/dialogue_box.tscn")
const CombatSceneRes: PackedScene = preload("res://src/combat/combat_scene.tscn")
const STOREFRONT: ShopData = preload("res://data/shops/pizzeria.tres")

var player: Player


func before_each() -> void:
	player = PlayerScene.instantiate()
	scratch.add_child(player)


func after_each() -> void:
	GameState.reset()


func _press(action: StringName) -> void:
	Input.action_press(action)
	await tree.physics_frame
	Input.action_release(action)
	await physics_frames(2)


## Keyboard Esc is bound to both actions.
func _press_esc() -> void:
	Input.action_press(&"cancel")
	Input.action_press(&"menu_open")
	await tree.physics_frame
	await tree.physics_frame
	Input.action_release(&"cancel")
	Input.action_release(&"menu_open")
	await physics_frames(2)


func _item_menu() -> ItemMenu:
	var menu := ItemMenu.new()
	menu.player = player
	scratch.add_child(menu)
	await physics_frames(2)
	menu.open()
	await physics_frames(2)
	return menu


func _on_screen(menu: ListMenu) -> void:
	await tree.process_frame
	await tree.process_frame
	var panel: Control = menu.get_node(^"Panel")
	var rect := Rect2(panel.position, panel.size)
	var view: Vector2 = panel.get_viewport_rect().size
	assert_true(rect.position.x >= 0.0 and rect.position.y >= 0.0 \
			and rect.end.x <= view.x and rect.end.y <= view.y, "panel on screen: %s in %s" % [rect, view])


func test_a_choice_leading_to_more_choices() -> void:
	var box: DialogueBox = BoxScene.instantiate()
	box.player = player
	box.reveal_speed = 0.0
	scratch.add_child(box)
	box.play(DialogueScript.parse("== start\n* One -> more\n* Two -> more\n== more\n* Three -> end\n* Four -> end\n* Five -> end\n== end\nA: Done.\n"))
	await physics_frames(2)
	await _press(&"interact")
	var labels: Array[Node] = box.get_node("%Choices").get_children()
	assert_eq(labels.size(), 3, "only the new choices")
	assert_eq((labels[0] as Label).text, "> Three")
	await _press(&"move_down")
	assert_eq((labels[1] as Label).text, "> Four")


func test_long_choices_wrap_beside_a_portrait() -> void:
	var box: DialogueBox = BoxScene.instantiate()
	box.reveal_speed = 0.0
	scratch.add_child(box)
	box.play(DialogueScript.parse("== start\n* %s -> end\n* Two -> end\n== end\nA: Done.\n" % "PLACEHOLDER words ".repeat(12)))
	(box.get_node("%Portrait") as TextureRect).visible = true
	await tree.process_frame
	await tree.process_frame
	var panel: Control = box.get_node(^"Panel")
	assert_true(panel.position.x >= 0.0 and panel.position.x + panel.size.x <= 640.0 + 0.5,
			"panel within 640: %s %s" % [panel.position, panel.size])


func test_long_item_menu_scrolls_and_stays_on_screen() -> void:
	for file: String in DirAccess.get_files_at("res://data/items"):
		if file.ends_with(".tres"):
			GameState.inventory.add(load("res://data/items/" + file))
	var menu: ItemMenu = await _item_menu()
	await _press(&"interact")  # Items
	var count: int = menu.get_options().size()
	assert_true(count > ListMenu.MAX_ROWS, "enough rows to scroll: %d" % count)
	assert_true(menu.get_visible_rows().size() <= ListMenu.MAX_ROWS)
	assert_eq(menu.get_visible_rows()[0], 0)
	await _on_screen(menu)
	await _press(&"move_up")  # wraps to the last row
	assert_true(menu.get_visible_rows().has(count - 1), "the last row scrolled into view")
	assert_true(menu._more_up.text != "" and menu._more_down.text == "", "more above only")
	await _on_screen(menu)


func test_long_sell_list_stays_on_screen() -> void:
	for file: String in DirAccess.get_files_at("res://data/valuables"):
		if file.ends_with(".tres"):
			GameState.inventory.add(load("res://data/valuables/" + file))
	var menu := ShopMenu.new()
	scratch.add_child(menu)
	menu.open(load("res://data/shops/pawnshop.tres") if ResourceLoader.exists("res://data/shops/pawnshop.tres") else STOREFRONT)
	menu.show_sell()
	assert_true(menu.get_visible_rows().size() <= ListMenu.MAX_ROWS)
	await _on_screen(menu)
	if menu.get_options()[0].begins_with("Sell All"):
		menu._on_pick(0)
		assert_eq(menu.get_selected(), 1, "sale confirmation starts on Cancel")
		assert_true(menu.get_breakdown().contains("Total "), "totals listed")
		await _on_screen(menu)


func test_esc_in_a_submenu_only_steps_back() -> void:
	var menu: ItemMenu = await _item_menu()
	var row: int = (menu._rows as Array).find("challenges")
	menu._select(row)
	await _press(&"interact")
	assert_eq(menu.mode, ItemMenu.Mode.CHALLENGES)
	assert_eq(menu.get_selected(), 0, "a submenu starts at the top")
	await _press_esc()
	assert_true(menu.is_open(), "still open")
	assert_eq(menu.mode, ItemMenu.Mode.MAIN)
	assert_eq(menu.get_selected(), row, "back on the row it came from")
	await _press_esc()
	assert_true(not menu.is_open(), "from the top level it closes")


func test_closing_relationships_returns_to_the_item_menu() -> void:
	var menu: ItemMenu = await _item_menu()
	var row: int = Array(menu.get_options()).find("Relationships...")
	menu._select(row)
	await _press(&"interact")
	assert_true(menu.relationships.is_open() and not menu.is_open())
	await _press_esc()
	assert_true(not menu.relationships.is_open(), "closed")
	assert_true(menu.is_open(), "item menu back")
	assert_eq(menu.get_selected(), row)
	await physics_frames(2)
	assert_true(not player.controls_enabled, "still locked")


func test_device_outlives_a_prompt() -> void:
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	var first := InteractPrompt.new()
	scratch.add_child(first)
	first._input(pad)
	first.free()
	var second := InteractPrompt.new()
	scratch.add_child(second)
	assert_true(second.using_gamepad)


func test_game_over_names_the_current_device() -> void:
	var screen := GameOverScreen.new()
	scratch.add_child(screen)
	assert_eq(screen._prompt.text, "Press E to return to the title")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_A
	screen._input(pad)
	assert_eq(screen._prompt.text, "Press %s to return to the title" % InteractPrompt.PAD_GLYPHS[InteractPrompt.pad_family()])
	MusicManager.stop(0.0)


func test_combat_menu_arrows_names_and_no_banner() -> void:
	var encounter: EncounterData = load("res://data/encounters/pinche_gato_tough_guys.tres")
	var combat: CombatScene = CombatSceneRes.instantiate()
	combat.turn_delay = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	combat.setup(encounter.enemies, GameState.player, GameState.inventory, rng)
	scratch.add_child(combat)
	assert_eq(combat.get_message(), "", "no placeholder banner")
	for i: int in 60:
		combat.fast_forward()
		if combat.mode == CombatScene.Mode.COMMAND:
			break
		await tree.process_frame
	assert_eq(combat.mode, CombatScene.Mode.COMMAND)
	assert_eq(combat._menu_more.text, "↓ more")
	combat.highlight(combat.get_options().size() - 1)
	assert_eq(combat._menu_more.text, "↑ more")
	var names := PackedStringArray()
	for label: Label in combat._enemy_names.values():
		names.append(label.text)
	# The second one is already winding up his Big Swing: "!" is that marker.
	assert_eq(Array(names), ["Tough Guy A", "Tough Guy B  !"])


func test_a_conversation_opening_on_a_choice_shows_no_stale_text() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var box: DialogueBox = (load("res://src/ui/dialogue_box.tscn") as PackedScene).instantiate() as DialogueBox
	tree.root.add_child(box)
	box.play(DialogueScript.parse(load("res://src/levels/whitestone/whitestone_street.gd").DRIVE_PROMPT))
	await tree.process_frame
	assert_true(not (box.get_node(^"%Text") as Label).text.contains("Dialogue text"), "no sample text")
	assert_true((box.get_node(^"%Speaker") as Label).text != "SPEAKER", "no sample speaker")
	box.queue_free()
