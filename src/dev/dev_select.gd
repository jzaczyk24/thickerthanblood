extends Control
## "Development Slices" on the development build's title screen. Up and down
## choose, interact picks, cancel goes back.

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const SOUNDTRACK_SCENE: String = "res://src/dev/dev_soundtrack.tscn"
const PAPER := Color("#ffebcc")
const DIM := Color("#afaec3")
const OXBLOOD := Color("#a51c30")
const GOLD := Color("#ffb36b")
const TOP: int = 52
const STEP: int = 16
const LEFT: int = 62

## Each {label, pick: Callable, note}
var rows: Array[Dictionary] = []

var _selected: int = 0
## The slice whose Continue / Restart choice is open, &"" on the list.
var _asking: StringName = &""
var _guard := PressGuard.new()
var _done: bool = false
## The Gantry Plaza page is open.
var _gantry: bool = false
## The Boss Gallery page open: &"bosses", &"bouts" or &"".
var _gallery: StringName = &""
## The scenic transit inserts' preview page is open.
var _transit: bool = false
## The custom start being set up, &"" elsewhere: its neighborhood, who is
## ticked and who leads.
var _custom: StringName = &""
var _cast: Array[StringName] = [&"player", &"alex"]
var _leader: StringName = &"player"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	DevBuild.leave()
	_show_list()
	if Slices.gallery_return:
		Slices.set(&"gallery_return", false)
		_show_gallery()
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
	rows.append({"label": "Gantry Plaza (GP01)", "note": "park, finale and cinematics", "pick": _show_gantry})
	rows.append({"label": "Custom party", "note": "choose who walks, and where",
			"pick": func() -> void: _show_custom(Slices.CUSTOM_HOODS[0])})
	rows.append({"label": "Soundtrack", "note": "listen to the music",
			"pick": func() -> void: _go(SOUNDTRACK_SCENE)})
	rows.append({"label": "Boss Gallery / Battle Preview", "note": "bosses, movements, bouts",
			"pick": _show_gallery})
	rows.append({"label": "Transit sequences", "note": "preview the ride inserts", "pick": _show_transit})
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


func _show_gantry() -> void:
	_gantry = true
	rows = []
	for entry: Dictionary in Slices.GANTRY_ENTRIES:
		var id: StringName = entry["id"]
		rows.append({"label": entry["label"], "note": "", "pick": func() -> void: _go(Slices.start_gantry(id))})
	rows.append({"label": "Back", "note": "", "pick": _back})
	_selected = 0
	queue_redraw()


## Every scenic insert, played over this page. Nothing travels.
func _show_transit() -> void:
	_transit = true
	rows = []
	var places: Dictionary = TransitInsert.data()["places"]
	var listed: Array[String] = []
	for trip: String in TransitInsert.data()["trips"]:
		var ends: PackedStringArray = trip.trim_prefix("q14:").split(">")
		# One row a route; the ride back shows the same plates the other way.
		if listed.has(trip.replace("%s>%s" % [ends[0], ends[1]], "%s>%s" % [ends[1], ends[0]])):
			continue
		listed.append(trip)
		var line: String = _trip_line(trip)
		rows.append({"label": "%s  %s > %s" % [line, places[ends[0]], places[ends[1]]], "note": "",
				"pick": func() -> void: TransitInsert.depart(get_tree(), trip, line, ends[1], Callable())})
	rows.append({"label": "Back", "note": "", "pick": _back})
	_selected = 0
	queue_redraw()


static func _trip_line(trip: String) -> String:
	if trip.begins_with("q14:"):
		return "Q14"
	var ends: PackedStringArray = trip.split(">")
	if "whitestone" in ends or "flushing" in ends:
		return "Q44"
	if "jamaica" in ends:
		return "E"
	if "astoria" in ends:
		return "7+N" if "main" in ends else "N"
	return "7"


func _show_gallery() -> void:
	_gallery = &"bosses"
	rows = _boss_rows(Slices.boss_entries())
	rows.append({"label": "Challenge bouts", "note": "existing", "pick": _show_bouts})
	rows.append({"label": "Back", "note": "", "pick": _back})
	_selected = 0
	queue_redraw()


func _show_bouts() -> void:
	_gallery = &"bouts"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rows = _boss_rows(Slices.challenge_entries())
	rows.append({"label": "Back", "note": "", "pick": _back})
	_selected = 0
	queue_redraw()


func _boss_rows(entries: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in entries:
		var id: StringName = entry["id"]
		var row: Dictionary = {"label": entry["label"], "note": "", "pick": func() -> void: _go(Slices.start_boss(id))}
		# Held on the row: a texture loaded inside _draw is freed before it shows.
		var foe: CharacterData = entry.get("foe") as CharacterData
		if foe != null:
			var frames: SpriteFrames = BossArt.frames_for(foe)
			row["foe"] = foe.display_name
			row["pose"] = frames.get_frame_texture(&"idle_e", 0) if frames != null else null
			row["portrait"] = BossArt.preview_portrait(foe.id)
		out.append(row)
	return out


## The four-person checklist, the leader and the presets.
func _show_custom(hood: StringName, at: int = 0) -> void:
	_custom = hood
	rows = []
	for id: StringName in TravelingParty.IDS:
		rows.append({"label": "[%s] %s" % ["x" if _cast.has(id) else " ", person(id)],
				"note": "", "pick": _toggle.bind(id)})
	rows.append({"label": "Leader: %s" % (person(_leader) if _cast.has(_leader) else "nobody"),
			"note": "press to change", "pick": _next_leader})
	rows.append({"label": "Where: %s" % String(Slices.find(hood)["label"]), "note": "press to change",
			"pick": _next_hood})
	for preset: Dictionary in Slices.PRESETS:
		rows.append({"label": "Preset: %s" % preset["label"], "note": "", "pick": _preset.bind(preset["ids"])})
	rows.append({"label": "Start", "note": "new game for this lineup", "pick": _start_custom})
	if Slices.has_save(Slices.custom_slot(hood)):
		rows.append({"label": "Continue", "note": "saved", "pick": func() -> void: _go(Slices.resume_custom(_custom))})
	rows.append({"label": "Back", "note": "", "pick": _back})
	_selected = clampi(at, 0, rows.size() - 1)
	queue_redraw()


static func person(id: StringName) -> String:
	return "Sergio" if id == &"player" else String(id).capitalize()


## The line shown before launching, leader first.
func lineup_text() -> String:
	var order: Array[StringName] = Slices.lineup(_cast, _leader)
	if order.is_empty():
		return "Lineup: tick someone and choose a leader who is coming."
	var names := PackedStringArray()
	for i: int in order.size():
		names.append("%d %s%s" % [i + 1, person(order[i]), " (leads)" if i == 0 else ""])
	return "Lineup: " + ",  ".join(names)


func _toggle(id: StringName) -> void:
	if _cast.has(id):
		_cast.erase(id)
	else:
		_cast.append(id)
		_cast.sort_custom(func(a: StringName, b: StringName) -> bool:
			return TravelingParty.IDS.find(a) < TravelingParty.IDS.find(b))
	_show_custom(_custom, _selected)


## Only someone ticked can lead.
func _next_leader() -> void:
	if not _cast.is_empty():
		_leader = _cast[(_cast.find(_leader) + 1) % _cast.size()]
	_show_custom(_custom, _selected)


func _next_hood() -> void:
	var next: int = (Slices.CUSTOM_HOODS.find(_custom) + 1) % Slices.CUSTOM_HOODS.size()
	_show_custom(Slices.CUSTOM_HOODS[next], _selected)


func _preset(ids: Array) -> void:
	_cast.assign(ids)
	if not _cast.has(_leader):
		_leader = _cast[0]
	_show_custom(_custom, _selected)


func _start_custom() -> void:
	var scene: String = Slices.start_custom(_custom, _cast, _leader)
	if scene != "":
		_go(scene)


func _back() -> void:
	if _transit:
		_transit = false
		_show_list()
		_selected = Slices.SLICES.size() + 4
		return
	if _gallery == &"bouts":
		_show_gallery()
		_selected = rows.size() - 2
		return
	if _gallery == &"bosses":
		_gallery = &""
		_show_list()
		_selected = Slices.SLICES.size() + 3
		return
	if _gantry:
		_gantry = false
		_show_list()
		_selected = Slices.SLICES.size()
		return
	if _custom != &"":
		_custom = &""
		_show_list()
		_selected = Slices.SLICES.size() + 1
		return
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


## The selected bout's first opponent: battle pose and portrait.
func _draw_foe(font: Font) -> void:
	var row: Dictionary = rows[_selected]
	if not row.has("foe"):
		return
	draw_string(font, Vector2(330, 32), String(row["foe"]), 0, -1, 12, PAPER)
	var pose: Texture2D = row["pose"]
	if pose != null:
		var drawn: Vector2 = pose.get_size() * 2.0
		draw_texture_rect(pose, Rect2(Vector2(372 - drawn.x / 2.0, 230 - drawn.y), drawn), false)
	var portrait: Texture2D = row["portrait"]
	if portrait != null:
		draw_texture(portrait, Vector2(455, 70))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.065, 0.16))
	var font: Font = get_theme_default_font()
	var title: String = "DEVELOPMENT SLICES" if _asking == &"" else String(Slices.find(_asking)["label"]).to_upper()
	if _gantry:
		title = "GANTRY PLAZA"
	if _gallery != &"":
		title = "BOSS GALLERY" if _gallery == &"bosses" else "CHALLENGE BOUTS"
	if _transit:
		title = "TRANSIT SEQUENCES"
	if _custom != &"":
		title = "CUSTOM PARTY · %s" % String(Slices.find(_custom)["label"]).to_upper()
		draw_string(font, Vector2(43, size.y - 30), lineup_text(), 0, -1, 10, PAPER)
	draw_string(font, Vector2(43, 32), title, 0, -1, 14, GOLD)
	for i: int in rows.size():
		var y: int = TOP + i * STEP
		if i == _selected:
			var p := Vector2(45, y - 4)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -5), p + Vector2(7, 0), p + Vector2(0, 5)]), OXBLOOD)
		draw_string(font, Vector2(LEFT, y), rows[i]["label"], 0, -1, 12, PAPER if i == _selected else DIM)
		draw_string(font, Vector2(330, y), rows[i]["note"], 0, -1, 10, Color(GOLD, 0.8) if i == _selected else Color(DIM, 0.6))
	_draw_foe(font)
	draw_string(font, Vector2(43, size.y - 14), "Development build. Slices save apart from your game.", 0, -1, 9, Color(PAPER, 0.5))
