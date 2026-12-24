class_name QueensPicker
extends Control
## Developer-only shortcut into the neighborhoods outside Whitestone, from the
## map button on the title screen, without driving there. Up and down choose,
## Interact walks in, Cancel goes back.

const PATH: String = "res://src/debug/queens_picker.tscn"
const TITLE_SCENE: String = "res://src/ui/title_screen.tscn"

var buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var list := VBoxContainer.new()
	list.set_anchors_and_offsets_preset(PRESET_CENTER)
	list.grow_horizontal = GROW_DIRECTION_BOTH
	list.grow_vertical = GROW_DIRECTION_BOTH
	add_child(list)
	var heading := Label.new()
	heading.text = "NEIGHBORHOODS · development only"
	list.add_child(heading)
	for hood: Neighborhood in Neighborhood.get_all():
		if hood.id == &"whitestone":
			continue
		var button := Button.new()
		button.text = hood.display_name
		button.pressed.connect(enter.bind(hood))
		list.add_child(button)
		buttons.append(button)
	if not buttons.is_empty():
		buttons[0].grab_focus()


## A fresh game state, so nothing walked here touches the story, then in.
func enter(hood: Neighborhood) -> void:
	var at: Dictionary = hood.arrival()
	var scene: String = hood.maps[at["map"]]["scene"]
	GameState.reset()
	GameState.set_location(scene, StringName(String(at["spawn"])))
	get_tree().change_scene_to_file.call_deferred(scene)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)
	elif event.is_action_pressed(&"interact"):
		var focused: Button = get_viewport().gui_get_focus_owner() as Button
		if focused != null:
			get_viewport().set_input_as_handled()
			focused.pressed.emit()
