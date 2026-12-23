class_name GrayboxLevel
extends Level
## A development graybox of a neighborhood not yet built (ADR 0032): the real
## street order inside James's approved boundaries, flat blocks for everything
## else, and no people, shops or story. Reached only from the developer picker
## (debug builds); Cancel goes back to it.

const PICKER: String = "res://src/debug/graybox_picker.tscn"


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"cancel"):
		return
	if neighborhood_map != null and neighborhood_map.is_open():
		return
	get_viewport().set_input_as_handled()
	get_tree().change_scene_to_file.call_deferred(PICKER)
