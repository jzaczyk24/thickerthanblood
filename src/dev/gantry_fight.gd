extends Control
## One finale fight from the development selector (GP01): a preset party, the
## chosen movement, with or without the conversation. Touches no save.

const FINALE: String = "res://src/levels/gantry/gantry_finale.tscn"
const SELECT: String = "res://src/dev/dev_select.tscn"

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")

var finale: GantryFinale


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	finale = (load(FINALE) as PackedScene).instantiate() as GantryFinale
	finale.preset = GantrySetup.load_preset(&"main_story")
	finale.start_phase = Slices.gantry_movement
	finale.skip_dialogue = not Slices.gantry_whole
	finale.done.connect(_on_done)
	add_child(finale)


func _on_done(_result: StringName) -> void:
	MusicManager.stop(0.5)
	get_tree().change_scene_to_file.call_deferred(SELECT)
