class_name InteractPrompt
extends CanvasLayer
## The contextual "what can I do here" prompt: a button glyph and a verb
## ("E Check", "A Talk") that floats just above whatever Sergio would use if
## the interact button were pressed now. It replaces the always-on labels the
## placeholder props used to wear, so the house reads as a home and its
## details are found by walking up to them.
##
## Asks [method Player.find_interact_target] every frame, so it shows exactly
## when a press would work: in reach, faced (or point-blank), enabled, and
## the player free to act. Gone the moment any of that stops being true,
## including while a dialogue, menu or scripted move holds the controls.
##
## The glyph follows the last device used: keyboard shows the interact key,
## a gamepad shows its bottom face button. [Level] adds one to every level.

## Keeps the prompt clear of the screen edges, in canvas pixels.
const MARGIN: float = 4.0
## Gap between the top of the target and the bottom of the prompt.
const LIFT: float = 3.0
## Sergio's drawn body around his feet (48 x 64 sheets), used to keep the
## prompt off him when the object is just south of him.
const PLAYER_BODY: Rect2 = Rect2(-14.0, -60.0, 28.0, 60.0)

## Bottom face button label per pad family. Godot's button 0.
const PAD_GLYPHS: Dictionary[String, String] = {
	"playstation": "X",
	"nintendo": "B",
	"xbox": "A",
}

## The same navy and off-white as the [DialogueBox], so every piece of the
## exploration UI reads as one set.
const BOX_COLOR: Color = Color(0.09, 0.11, 0.32, 0.92)
const BORDER_COLOR: Color = Color(0.92, 0.92, 0.96, 1.0)
const KEY_COLOR: Color = Color(0.92, 0.92, 0.96, 1.0)
const KEY_TEXT_COLOR: Color = Color(0.09, 0.11, 0.32, 1.0)
const TEXT_COLOR: Color = Color(1.0, 1.0, 1.0, 1.0)
const FONT_SIZE: int = 8

@export var player: Player

## True after a gamepad was the last thing touched. Static: every level makes
## its own prompt, and the device outlives them.
static var using_gamepad: bool = false
## What the prompt points at right now, or null (for tests and the overlay).
var target: Interactable

var _panel: PanelContainer
var _key: Label
var _verb: Label


func _ready() -> void:
	layer = 40
	_build()
	_panel.visible = false


func _input(event: InputEvent) -> void:
	note_input(event)


## Records which device [param event] came from.
static func note_input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		using_gamepad = false
	elif event is InputEventJoypadButton:
		using_gamepad = true
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.4:
		using_gamepad = true


func _process(_delta: float) -> void:
	refresh()


## Re-reads the target and places the prompt. Called every frame; tests call
## it straight after moving the player.
func refresh() -> void:
	target = _current_target()
	if target == null:
		_panel.visible = false
		return
	_key.text = glyph()
	_verb.text = target.get_prompt_verb()
	_panel.reset_size()
	_panel.position = _place(_panel.get_combined_minimum_size())
	_panel.visible = true


func is_showing() -> bool:
	return _panel != null and _panel.visible


## The text on the button cap for the current device.
func glyph() -> String:
	return interact_glyph()


## [method glyph] for screens without a prompt.
static func interact_glyph() -> String:
	if not using_gamepad:
		return key_name(&"interact")
	return PAD_GLYPHS[pad_family()]


## "playstation", "nintendo" or "xbox" (anything else), for button names.
static func pad_family() -> String:
	var pads: Array[int] = Input.get_connected_joypads()
	var pad_name: String = Input.get_joy_name(pads[0]).to_lower() if not pads.is_empty() else ""
	if pad_name.begins_with("ps") or " ps" in pad_name or "playstation" in pad_name \
			or "dualshock" in pad_name or "dualsense" in pad_name or "sony" in pad_name:
		return "playstation"
	if "nintendo" in pad_name or "switch" in pad_name or "joy-con" in pad_name:
		return "nintendo"
	return "xbox"


## Shown text, for tests: "E Check".
func get_text() -> String:
	return "%s %s" % [_key.text, _verb.text] if is_showing() else ""


func _current_target() -> Interactable:
	if not is_instance_valid(player) or not player.is_inside_tree() or not player.is_visible_in_tree():
		return null
	if not player.controls_enabled or get_tree().paused:
		return null
	var found: Interactable = player.find_interact_target()
	if found == null or not found.enabled or not found.is_visible_in_tree():
		return null
	return found


## Top-left of the prompt in screen pixels: centred above the target, moved
## above Sergio's head instead if it would cover him, and kept on screen.
func _place(size: Vector2) -> Vector2:
	var to_screen: Transform2D = player.get_viewport().get_canvas_transform()
	var anchor: Vector2 = to_screen * target.get_prompt_anchor()
	var rect := Rect2(anchor - Vector2(size.x / 2.0, size.y + LIFT), size)
	var body := Rect2(to_screen * (player.global_position + PLAYER_BODY.position), PLAYER_BODY.size)
	if rect.intersects(body):
		var head: Vector2 = to_screen * (player.global_position + Vector2(0.0, PLAYER_BODY.position.y))
		rect.position = head - Vector2(size.x / 2.0, size.y + LIFT)
	var screen: Vector2 = player.get_viewport().get_visible_rect().size
	rect.position.x = clampf(rect.position.x, MARGIN, screen.x - size.x - MARGIN)
	rect.position.y = clampf(rect.position.y, MARGIN, screen.y - size.y - MARGIN)
	return rect.position.round()


## The first key bound to [param action].
static func key_name(action: StringName) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		var key: InputEventKey = event as InputEventKey
		if key != null:
			var code: Key = key.physical_keycode if key.keycode == KEY_NONE else key.keycode
			return OS.get_keycode_string(code)
	return "?"


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.name = "Prompt"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = BOX_COLOR
	box.border_color = BORDER_COLOR
	box.set_border_width_all(1)
	box.set_corner_radius_all(2)
	box.content_margin_left = 2
	box.content_margin_right = 4
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	_panel.add_theme_stylebox_override(&"panel", box)
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(row)
	_key = Label.new()
	_key.name = "Key"
	var cap := StyleBoxFlat.new()
	cap.bg_color = KEY_COLOR
	cap.set_corner_radius_all(2)
	cap.content_margin_left = 2
	cap.content_margin_right = 2
	_key.add_theme_stylebox_override(&"normal", cap)
	_key.add_theme_color_override(&"font_color", KEY_TEXT_COLOR)
	_key.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_key)
	_verb = Label.new()
	_verb.name = "Verb"
	_verb.add_theme_color_override(&"font_color", TEXT_COLOR)
	_verb.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_verb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_verb)
