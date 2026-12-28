extends Control
## "Development Slices" on the development build's title screen. Up and down
## choose, interact picks, cancel goes back.

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const PAPER := Color("#ffebcc")
const DIM := Color("#afaec3")
const OXBLOOD := Color("#a51c30")
const GOLD := Color("#ffb36b")
const TOP: int = 58
const STEP: int = 18
const LEFT: int = 62

## Each {label, pick: Callable, note}
var rows: Array[Dictionary] = []

var _selected: int = 0
## The slice whose Continue / Restart choice is open, &"" on the list.
var _asking: StringName = &""
var _guard := PressGuard.new()
var _done: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	DevBuild.leave()
	_show_list()
	_guard.arm(&"interact")
	_guard.arm(&"cancel")


func get_selected() -> int:
	return _selected


func _show_list() -> void:
	_asking = &""
	rows = []
	for entry: Dictionary in Slices.SLICES:
		var id: StringName = entry["id"]
		rows.append({"label": entry["label"], "note": entry["status"], "pick": _choose.bind(id)})
	rows.append({"label": "Back", "note": "", "pick": _back})
	_selected = 0
	queue_redraw()


func _choose(id: StringName) -> void:
	if not Slices.has_save(id):
		_go(Slices.start(id))
		return
	_asking = id
	rows = [
		{"label": "Continue", "note": "saved", "pick": func() -> void: _go(Slices.resume(id))},
		{"label": "Restart", "note": "erases this slice's save", "pick": func() -> void: _go(Slices.start(id))},
		{"label": "Back", "note": "", "pick": _back},
	]
	_selected = 0
	queue_redraw()


func _back() -> void:
	if _asking != &"":
		var at: StringName = _asking
		_show_list()
		for i: int in Slices.SLICES.size():
			if Slices.SLICES[i]["id"] == at:
				_selected = i
		return
	_done = true
	get_tree().change_scene_to_file.call_deferred(GameState.TITLE_SCENE)


func _go(scene: String) -> void:
	if scene == "":
		_show_list()
		return
	_done = true
	get_tree().change_scene_to_file.call_deferred(scene)


func choose(index: int) -> void:
	if not _done and index >= 0 and index < rows.size():
		(rows[index]["pick"] as Callable).call()


func _physics_process(_delta: float) -> void:
	if _done:
		return
	if Input.is_action_just_pressed(&"move_down"):
		_selected = wrapi(_selected + 1, 0, rows.size())
		queue_redraw()
	elif Input.is_action_just_pressed(&"move_up"):
		_selected = wrapi(_selected - 1, 0, rows.size())
		queue_redraw()
	if _guard.take(&"cancel"):
		_back()
	elif _guard.take(&"interact"):
		choose(_selected)


func _row_rect(index: int) -> Rect2:
	return Rect2(LEFT - 20, TOP + index * STEP - 13, 420, STEP)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	for i: int in rows.size():
		if _row_rect(i).has_point((event as InputEventMouse).position):
			if event is InputEventMouseMotion:
				_selected = i
				queue_redraw()
			elif event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				choose(i)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.065, 0.16))
	var font: Font = get_theme_default_font()
	var title: String = "DEVELOPMENT SLICES" if _asking == &"" else String(Slices.find(_asking)["label"]).to_upper()
	draw_string(font, Vector2(43, 32), title, 0, -1, 14, GOLD)
	for i: int in rows.size():
		var y: int = TOP + i * STEP
		if i == _selected:
			var p := Vector2(45, y - 4)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -5), p + Vector2(7, 0), p + Vector2(0, 5)]), OXBLOOD)
		draw_string(font, Vector2(LEFT, y), rows[i]["label"], 0, -1, 12, PAPER if i == _selected else DIM)
		draw_string(font, Vector2(330, y), rows[i]["note"], 0, -1, 10, Color(GOLD, 0.8) if i == _selected else Color(DIM, 0.6))
	draw_string(font, Vector2(43, size.y - 14), "Development build. Slices save apart from your game.", 0, -1, 9, Color(PAPER, 0.5))
