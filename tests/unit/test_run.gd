extends TestCase
## Running on foot (Whitestone 09): 1.6 times the walk on neighborhood streets,
## held or toggled, never indoors or through a staged moment.

const STREET: String = "res://src/levels/whitestone/12th_road.tscn"
const INSIDE: String = "res://src/levels/whitestone/deli.tscn"
const PREFS: String = "user://test_run_settings.cfg"

var _level: Level


func before_each() -> void:
	RunSettings.path = PREFS
	DirAccess.remove_absolute(PREFS)
	RunSettings.reset()


func after_each() -> void:
	for action: StringName in [&"run", &"move_right", &"move_left", &"move_down"]:
		Input.action_release(action)
	if _level != null:
		_level.free()
		_level = null
	RunSettings.reset()
	RunSettings.path = RunSettings.SETTINGS_PATH
	DirAccess.remove_absolute(PREFS)
	GameState.reset()


func _open(path: String) -> Player:
	GameState.reset()
	_level = (load(path) as PackedScene).instantiate() as Level
	tree.root.add_child(_level)
	await physics_frames(5)
	return _level.player


## Pixels covered in [param ticks] with [param actions] held.
func _travel(player: Player, actions: Array, ticks: int = 30, strength: float = 1.0) -> float:
	player.global_position = Vector2(1200, 372)
	for action: StringName in actions:
		Input.action_press(action, strength if action != &"run" else 1.0)
	await physics_frames(2)
	var from: Vector2 = player.global_position
	await physics_frames(ticks)
	var covered: float = player.global_position.distance_to(from)
	for action: StringName in actions:
		Input.action_release(action)
	await physics_frames(2)
	return covered


func _pad(button: JoyButton, pressed: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## James, 2026-12-29: hold B while walking to run, beside R1 and Shift.
func test_holding_b_on_the_pad_runs_in_hold_and_toggle_modes_and_opens_nothing() -> void:
	var player: Player = await _open(STREET)
	var walk: float = await _travel(player, [&"move_right"], 10)
	for toggle: bool in [false, true]:
		RunSettings.set_toggle(toggle)
		_pad(JOY_BUTTON_B, true)
		assert_almost_eq(await _travel(player, [&"move_right"], 10) / walk, RunSettings.MULTIPLIER, 0.05,
				"B held, toggle %s" % toggle)
		assert_true(not RunSettings.toggled_on, "B never flips the toggle")
		assert_true(player.controls_enabled and not tree.paused, "and opens nothing")
		_pad(JOY_BUTTON_B, false)
		await physics_frames(2)
		assert_almost_eq(await _travel(player, [&"move_right"], 10) / walk, 1.0, 0.05, "released: walking")


func test_holding_run_is_1_6_times_the_walk_straight_diagonal_and_analog() -> void:
	var player: Player = await _open(STREET)
	for case: Array in [[[&"move_right"], 1.0], [[&"move_right"], 0.6], [[&"move_right", &"move_down"], 1.0]]:
		var walk: float = await _travel(player, case[0], 10, case[1])
		var run: float = await _travel(player, (case[0] as Array) + [&"run"], 10, case[1])
		assert_almost_eq(run / walk, RunSettings.MULTIPLIER, 0.05, str(case))


func test_toggle_stays_on_after_the_button_and_through_a_lock() -> void:
	RunSettings.set_toggle(true)
	var player: Player = await _open(STREET)
	var walk: float = await _travel(player, [&"move_right"], 10)
	Input.action_press(&"run")
	await physics_frames(2)
	Input.action_release(&"run")
	await physics_frames(2)
	assert_almost_eq(await _travel(player, [&"move_right"], 10) / walk, RunSettings.MULTIPLIER, 0.05, "on")
	player.lock_controls(&"test")
	await physics_frames(3)
	player.unlock_controls(&"test")
	assert_almost_eq(await _travel(player, [&"move_right"], 10) / walk, RunSettings.MULTIPLIER, 0.05, "still on after a dialogue")


func test_rooms_and_scripted_moments_keep_their_pace() -> void:
	var player: Player = await _open(INSIDE)
	assert_true(not player.can_run)
	Input.action_press(&"run")
	Input.action_press(&"move_left")
	await physics_frames(3)
	assert_almost_eq(player.velocity.length(), player.move_speed, 0.1)


func test_the_run_button_can_be_rebound_but_not_onto_a_confirm() -> void:
	var confirm := InputEventJoypadButton.new()
	confirm.button_index = JOY_BUTTON_A
	assert_true(not RunSettings.rebind(confirm), "A confirms menus")
	var stick := InputEventJoypadButton.new()
	stick.button_index = JOY_BUTTON_LEFT_STICK
	assert_true(RunSettings.rebind(stick))
	RunSettings.toggle = true
	RunSettings.save()
	RunSettings.reset()
	RunSettings.ensure_loaded()
	assert_eq(RunSettings.button, JOY_BUTTON_LEFT_STICK, "kept")
	assert_true(RunSettings.toggle)
	assert_true(InputMap.action_has_event(&"run", stick))
