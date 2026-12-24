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
## The native screen; the panel stays [constant SCREEN_MARGIN] inside it.
const SCREEN := Vector2(640, 360)
const SCREEN_MARGIN: float = 8.0
const PANEL_PADDING: float = 10.0
const SEPARATION: int = 4
## Width of the panel's contents.
const MIN_WIDTH: float = 280.0
const MAX_WIDTH: float = 600.0
## Rows shown at once; a longer list scrolls. A tall footer takes rows away,
## never below [constant MIN_ROWS].
const MAX_ROWS: int = 10
const MIN_ROWS: int = 4
const MORE_UP: String = "  ↑ more"
const MORE_DOWN: String = "  ↓ more"

## Locked while the menu is open. Wired by the level.
@export var player: Player

var _options: PackedStringArray = []
var _selected: int = 0
var _open: bool = false
var _guard := PressGuard.new()

## First row in the window.
var _first: int = 0

var _box: VBoxContainer
var _more_up: Label
var _more_down: Label
var _title: Label
var _list: VBoxContainer
var _footer: Label
var _message: Label


func _init() -> void:
	layer = 60
	visible = false
	_build()


## Builds the controls; a menu with its own look overrides it (and
## [method _layout], [method _select]).
func _build() -> void:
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
	style.set_content_margin_all(PANEL_PADDING)
	panel.add_theme_stylebox_override(&"panel", style)
	add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override(&"separation", SEPARATION)
	panel.add_child(_box)
	_title = _label(Color(1, 0.88, 0.45))
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(_title)
	_more_up = _label(Color(0.8, 0.8, 0.85))
	_more_up.visible = false
	_box.add_child(_more_up)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override(&"separation", 0)
	_box.add_child(_list)
	_more_down = _label(Color(0.8, 0.8, 0.85))
	_more_down.visible = false
	_box.add_child(_more_down)
	_message = _label(Color(0.75, 0.9, 1))
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(_message)
	_footer = _label(Color(0.8, 0.8, 0.85))
	_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(_footer)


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
		var row: Label = _label(Color.WHITE)
		row.clip_text = true
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_list.add_child(row)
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
	_layout()


## The text under the list; hidden when empty.
func set_footer(text: String) -> void:
	_footer.text = text
	_footer.visible = not text.is_empty()
	_layout()


## The indices of the rows showing now.
func get_visible_rows() -> PackedInt32Array:
	var shown := PackedInt32Array()
	for i: int in _list.get_child_count():
		if (_list.get_child(i) as Label).visible:
			shown.append(i)
	return shown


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
	_layout()


## Fits the panel on screen: sizes it to its text, windows the rows around
## the cursor and cuts a footer too tall to fit.
func _layout() -> void:
	var font: Font = _title.get_theme_font(&"font")
	var line: float = ceilf(font.get_height(FONT_SIZE))
	var spacing: float = _footer.get_theme_constant(&"line_spacing")
	var widest: float = MIN_WIDTH
	var texts := PackedStringArray([_title.text, _footer.text, _message.text])
	for option: String in _options:
		texts.append(CURSOR + option)
	for text: String in texts:
		for part: String in text.split("\n"):
			widest = maxf(widest, ceilf(font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x) + 2.0)
	var width: float = minf(widest, MAX_WIDTH)
	_box.custom_minimum_size.x = width

	var room: float = SCREEN.y - 2.0 * (SCREEN_MARGIN + PANEL_PADDING)
	for label: Label in [_title, _message]:
		if label == _title or label.visible:
			var lines: int = _line_count(font, label.text, width)
			room -= lines * line + (lines - 1) * spacing + SEPARATION
	var footer_lines: int = _line_count(font, _footer.text, width) if _footer.visible else 0
	var footer_height: float = footer_lines * (line + spacing) + SEPARATION if footer_lines > 0 else 0.0

	var count: int = _list.get_child_count()
	var indicators: float = 2.0 * (line + SEPARATION)
	var rows: int = mini(count, MAX_ROWS)
	var fit: int = floori((room - footer_height - (indicators if count > MIN_ROWS else 0.0)) / line)
	rows = mini(rows, maxi(fit, MIN_ROWS))
	var scrolling: bool = count > rows
	if footer_lines > 0:
		var left: float = room - rows * line - (indicators if scrolling else 0.0) - SEPARATION
		_footer.max_lines_visible = maxi(floori((left + spacing) / (line + spacing)), 1)

	_first = clampi(_first, maxi(_selected - rows + 1, 0), maxi(_selected, 0))
	_first = clampi(_first, 0, maxi(count - rows, 0))
	for i: int in count:
		(_list.get_child(i) as Label).visible = i >= _first and i < _first + rows
	_more_up.visible = scrolling
	_more_down.visible = scrolling
	_more_up.text = MORE_UP if _first > 0 else ""
	_more_down.text = MORE_DOWN if _first + rows < count else ""


static func _line_count(font: Font, text: String, width: float) -> int:
	var height: float = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, FONT_SIZE).y
	return maxi(roundi(height / font.get_height(FONT_SIZE)), 1)


func _lock_name() -> StringName:
	return StringName("menu_%d" % get_instance_id())


func _label(color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	label.add_theme_color_override(&"font_color", color)
	return label
