class_name GameOverScreen
extends Control
## Shown after losing a fight; a press goes back to the title (James,
## 2026-12-16). Placeholder look. Plays the Game Over cue once (it is usually
## already playing, started as the fight ended), then silence. Going back to
## the title plays the Return to Title cue, which carries over the scene
## change.

var _guard := PressGuard.new()
var _prompt: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.1, 0.02, 0.03)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override(&"separation", 16)
	add_child(box)
	box.add_child(_label("GAME OVER", 28, Color(0.95, 0.3, 0.3)))
	_prompt = _label(_prompt_text(), 12, Color(0.8, 0.8, 0.85))
	box.add_child(_prompt)
	# The press that closed the fight's result mustn't skip this screen.
	_guard.arm(&"interact")
	MusicManager.play_game_over()


func _input(event: InputEvent) -> void:
	InteractPrompt.note_input(event)
	_prompt.text = _prompt_text()


func _prompt_text() -> String:
	return "Press %s to return to the title" % InteractPrompt.interact_glyph()


func _physics_process(_delta: float) -> void:
	if _guard.take(&"interact"):
		to_title()


func to_title() -> void:
	MusicManager.play_confirmation(MusicManager.config.return_to_title_cue)
	get_tree().change_scene_to_file.call_deferred(GameState.TITLE_SCENE)


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	return label
