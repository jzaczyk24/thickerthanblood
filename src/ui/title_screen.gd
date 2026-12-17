class_name TitleScreen
extends Control
## Placeholder title screen, the first scene: New Game or Quit. Defeat comes
## back here (James, 2026-12-16). Continue joins with saving (task 21).

const OPTIONS: PackedStringArray = ["New Game", "Quit"]
const CURSOR: String = "> "

var _selected: int = 0
var _rows: Array[Label] = []
var _guard := PressGuard.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.06, 0.06, 0.1)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override(&"separation", 6)
	add_child(box)
	box.add_child(_label("Thicker Than Blood", 28, Color(1, 0.88, 0.45)))
	box.add_child(_label("PLACEHOLDER title screen", 12, Color(0.7, 0.7, 0.8)))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 24)
	box.add_child(gap)
	for option: String in OPTIONS:
		var row := _label("", 14, Color.WHITE)
		_rows.append(row)
		box.add_child(row)
	_select(0)
	_guard.arm(&"interact")
	# Temporary title theme (MusicConfig.title_cue). New Game keeps it playing
	# and brings it up to full volume when the street asks for the same cue.
	MusicManager.play_title()


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"move_down"):
		_select(wrapi(_selected + 1, 0, OPTIONS.size()))
	elif Input.is_action_just_pressed(&"move_up"):
		_select(wrapi(_selected - 1, 0, OPTIONS.size()))
	if _guard.take(&"interact"):
		choose(_selected)


func get_selected() -> int:
	return _selected


## 0 starts a new game, 1 quits.
func choose(index: int) -> void:
	match index:
		0:
			GameState.reset()
			get_tree().change_scene_to_file.call_deferred(GameState.FIRST_LEVEL)
		1:
			get_tree().quit()


func _select(index: int) -> void:
	_selected = index
	for i: int in _rows.size():
		_rows[i].text = (CURSOR if i == _selected else "  ") + OPTIONS[i]


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	return label
