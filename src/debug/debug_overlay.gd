class_name DebugOverlay
extends CanvasLayer
## On-screen readout for testing the controller: facing, velocity, position
## and which input device was used last. Toggle with F3 or the gamepad Back
## button. Development aid only; not part of the game UI.

@export var player: Player

var _last_device: String = "none"

@onready var _label: Label = %Label


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle_overlay"):
		visible = not visible
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		_last_device = "keyboard"
	elif event is InputEventJoypadButton:
		_last_device = "gamepad"
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.25:
		_last_device = "gamepad"


func _process(_delta: float) -> void:
	if not visible or not is_instance_valid(player):
		return
	_label.text = "facing %s  speed %d\npos %d,%d  input %s  pads %d" % [
		Direction8.name_of(player.get_facing_index()),
		roundi(player.velocity.length()),
		roundi(player.global_position.x),
		roundi(player.global_position.y),
		_last_device,
		Input.get_connected_joypads().size(),
	]
