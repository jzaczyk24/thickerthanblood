class_name RunSettings
extends RefCounted
## How running on foot works (Whitestone 09): hold or toggle, and which button.
## Kept in user://settings.cfg beside the other settings, and applied to the
## [code]run[/code] action.

const SETTINGS_PATH: String = "user://settings.cfg"
const SECTION: String = "controls"
const ACTION: StringName = &"run"
## Starting point for playtesting, against walking speed.
const MULTIPLIER: float = 1.6
## Buttons that already mean something on foot can't be taken for running.
const TAKEN_BUTTONS: Array[int] = [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_Y, JOY_BUTTON_BACK,
		JOY_BUTTON_START, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
const TAKEN_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down",
		&"interact", &"cancel", &"menu_open", &"map_open"]

## Overridable so tests leave the player's settings alone; empty saves nothing.
static var path: String = SETTINGS_PATH
static var toggle: bool = false
## Whether toggle mode is currently running. Kept across doors and maps.
static var toggled_on: bool = false
static var button: JoyButton = JOY_BUTTON_RIGHT_SHOULDER
static var key: Key = KEY_SHIFT
static var _loaded: bool = false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var file := ConfigFile.new()
	if not path.is_empty() and file.load(path) == OK:
		toggle = bool(file.get_value(SECTION, "run_toggle", false))
		button = int(file.get_value(SECTION, "run_button", JOY_BUTTON_RIGHT_SHOULDER)) as JoyButton
		key = int(file.get_value(SECTION, "run_key", KEY_SHIFT)) as Key
	apply()


## Forgets what was read, so the next [method ensure_loaded] reads again.
static func reset() -> void:
	_loaded = false
	toggle = false
	toggled_on = false
	button = JOY_BUTTON_RIGHT_SHOULDER
	key = KEY_SHIFT
	apply()


static func save() -> void:
	if path.is_empty():
		return
	var file := ConfigFile.new()
	file.load(path)  # Keep other sections; missing is fine.
	file.set_value(SECTION, "run_toggle", toggle)
	file.set_value(SECTION, "run_button", button)
	file.set_value(SECTION, "run_key", key)
	file.save(path)


static func set_toggle(value: bool) -> void:
	toggle = value
	toggled_on = false
	save()


## Binds [param event] (a pad button or a key) to running. False if that
## control already does something on foot.
static func rebind(event: InputEvent) -> bool:
	var pad: InputEventJoypadButton = event as InputEventJoypadButton
	var pressed_key: InputEventKey = event as InputEventKey
	if pad != null and not TAKEN_BUTTONS.has(pad.button_index):
		button = pad.button_index
	elif pressed_key != null and not TAKEN_ACTIONS.any(func(action: StringName) -> bool:
			return pressed_key.is_action(action)):
		key = pressed_key.physical_keycode if pressed_key.physical_keycode != KEY_NONE else pressed_key.keycode
	else:
		return false
	apply()
	save()
	return true


static func apply() -> void:
	InputMap.action_erase_events(ACTION)
	var on_key := InputEventKey.new()
	on_key.physical_keycode = key
	InputMap.action_add_event(ACTION, on_key)
	var on_pad := InputEventJoypadButton.new()
	on_pad.device = -1
	on_pad.button_index = button
	InputMap.action_add_event(ACTION, on_pad)


static func button_name() -> String:
	match button:
		JOY_BUTTON_LEFT_SHOULDER:
			return "Left shoulder"
		JOY_BUTTON_RIGHT_SHOULDER:
			return "Right shoulder"
		JOY_BUTTON_LEFT_STICK:
			return "Left stick click"
		JOY_BUTTON_RIGHT_STICK:
			return "Right stick click"
		JOY_BUTTON_X:
			return "Left face button"
	return "Button %d" % button


static func key_name() -> String:
	return OS.get_keycode_string(key)
