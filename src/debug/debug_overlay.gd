class_name DebugOverlay
extends CanvasLayer
## On-screen readout for testing the controller: facing, velocity, position
## and which input device was used last. Toggle with F3 or the gamepad Back
## button; the toggle also shows or hides every node in the "debug_only"
## group (such as map reference labels). Development aid only.
##
## In debug builds F4 opens the [SoundtrackPanel] for auditioning music. It
## isn't created at all in release builds.

@export var player: Player

var _last_device: String = "none"
var _last_interaction: String = "none"
## Null in release builds.
var soundtrack_panel: CanvasLayer

@onready var _label: Label = %Label


func _ready() -> void:
	if is_instance_valid(player):
		player.interacted.connect(_on_player_interacted)
	if OS.is_debug_build():
		# Loaded by path so release builds never touch the panel's code.
		soundtrack_panel = (load("res://src/debug/soundtrack_panel.gd") as GDScript).new() as CanvasLayer
		soundtrack_panel.name = "SoundtrackPanel"
		add_child(soundtrack_panel)
	# Deferred so nodes later in the scene have joined the group.
	_sync_debug_nodes.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	# The pad's Back button must do nothing for a player: the overlay and the
	# map's development labels exist in debug builds only.
	if event.is_action_pressed(&"debug_toggle_overlay") and OS.is_debug_build():
		toggle()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"debug_toggle_music") and soundtrack_panel != null:
		soundtrack_panel.visible = not soundtrack_panel.visible
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		_last_device = "keyboard"
	elif event is InputEventJoypadButton:
		_last_device = "gamepad"
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.25:
		_last_device = "gamepad"


## Shows or hides the overlay and every "debug_only" node with it.
func toggle() -> void:
	visible = not visible
	_sync_debug_nodes()


func _sync_debug_nodes() -> void:
	get_tree().call_group(&"debug_only", &"set_visible", visible)


func _process(_delta: float) -> void:
	if not visible or not is_instance_valid(player):
		return
	_label.text = "facing %s  speed %d\npos %d,%d  input %s  pads %d\ninteracted %s\nHP %d/%d  SP %d/%d  $%d.%02d" % [
		Direction8.name_of(player.get_facing_index()),
		roundi(player.velocity.length()),
		roundi(player.global_position.x),
		roundi(player.global_position.y),
		_last_device,
		Input.get_connected_joypads().size(),
		_last_interaction,
		GameState.player.health, GameState.player.get_max_health(),
		GameState.player.stamina, GameState.player.get_max_stamina(),
		GameState.money / 100, GameState.money % 100,
	]
	var scene: Node = get_tree().current_scene
	_label.text += "\n" + Diagnostics.text(scene.scene_file_path if scene != null else "")
	if soundtrack_panel != null:
		_label.text += "\nF4 soundtrack"


func _on_player_interacted(target: Interactable) -> void:
	_last_interaction = String(target.get_parent().name if target.name == &"Interactable" else target.name)
