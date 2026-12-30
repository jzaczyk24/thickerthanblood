extends SceneTree
## Writes the project's input actions into project.godot.
##
## Keeping the bindings in code makes them reviewable in diffs and easy to
## regenerate. Run from the project root:
##   godot --headless --path . -s res://tools/setup_input_map.gd

const STICK_DEADZONE: float = 0.25
const DEFAULT_DEADZONE: float = 0.5


func _initialize() -> void:
	_set_action(&"move_left", STICK_DEADZONE, [
		_key(KEY_A), _key(KEY_LEFT),
		_joy_button(JOY_BUTTON_DPAD_LEFT), _joy_axis(JOY_AXIS_LEFT_X, -1.0),
	])
	_set_action(&"move_right", STICK_DEADZONE, [
		_key(KEY_D), _key(KEY_RIGHT),
		_joy_button(JOY_BUTTON_DPAD_RIGHT), _joy_axis(JOY_AXIS_LEFT_X, 1.0),
	])
	_set_action(&"move_up", STICK_DEADZONE, [
		_key(KEY_W), _key(KEY_UP),
		_joy_button(JOY_BUTTON_DPAD_UP), _joy_axis(JOY_AXIS_LEFT_Y, -1.0),
	])
	_set_action(&"move_down", STICK_DEADZONE, [
		_key(KEY_S), _key(KEY_DOWN),
		_joy_button(JOY_BUTTON_DPAD_DOWN), _joy_axis(JOY_AXIS_LEFT_Y, 1.0),
	])
	_set_action(&"interact", DEFAULT_DEADZONE, [
		_key(KEY_E), _key(KEY_SPACE), _key(KEY_ENTER), _joy_button(JOY_BUTTON_A),
	])
	_set_action(&"cancel", DEFAULT_DEADZONE, [
		_key(KEY_ESCAPE), _key(KEY_BACKSPACE), _joy_button(JOY_BUTTON_B),
	])
	_set_action(&"menu_open", DEFAULT_DEADZONE, [
		_key(KEY_TAB), _key(KEY_ESCAPE), _joy_button(JOY_BUTTON_START),
	])
	# Walking the neighborhood: run while held, or as a toggle (RunSettings).
	# The right shoulder is free on foot; menus and combat use it for their own
	# things and nothing confirms with it.
	_set_action(&"run", DEFAULT_DEADZONE, [
		_key(KEY_SHIFT), _joy_button(JOY_BUTTON_RIGHT_SHOULDER),
	])
	# James, 2026-12-29: holding B while walking also runs. On foot B has no
	# other job; menus read it as cancel while the player stands still.
	_set_action(&"run_hold", DEFAULT_DEADZONE, [
		_joy_button(JOY_BUTTON_B),
	])
	# Traveling party (Party 01): previous and next leader while walking. The
	# right shoulder is run, so these are the triggers; Q and R match the menus'
	# member keys, which only the menus listen to.
	_set_action(&"leader_prev", DEFAULT_DEADZONE, [
		_key(KEY_Q), _joy_axis(JOY_AXIS_TRIGGER_LEFT, 1.0),
	])
	_set_action(&"leader_next", DEFAULT_DEADZONE, [
		_key(KEY_R), _joy_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0),
	])
	_set_action(&"map_open", DEFAULT_DEADZONE, [
		_key(KEY_M), _joy_button(JOY_BUTTON_Y),
	])
	# Combat only (ADR 0037): cycles which ready party member you command.
	# Shares Tab with menu_open, which only the walking menus listen to.
	_set_action(&"battle_switch", DEFAULT_DEADZONE, [
		_key(KEY_TAB), _joy_button(JOY_BUTTON_RIGHT_SHOULDER),
	])
	_set_action(&"debug_toggle_overlay", DEFAULT_DEADZONE, [
		_key(KEY_F3), _joy_button(JOY_BUTTON_BACK),
	])
	_set_action(&"debug_toggle_music", DEFAULT_DEADZONE, [
		_key(KEY_F4),
	])
	var err: Error = ProjectSettings.save()
	print("Input map saved: ", error_string(err))
	quit(0 if err == OK else 1)


func _set_action(action: StringName, deadzone: float, events: Array[InputEvent]) -> void:
	ProjectSettings.set_setting("input/%s" % action, {"deadzone": deadzone, "events": events})


## Physical keycodes so WASD stays in the same place on AZERTY and other layouts.
func _key(physical: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = physical
	return event


func _joy_button(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.device = -1
	event.button_index = button
	return event


func _joy_axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.device = -1
	event.axis = axis
	event.axis_value = value
	return event
