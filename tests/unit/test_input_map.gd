extends TestCase

const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]


func test_move_actions_have_keyboard_dpad_and_stick() -> void:
	for action: StringName in MOVE_ACTIONS:
		assert_true(InputMap.has_action(action), "missing action %s" % action)
		var keys: int = 0
		var buttons: int = 0
		var axes: int = 0
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				keys += 1
			elif event is InputEventJoypadButton:
				buttons += 1
			elif event is InputEventJoypadMotion:
				axes += 1
		assert_eq(keys, 2, "%s keys (WASD + arrow)" % action)
		assert_eq(buttons, 1, "%s d-pad" % action)
		assert_eq(axes, 1, "%s left stick" % action)
