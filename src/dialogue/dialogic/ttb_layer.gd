@tool
extends DialogicLayoutLayer
## The game's look for Dialogic timelines: the same panel, sizes and portraits
## as [DialogueBox]. The nodes Dialogic writes into are in the scene; this adds
## the portrait, the choice cursor and the keys Dialogic doesn't read itself.

const CHOICE_BUTTONS: int = 8

@onready var _portrait: TextureRect = %Portrait
@onready var _choices: VBoxContainer = %Choices


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	for i: int in CHOICE_BUTTONS:
		_add_choice_button()
	Dialogic.Text.text_started.connect(_on_text_started)


func _add_choice_button() -> void:
	var button := DialogicNode_ChoiceButton.new()
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	button.add_theme_font_size_override(&"font_size", 12)
	button.add_theme_color_override(&"font_focus_color", Color(1, 0.88, 0.45))
	for style: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	_choices.add_child(button)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if not focused is DialogicNode_ChoiceButton:
		return
	# Space, Enter and the pad's A already press a button; E only "interacts".
	if event.is_action_pressed(&"interact") and not event.is_action(&"ui_accept"):
		Dialogic.Choices.select_focused_choice()
	elif event.is_action_pressed(&"move_down") and not event.is_action(&"ui_down"):
		_move_focus(focused, 1)
	elif event.is_action_pressed(&"move_up") and not event.is_action(&"ui_up"):
		_move_focus(focused, -1)


func _move_focus(from: Control, step: int) -> void:
	var shown: Array[Node] = _choices.get_children().filter(
		func(child: Node) -> bool: return (child as Control).visible)
	if not shown.is_empty():
		(shown[wrapi(shown.find(from) + step, 0, shown.size())] as Control).grab_focus()


func _on_text_started(info: Dictionary) -> void:
	var character: DialogicCharacter = info.get("character") as DialogicCharacter
	var speaker: String = character.get_display_name_translated() if character != null else ""
	var mood: String = str(info.get("portrait", ""))
	var prefix: String = DialoguePortraits.PARTY_2002.get(speaker.to_lower(), "")
	_portrait.texture = null
	for candidate: String in [mood, "neutral"]:
		var path: String = prefix + candidate.to_lower() + ".png"
		if not prefix.is_empty() and not candidate.is_empty() and ResourceLoader.exists(path):
			_portrait.texture = load(path)
			break
	_portrait.visible = _portrait.texture != null
