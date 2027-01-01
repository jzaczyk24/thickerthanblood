class_name TransitInsert
extends CanvasLayer
## One or two scenic plates between confirming a ride and arriving
## (docs/transit/TRANSIT02.md). Presentation only: the caller has already
## settled where the party goes. The world is paused underneath, any button
## skips the lot, and the arrival it was given runs once.

const DATA: String = "res://data/transit/presentation.json"
const ART: String = "res://assets/environment/transit/%s.png"
const SECONDS: float = 1.4
const SKIPS: Array[StringName] = [&"interact", &"cancel", &"menu_open"]
const BADGES: Dictionary[String, Color] = {"7": Color("9a3ca9"), "N": Color("ffcb14"),
		"E": Color("1456a7"), "Q14": Color("205997"), "Q44": Color("205997")}

## Whether rides show their inserts. Headless runs (tools and tests) travel
## straight there; overridable so tests can watch one.
static var presents: Callable = func() -> bool: return DisplayServer.get_name() != "headless"
## The insert on screen, null with none.
static var current: TransitInsert

var plates: PackedStringArray = []
var index: int = 0
var line: String = ""
var place: String = ""

var _arrive: Callable
var _textures: Array[Texture2D] = []
var _screen: Control
var _time: float = 0.0
var _done: bool = false
var _was_paused: bool = false
var _guard := PressGuard.new()


static func running() -> bool:
	return is_instance_valid(current)


static func data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA))


## The badge text for [param plate] on a ride of [param ride] ("7", "Q14"...).
static func badges(plate: String, ride: String) -> PackedStringArray:
	if ride.begins_with("Q"):
		return PackedStringArray([ride])
	return PackedStringArray((data()["lines"] as Dictionary).get(plate, []))


## Shows [param trip] (a key of the data's "trips"), then calls
## [param arrive] deferred. With no art, no such trip or inserts off, it
## arrives at once. [param destination] is a key of "places".
static func depart(tree: SceneTree, trip: String, ride: String, destination: String,
		arrive: Callable) -> void:
	if running():
		return
	var insert: TransitInsert = null
	if presents.call():
		insert = _make(trip, ride, destination)
	if insert == null:
		if arrive.is_valid():
			arrive.call_deferred()
		return
	insert._arrive = arrive
	insert._was_paused = tree.paused
	tree.paused = true
	current = insert
	tree.root.add_child(insert)


static func _make(trip: String, ride: String, destination: String) -> TransitInsert:
	var table: Dictionary = data()
	var found := PackedStringArray()
	var textures: Array[Texture2D] = []
	for plate: String in (table["trips"] as Dictionary).get(trip, []):
		if ResourceLoader.exists(ART % plate):
			found.append(plate)
			textures.append(load(ART % plate) as Texture2D)
	if found.is_empty():
		return null
	var insert := TransitInsert.new()
	insert.name = "TransitInsert"
	insert.plates = found
	insert._textures = textures
	insert.line = ride
	insert.place = String((table["places"] as Dictionary).get(destination, ""))
	return insert


func _init() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_screen = Control.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_screen.draw.connect(_draw_screen)
	add_child(_screen)
	# The press that chose the destination is still down.
	for action: StringName in SKIPS:
		_guard.arm(action)
	FadeIn.over(self)


func _exit_tree() -> void:
	if current == self:
		current = null
	# Removed without arriving: don't leave the world frozen.
	if not _done:
		get_tree().paused = _was_paused


func _physics_process(delta: float) -> void:
	if _done:
		return
	var skip: bool = false
	for action: StringName in SKIPS:
		skip = _guard.take(action) or skip
	_time += delta
	if skip:
		_finish()
	elif _time >= SECONDS:
		_time = 0.0
		if index + 1 >= plates.size():
			_finish()
			return
		index += 1
		FadeIn.over(self)
		_screen.queue_redraw()


func _finish() -> void:
	_done = true
	_leave.call_deferred()


## Deferred, so nothing under the insert hears the press that skipped it.
func _leave() -> void:
	get_tree().paused = _was_paused
	if current == self:
		current = null
	if _arrive.is_valid():
		_arrive.call()
	queue_free()


func _draw_screen() -> void:
	_screen.draw_texture(_textures[index], Vector2.ZERO)
	var font: Font = _screen.get_theme_default_font()
	_screen.draw_rect(Rect2(0, 0, 640, 40), Color("0b1423"))
	var x: float = 24.0
	for badge: String in badges(plates[index], line):
		var wide: bool = badge.length() > 1
		var radius: float = 15.0 if wide else 13.0
		_screen.draw_circle(Vector2(x, 20), radius + 2.0, Color("121821"))
		_screen.draw_circle(Vector2(x, 20), radius, BADGES.get(badge, BADGES["Q14"]))
		_screen.draw_string(font, Vector2(x - radius, 25 if not wide else 24), badge,
				HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 11 if wide else 15,
				Color.BLACK if badge == "N" else Color.WHITE)
		x += radius * 2.0 + 8.0
	if place != "":
		_screen.draw_string(font, Vector2(x, 25), "To " + place, HORIZONTAL_ALIGNMENT_LEFT, -1, 14,
				Color("ffebcc"))
	_screen.draw_string(font, Vector2(548, 24), "Press to skip", HORIZONTAL_ALIGNMENT_RIGHT, 80, 10,
			Color("afaec3"))
