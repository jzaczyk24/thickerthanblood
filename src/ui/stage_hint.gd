class_name StageHint
extends CanvasLayer
## A short instruction across the top of the screen for a story beat: what
## the current step wants, or why the obvious thing didn't work. Never takes
## input and never stays on as a quest marker: a hint is either timed or
## cleared by the director when its step ends.
##
## The words come from data/dialogue/prologue_hints.txt. [code]{interact}[/code]
## and [code]{move}[/code] become the button names of the device last used,
## the same way the [InteractPrompt] picks its glyph.

const FONT_SIZE: int = 10

## Read for the current device and interact glyph.
var prompt: InteractPrompt
## Hides the hint while a conversation is up.
var dialogue_box: DialogueBox

var _panel: PanelContainer
var _label: Label
var _text: String = ""
var _seconds_left: float = 0.0


func _ready() -> void:
	layer = 39
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = InteractPrompt.BOX_COLOR
	box.border_color = InteractPrompt.BORDER_COLOR
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	box.set_content_margin_all(3)
	box.content_margin_left = 8
	box.content_margin_right = 8
	_panel.add_theme_stylebox_override(&"panel", box)
	_panel.visible = false
	add_child(_panel)
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_label.add_theme_color_override(&"font_color", InteractPrompt.TEXT_COLOR)
	_panel.add_child(_label)


## Shows [param text]. With [param seconds] 0 it stays until [method clear].
func show_text(text: String, seconds: float = 0.0) -> void:
	_text = text
	_seconds_left = seconds
	_refresh()


func clear() -> void:
	_text = ""
	_refresh()


## What the hint says now, "" when none is up.
func get_text() -> String:
	return "" if _text.is_empty() else _resolve(_text)


func _process(delta: float) -> void:
	if _seconds_left > 0.0:
		_seconds_left -= delta
		if _seconds_left <= 0.0:
			_text = ""
	_refresh()


func _refresh() -> void:
	_panel.visible = not _text.is_empty() and (dialogue_box == null or not dialogue_box.is_open())
	if not _panel.visible:
		return
	_label.text = _resolve(_text)
	_panel.reset_size()
	var screen: Vector2 = _panel.get_viewport_rect().size
	_panel.position = Vector2((screen.x - _panel.get_combined_minimum_size().x) / 2.0, 8.0).round()


func _resolve(text: String) -> String:
	var pad: bool = prompt != null and prompt.using_gamepad
	var button: String = prompt.glyph() if prompt != null else "E"
	return text.replace("{interact}", button).replace("{move}", "stick or D-pad" if pad else "WASD or arrows")
