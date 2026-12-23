extends TestCase
## The pause menu (James, 2026-12-23: pause yes, save no).


func _pause_in(path: String) -> Array:
	GameState.reset()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var scene: Node = (load(path) as PackedScene).instantiate()
	tree.root.add_child(scene)
	await physics_frames(5)
	return [scene, scene.get_node(^"PauseMenu")]


func _press(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(2)
	Input.action_release(action)
	await physics_frames(2)


func _done(scene: Node) -> void:
	(Engine.get_main_loop() as SceneTree).paused = false
	scene.queue_free()
	await physics_frames(2)


func test_start_pauses_and_resumes_in_the_prologue() -> void:
	var at: Array = await _pause_in("res://src/levels/prologue/morales_house.tscn")
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var menu: PauseMenu = at[1]
	await _press(&"menu_open")
	assert_true(menu.is_open() and tree.paused, "paused")
	assert_true(not menu.get_options().has("Save game"), "no saving here")
	await _press(&"menu_open")
	await physics_frames(3)
	assert_true(not menu.is_open() and not tree.paused, "resumed")
	await _done(at[0])


func test_leaving_asks_first_and_cancel_goes_back() -> void:
	var at: Array = await _pause_in("res://src/levels/prologue/morales_house.tscn")
	var menu: PauseMenu = at[1]
	await _press(&"menu_open")
	await _press(&"move_down")
	await _press(&"interact")
	assert_true(menu.is_confirming(), "asks")
	assert_eq(menu.get_selected(), 0, "starts on Cancel")
	await _press(&"cancel")
	assert_true(menu.is_open() and not menu.is_confirming(), "back to the pause list")
	await _done(at[0])


func test_2002_pauses_from_the_item_menu() -> void:
	var at: Array = await _pause_in("res://src/levels/pizzeria/pizzeria.tscn")
	var level: Level = at[0]
	var menu: PauseMenu = at[1]
	await _press(&"menu_open")
	assert_true(level.item_menu.is_open() and not menu.is_open(), "Start still opens the items")
	var rows: PackedStringArray = level.item_menu.get_options()
	assert_true(rows[rows.size() - 1].begins_with("Return to title"), "the last row")
	for i: int in rows.size() - 1:
		await _press(&"move_down")
	await _press(&"interact")
	await physics_frames(3)
	assert_true(menu.is_open() and (Engine.get_main_loop() as SceneTree).paused, "paused")
	await _press(&"cancel")
	await physics_frames(3)
	assert_true(level.player.controls_enabled, "control comes back")
	await _done(at[0])
