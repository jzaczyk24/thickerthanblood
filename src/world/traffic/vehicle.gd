extends Node2D
## One moving vehicle. Its origin is the middle of the tyre footprint, which is
## solid: nobody walks through it. [TrafficDirector] stops it short of the party
## and beside anyone against it, so it never pushes or traps them. Art replaces the drawn stand-in by ID
## (docs/flushing/FL02_PLACEMENT.md).

const ART: String = "res://assets/environment/flushing/fl02/traffic/"

var id: String = ""
## The art worn: the ID, or a second paint job of it.
var skin: String = ""
## "e", "w", "n" or "s".
var heading: String = "e"
var length: float = 184.0
var depth: float = 72.0
var height: float = 92.0
var color := Color.WHITE
var speed: float = 0.0
var cruise: float = 100.0
## Seconds still to stand before pulling away.
var dwell: float = 0.0
## Holds a crossing: which one.
var reserved: bool = false
var holding: String = ""
## The road's two ends along the way it goes, map px: nothing of it is drawn
## past them. Zero leaves it whole.
var clip := Vector2.ZERO
## Its pass-by sound has been decided.
var sounded: bool = false

var _texture: Texture2D
var _pivot := Vector2.ZERO


func _ready() -> void:
	_add_body()
	var worn: String = skin if skin != "" else id
	var path: String = ART + "%s_%s.png" % [worn, heading]
	if ResourceLoader.exists(path):
		_texture = load(path)
		_pivot = Vector2(_texture.get_width() / 2.0, _texture.get_height() - _footprint().y / 2.0)
		var handoff: String = ART + "traffic.json"
		if FileAccess.file_exists(handoff):
			var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(handoff))
			var entry: Dictionary = table.get("%s_%s" % [worn, heading], {})
			if entry.has("pivot"):
				_pivot = Vector2(entry["pivot"][0], entry["pivot"][1])


## On the world layer, like a wall.
func _add_body() -> void:
	var body := StaticBody2D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = _footprint()
	shape.shape = box
	body.add_child(shape)
	add_child(body)


## The floor it covers, across the map.
func _footprint() -> Vector2:
	return Vector2(length, depth) if heading in ["e", "w"] else Vector2(depth, length)


func footprint() -> Rect2:
	return Rect2(position - _footprint() / 2.0, _footprint())


## The art, cut off where the road ends.
func _draw_art() -> void:
	var at := Rect2(-_pivot, _texture.get_size())
	if clip != Vector2.ZERO:
		var seen := Rect2(at)
		if heading in ["e", "w"]:
			seen = at.intersection(Rect2(clip.x - position.x, at.position.y, clip.y - clip.x, at.size.y))
		else:
			# Going up the map the roof stands above the road's end.
			seen = at.intersection(Rect2(at.position.x, clip.x - height - position.y, at.size.x, clip.y - clip.x + height))
		if not seen.has_area():
			return
		draw_texture_rect_region(_texture, seen, Rect2(seen.position - at.position, seen.size))
		return
	draw_texture(_texture, -_pivot)


func _draw() -> void:
	var floor_size: Vector2 = _footprint()
	if _texture != null:
		_draw_art()
		return
	draw_rect(Rect2(-floor_size / 2.0 + Vector2(4, 6), floor_size - Vector2(8, 6)), Color(0.08, 0.05, 0.12, 0.45))
	var ink := Color("1d1826")
	var glass := Color("7fa6c4")
	if heading in ["e", "w"]:
		var ahead: float = 1.0 if heading == "e" else -1.0
		var ground: float = depth / 2.0 - 4.0
		var boxy: bool = id in ["q14", "delivery", "minivan"]
		var body := Rect2(-length / 2.0, ground - (height * 0.72 if boxy else height * 0.46), length, (height * 0.72 if boxy else height * 0.46) - 12.0)
		draw_rect(body.grow(2), ink)
		draw_rect(body, color)
		if not boxy:
			var cabin := Rect2(-length * 0.28, body.position.y - 30.0, length * 0.52, 32.0)
			draw_rect(cabin.grow(2), ink)
			draw_rect(cabin, color.lightened(0.1))
			draw_rect(cabin.grow(-5), glass)
			draw_rect(Rect2(cabin.get_center().x - 3, cabin.position.y, 6, cabin.size.y), color)
		else:
			var panes: int = 6 if id == "q14" else 1
			for i: int in panes:
				var w: float = (length - 40.0) / panes if id == "q14" else 36.0
				var x: float = -length / 2.0 + 20.0 + i * w if id == "q14" else ahead * (length / 2.0 - 30.0) - 18.0
				draw_rect(Rect2(x, body.position.y + 12, w - 6, 28), glass)
		if id == "q14":
			draw_rect(Rect2(body.position.x, body.end.y - 30, length, 8), Color("24519c"))
		if id == "taxi":
			draw_rect(Rect2(-14, body.position.y - 40, 28, 10), Color("fff3c0"))
		for x: float in [-length * 0.32, length * 0.32]:
			draw_circle(Vector2(x, ground - 12.0), 15.0, ink)
			draw_circle(Vector2(x, ground - 12.0), 6.0, Color("8d8a92"))
		draw_rect(Rect2(ahead * (length / 2.0 - 6.0) - 3.0, body.end.y - 22.0, 6, 10), Color("fff3b0"))
		draw_rect(Rect2(-ahead * (length / 2.0 - 6.0) - 3.0, body.end.y - 22.0, 6, 10), Color("d8432f"))
	else:
		var toward: bool = heading == "s"
		var body := Rect2(-depth / 2.0 + 4, -length / 2.0 - 16.0, depth - 8, length)
		draw_rect(body.grow(2), ink)
		draw_rect(body, color)
		var roof := body.grow_individual(-7, -length * 0.24, -7, -length * 0.2)
		draw_rect(roof, color.lightened(0.15))
		draw_rect(Rect2(roof.position.x, roof.end.y - 6 if toward else roof.position.y - 16, roof.size.x, 22), glass)
		for x: float in [body.position.x + 6, body.end.x - 18]:
			draw_rect(Rect2(x, body.end.y - 14, 12, 8), Color("fff3b0") if toward else Color("d8432f"))
