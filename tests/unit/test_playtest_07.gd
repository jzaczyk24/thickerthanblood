extends TestCase
## Regression tests for the Playtest 07 defects (Antigravity QA, 2026-12).

const STREET: EncounterData = preload("res://data/encounters/pizzeria_street.tres")
const PIZZERIA: String = "res://src/levels/pizzeria/pizzeria.tscn"


func after_each() -> void:
	InteractPrompt.using_gamepad = false
	MusicManager.stop(0.0)
	GameState.reset()


func test_the_hud_tag_sits_in_the_bottom_left_corner() -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(120, 20)
	scratch.add_child(panel)
	var at: Vector2 = HudSafeArea.bottom_left(panel)
	var screen: float = panel.get_viewport_rect().size.y
	assert_eq(at, Vector2(8, floorf(screen - 28.0)))


## Jimmy's sign was cut off when the player arrived.
func test_the_pizzeria_camera_stops_short_of_the_sign() -> void:
	var level: Node = (load(PIZZERIA) as PackedScene).instantiate()
	var cameras: Array[Node] = level.find_children("*", "Camera2D", true, false)
	assert_eq((cameras[0] as Camera2D).limit_bottom, 364)
	level.free()


func test_map_marks_spread_away_from_the_arrow_and_each_other() -> void:
	var arrow := Vector2(100, 100)
	var wanted: Array[Vector2] = [Vector2(101, 100), Vector2(101, 100), Vector2(300, 300)]
	var placed: Array[Vector2] = NeighborhoodMapPage.spread(arrow, wanted)
	assert_true(placed[0].distance_to(arrow) >= NeighborhoodMapPage.ARROW_GAP - 0.01)
	assert_true(placed[1].distance_to(placed[0]) >= NeighborhoodMapPage.MARK_GAP - 0.01)
	assert_eq(placed[2], wanted[2], "a clear mark doesn't move")


func test_two_of_the_same_enemy_are_told_apart_by_letter() -> void:
	var foe: CharacterData = STREET.enemies[0]
	var pair: Array[CharacterState] = [CharacterState.new(foe), CharacterState.new(foe)]
	var battle := Battle.new(GameState.player, pair, Inventory.new())
	assert_eq(battle.enemies[0].get_display_name(), foe.display_name + " A")
	assert_eq(battle.enemies[1].get_display_name(), foe.display_name + " B")
	var alone: Array[CharacterState] = [CharacterState.new(foe)]
	var duel := Battle.new(GameState.player, alone, Inventory.new())
	assert_eq(duel.enemies[0].get_display_name(), foe.display_name)


func test_level_text_shows_an_arrow_only_for_a_level_up() -> void:
	assert_eq(ResultsScreen.level_text(1, 1), "LV 1")
	assert_eq(ResultsScreen.level_text(1, 2), "LV 1 → 2")


func test_game_over_names_the_button_last_used() -> void:
	var screen := GameOverScreen.new()
	scratch.add_child(screen)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_DOWN
	screen._input(pad)
	assert_eq(screen._prompt.text,
			"Press %s to return to the title" % InteractPrompt.interact_glyph())
	assert_true(not screen._prompt.text.contains("Press E "), screen._prompt.text)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	screen._input(key)
	assert_true(screen._prompt.text.contains("Press E "), screen._prompt.text)
