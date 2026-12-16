class_name PressGuard
extends RefCounted
## Makes sure one button press is acted on once, by one menu. A menu arms
## the guard when it opens or acts; the next press only counts after the
## button was let go. Call [method take] once per physics frame.

var _held: Dictionary[StringName, bool] = {}


## Ignores [param action] until it has been released. A press let go in this
## same frame still reads as "just pressed", so that counts as held too.
func arm(action: StringName) -> void:
	_held[action] = Input.is_action_pressed(action) or Input.is_action_just_pressed(action)


## True on a fresh press of [param action]; arms the guard again when it is.
func take(action: StringName) -> bool:
	var fresh: bool = not _held.get(action, false) and Input.is_action_just_pressed(action)
	if _held.get(action, false) and not Input.is_action_pressed(action):
		_held[action] = false
	if fresh:
		_held[action] = true
	return fresh
