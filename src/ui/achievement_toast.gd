class_name AchievementToast
extends CanvasLayer
## "ACHIEVEMENT UNLOCKED" in the top corner when an achievement flag is set.
## Added to every level by [Level], so it works wherever it happens. It only
## listens: unlocking is [method Achievements.unlock].

const SHOWN_FOR: float = 3.6
const PAPER := Color("#ffebcc")
const GOLD := Color("#ffb36b")

## Names shown so far (newest last), for tests.
var shown: Array[String] = []
var _panel: PanelContainer
var _head: Label
var _body: Label
var _tween: Tween


func _init() -> void:
	layer = 70
	name = "AchievementToast"
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.offset_left = -228
	_panel.offset_right = -8
	_panel.offset_top = 8
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.14, 0.92)
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_content_margin_all(6)
	_panel.add_theme_stylebox_override(&"panel", style)
	var box := VBoxContainer.new()
	_head = Label.new()
	_head.add_theme_font_size_override(&"font_size", 9)
	_head.add_theme_color_override(&"font_color", GOLD)
	_body = Label.new()
	_body.add_theme_font_size_override(&"font_size", 11)
	_body.add_theme_color_override(&"font_color", PAPER)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_head)
	box.add_child(_body)
	_panel.add_child(box)
	add_child(_panel)


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag)


func _exit_tree() -> void:
	if GameState.flag_changed.is_connected(_on_flag):
		GameState.flag_changed.disconnect(_on_flag)


func is_showing() -> bool:
	return _panel.visible


func _on_flag(flag: StringName, value: Variant) -> void:
	if not String(flag).begins_with(Achievements.PREFIX) or not FlagGate.truthy(value):
		return
	var data: AchievementData = Achievements.find(StringName(String(flag).substr(Achievements.PREFIX.length())))
	if data == null:
		return
	shown.append(data.display_name)
	_head.text = "ACHIEVEMENT UNLOCKED"
	_body.text = "%s\n%s" % [data.display_name, data.description]
	_panel.visible = true
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(SHOWN_FOR)
	_tween.tween_callback(func() -> void: _panel.visible = false)
