class_name ListMenu
extends CanvasLayer
## A boxed list with a cursor, for shops and the item menu. Builds its own
## controls. Locks the player while open. Up and down move the cursor,
## interact picks, cancel closes.
##
## Subclasses fill it with [method show_list] and react in [method _on_pick].

signal opened
signal closed

const CURSOR: String = "> "
const FONT_SIZE: int = 12

## Locked while the menu is open. Wired by the level.
@export var player: Player

var _options: PackedStringArray = []
var _selected: int = 0
var _open: bool = false
var _guard := PressGuard.new()

var _title: Label
var _list: VBoxContainer
var _footer: Label
var _message: Label


func _init() -> void:
	layer = 60
	visible = false
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(300, 0)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.11, 0.32, 0.95)
	style.set_border_width_all(2)
	style.border_color = Color(0.92, 0.92, 0.96)
	style.set_corner_radius_all(3)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override(&"panel", style)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 4)
	panel.add_child(box)
	_title = _label(Color(1, 0.88, 0.45))
	box.add_child(_title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 0)
	box.add_child(_list)
	_message = _label(Color(0.75, 0.9, 1))
	box.add_child(_message)
	_footer = _label(Color(0.8, 0.8, 0.85))
	box.add_child(_footer)


func is_open() -> bool:
	return _open


func get_selected() -> int:
	return _selected


func get_options() -> PackedStringArray:
	return _options


func get_message() -> String:
	return _message.text


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	closed.emit()
	# Hand control back a tick later so the closing press does nothing else.
	await get_tree().physics_frame
	if is_instance_valid(player) and not _open:
		player.unlock_controls(_lock_name())


func _physics_process(_delta: float) -> void:
	if not _open:
		return
	var pick: bool = _guard.take(&"interact")
	var cancel: bool = _guard.take(&"cancel")
	if Input.is_action_just_pressed(&"move_down"):
		_move(1)
	elif Input.is_action_just_pressed(&"move_up"):
		_move(-1)
	if cancel:
		close()
	elif pick and not _options.is_empty():
		_on_pick(_selected)


## Opens the menu (if needed) showing [param options].
func show_list(title: String, options: PackedStringArray, footer: String = "") -> void:
	_title.text = title
	_footer.text = footer
	_footer.visible = not footer.is_empty()
	_options = options
	for child: Node in _list.get_children():
		child.free()
	for option: String in options:
		_list.add_child(_label(Color.WHITE))
	_select(clampi(_selected, 0, maxi(options.size() - 1, 0)))
	if not _open:
		_open = true
		_selected = 0
		_select(0)
		set_message("")
		_guard.arm(&"interact")
		_guard.arm(&"cancel")
		_guard.arm(&"menu_open")
		if is_instance_valid(player):
			player.lock_controls(_lock_name())
		visible = true
		opened.emit()


func set_message(text: String) -> void:
	_message.text = text
	_message.visible = not text.is_empty()


## Called when the player picks option [param index].
func _on_pick(_index: int) -> void:
	pass


func _move(step: int) -> void:
	if not _options.is_empty():
		_select(wrapi(_selected + step, 0, _options.size()))


func _select(index: int) -> void:
	_selected = index
	for i: int in _list.get_child_count():
		(_list.get_child(i) as Label).text = (CURSOR if i == _selected else "  ") + _options[i]


func _lock_name() -> StringName:
	return StringName("menu_%d" % get_instance_id())


func _label(color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	label.add_theme_color_override(&"font_color", color)
	return label
