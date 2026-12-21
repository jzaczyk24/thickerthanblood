extends TestCase
## The title menu (QA handoff P2, 2026-12-20): one row layout for drawing,
## the cursor, hover and clicks; all seven debug rows inside 640 x 360; the
## release layout unchanged.

const SCENE: String = "res://src/ui/title_screen.tscn"


var _old_save_path: String


func before_each() -> void:
	# These tests lay out the menu without a save, whatever is on this machine.
	_old_save_path = SaveGame.path
	SaveGame.path = "user://test_title_no_save.json"
	SaveGame.delete()
	GameState.reset()


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()
	SaveGame.path = _old_save_path


func _title() -> TitleScreen:
	var title: TitleScreen = (load(SCENE) as PackedScene).instantiate()
	scratch.add_child(title)
	await tree.process_frame
	return title


func _await_scene(path: String) -> Node:
	for i: int in 120:
		await tree.process_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == path:
			return tree.current_scene
	return null


func _move(title: TitleScreen, at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	title._gui_input(motion)


func _click(title: TitleScreen, at: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.position = at
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	title._gui_input(press)


func test_all_seven_debug_rows_fit_inside_the_screen() -> void:
	var title: TitleScreen = await _title()
	var rows: int = TitleScreen.OPTIONS.size() + TitleScreen.DEV_OPTIONS.size()
	assert_eq(rows, 7)
	var font: Font = title.get_theme_default_font()
	for i: int in rows:
		var row: Dictionary = title.row_layout(i)
		var rect: Rect2 = row["rect"]
		var descent: float = font.get_descent(row["size"])
		var ascent: float = font.get_ascent(row["size"])
		assert_true(int(row["baseline"]) + descent <= 360 - 4, "row %d's text inside the bottom edge" % i)
		assert_true(int(row["baseline"]) - ascent >= 62 + 148, "row %d below the title lettering" % i)
		assert_true(rect.end.y <= 360, "row %d's hover area inside the screen" % i)
		assert_true(rect.has_point(Vector2(70, int(row["baseline"]) - ascent / 2.0)), "the area covers row %d's text" % i)
		var width: float = font.get_string_size(title._options[i], HORIZONTAL_ALIGNMENT_LEFT, -1, row["size"]).x
		assert_true(62 + width <= rect.end.x and 62 + width <= 640, "row %d's text inside its area" % i)
		if i > 0:
			var above: Rect2 = title.row_layout(i - 1)["rect"]
			assert_true(is_equal_approx(above.end.y, rect.position.y), "rows %d and %d touch, never overlap" % [i - 1, i])


func test_release_layout_is_unchanged() -> void:
	var title: TitleScreen = await _title()
	title._options = TitleScreen.OPTIONS
	assert_eq(title.row_layout(0)["baseline"], 256)
	assert_eq(title.row_layout(1)["baseline"], 282)
	assert_eq(title.row_layout(0)["size"], 14)
	assert_eq(title.row_layout(1)["size"], 14)
	assert_eq(title.row_at(Vector2(100, 250)), 0)
	assert_eq(title.row_at(Vector2(100, 276)), 1)
	assert_eq(title.row_at(Vector2(100, 300)), -1, "nothing below Quit")


func test_hover_selects_every_row() -> void:
	var title: TitleScreen = await _title()
	for i: int in title._options.size():
		var row: Dictionary = title.row_layout(i)
		_move(title, Vector2(80, int(row["baseline"]) - 3))
		assert_eq(title.get_selected(), i, "hovering row %d" % i)
	_move(title, Vector2(500, 300))
	assert_eq(title.get_selected(), title._options.size() - 1, "off the menu changes nothing")


func test_keyboard_wraps_around_all_seven() -> void:
	var title: TitleScreen = await _title()
	Input.action_press(&"move_up")
	await physics_frames(2)
	Input.action_release(&"move_up")
	await physics_frames(2)
	assert_eq(title.get_selected(), 6, "up from New Game wraps to the last row")
	Input.action_press(&"move_down")
	await physics_frames(2)
	Input.action_release(&"move_down")
	await physics_frames(2)
	assert_eq(title.get_selected(), 0, "and back down")


func test_clicking_gantry_plaza_opens_the_lab() -> void:
	tree.change_scene_to_file(SCENE)
	var title: TitleScreen = await _await_scene(SCENE) as TitleScreen
	var row: Dictionary = title.row_layout(6)
	_click(title, Vector2(80, int(row["baseline"]) - 3))
	assert_eq(title.get_selected(), 6)
	assert_true(await _await_scene(TitleScreen.GANTRY_LAB) != null, "Gantry Plaza by mouse")


func test_clicking_his_fathers_hands_opens_the_memory() -> void:
	tree.change_scene_to_file(SCENE)
	var title: TitleScreen = await _await_scene(SCENE) as TitleScreen
	var row: Dictionary = title.row_layout(5)
	_click(title, Vector2(80, int(row["baseline"]) - 3))
	assert_eq(title.get_selected(), 5)
	assert_true(await _await_scene(FathersHandsMemory.SCENE) != null, "His Father's Hands by mouse")


func test_keyboard_reaches_gantry_plaza() -> void:
	tree.change_scene_to_file(SCENE)
	var title: TitleScreen = await _await_scene(SCENE) as TitleScreen
	for i: int in 6:
		Input.action_press(&"move_down")
		await physics_frames(2)
		Input.action_release(&"move_down")
		await physics_frames(2)
	assert_eq(title.get_selected(), 6)
	await physics_frames(20)
	Input.action_press(&"interact")
	await physics_frames(2)
	Input.action_release(&"interact")
	assert_true(await _await_scene(TitleScreen.GANTRY_LAB) != null, "Gantry Plaza by keyboard")


func test_each_dev_row_opens_its_scene() -> void:
	var expected: Dictionary = {2: GameState.FIRST_LEVEL, 3: PrologueScene.MALBA_HOUSE, 4: TitleScreen.COMBAT_LAB}
	for index: int in expected:
		tree.change_scene_to_file(SCENE)
		var title: TitleScreen = await _await_scene(SCENE) as TitleScreen
		title.choose(index)
		assert_true(await _await_scene(expected[index]) != null, "row %d opens %s" % [index, expected[index]])


# ---- Continue (task 21) --------------------------------------------------------


func _write_save(money: int = 4321) -> void:
	GameState.reset()
	GameState.money = money
	GameState.set_flag(&"saved_for_continue")
	GameState.set_location(GameState.FIRST_LEVEL, &"")
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, Vector2(912, 2560), Vector2.LEFT)), "save written")
	GameState.reset()


func test_no_save_means_no_continue_row() -> void:
	var title: TitleScreen = await _title()
	assert_eq(title._main_count, 2)
	assert_true(not "CONTINUE" in title._options)
	assert_eq(title.get_selected(), 0)


func test_a_save_adds_continue_first_and_everything_still_fits() -> void:
	_write_save()
	var title: TitleScreen = await _title()
	assert_eq(title._options[0], "CONTINUE")
	assert_eq(title._options[1], "NEW GAME")
	assert_eq(title.get_selected(), 0, "the cursor starts on Continue")
	var font: Font = title.get_theme_default_font()
	for i: int in title._options.size():
		var row: Dictionary = title.row_layout(i)
		var rect: Rect2 = row["rect"]
		assert_true(int(row["baseline"]) + font.get_descent(row["size"]) <= 360 - 4, "row %d inside the bottom edge" % i)
		assert_true(int(row["baseline"]) - font.get_ascent(row["size"]) >= 62 + 148, "row %d below the title lettering" % i)
		assert_true(rect.has_point(Vector2(70, int(row["baseline"]) - font.get_ascent(row["size"]) / 2.0)), "area covers row %d" % i)
		if i > 0:
			var above: Rect2 = title.row_layout(i - 1)["rect"]
			assert_true(is_equal_approx(above.end.y, rect.position.y), "rows %d and %d touch" % [i - 1, i])


func test_release_with_a_save_keeps_new_game_and_quit_where_they_were() -> void:
	_write_save()
	var title: TitleScreen = await _title()
	title._build_rows(true, false)
	assert_eq(title.row_layout(0)["baseline"], 230)
	assert_eq(title.row_layout(1)["baseline"], 256)
	assert_eq(title.row_layout(2)["baseline"], 282)


func test_new_game_row_still_starts_a_new_game_with_a_save() -> void:
	_write_save()
	tree.change_scene_to_file(SCENE)
	var title: TitleScreen = await _await_scene(SCENE) as TitleScreen
	title.choose(1)
	assert_true(await _await_scene(GameState.NEW_GAME_LEVEL) != null, "the prologue")
	assert_eq(GameState.money, GameStateNode.STARTING_MONEY, "fresh state")
	assert_true(not GameState.is_flag_set(&"saved_for_continue"))


func test_continue_loads_the_save_and_enters_its_level() -> void:
	_write_save()
	tree.change_scene_to_file(SCENE)
	var title: TitleScreen = await _await_scene(SCENE) as TitleScreen
	title.choose(0)
	var level: Node = await _await_scene(GameState.FIRST_LEVEL)
	assert_true(level != null, "back on 150th Street")
	assert_eq(GameState.money, 4321)
	assert_true(GameState.is_flag_set(&"saved_for_continue"))
	var player: Player = (level as Level).player
	assert_vec_almost_eq(player.global_position, Vector2(912, 2560), 1.0)
	assert_eq(player.facing, Vector2.LEFT)


func test_continue_with_a_save_that_went_bad_falls_back_to_the_plain_menu() -> void:
	_write_save()
	var title: TitleScreen = await _title()
	assert_eq(title._options[0], "CONTINUE")
	var file: FileAccess = FileAccess.open(SaveGame.path, FileAccess.WRITE)
	file.store_string("garbage")
	file.close()
	title.choose(0)
	assert_eq(title._options[0], "NEW GAME", "Continue is gone")
	assert_eq(title._main_count, 2)
	assert_eq(title.get_selected(), 0)
