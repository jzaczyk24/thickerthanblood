class_name ArcadeRoom
extends NeighborhoodLevel

const WALL := Color("3a3040")

@export var room_size: Vector2 = Vector2.ZERO
@export var floor_color: Color = Color("8a7f6e")
## Each {kind, rect: Rect2, text?}
@export var features: Array[Dictionary] = []

var _browsers: Array[Node2D] = []
## Held here: a texture loaded inside a draw call is freed before it shows,
## and paints the room white.
var _floor_wear: Texture2D
## Vendor sprite -> seconds until it next reaches for something.
var _vendors: Dictionary[AnimatedSprite2D, float] = {}


func _ready() -> void:
	super()
	if name == &"ArcadeGround" and ResourceLoader.exists(ArcadeStalls.FLOOR_WEAR):
		_floor_wear = load(ArcadeStalls.FLOOR_WEAR)
	var art := Node2D.new()
	art.name = "RoomArt"
	art.z_index = -5
	art.draw.connect(_draw_room.bind(art))
	add_child(art)
	var counters: Array[Rect2] = []
	for feature: Dictionary in features:
		if feature["kind"] == "stall":
			counters.append(feature["rect"])
	if not counters.is_empty():
		var world: Node2D = $World
		ArcadeStalls.add_counters(world, counters)
		_browsers = ArcadeStalls.add_browsers(world)
		for node: Node in world.get_children():
			if node.name.begins_with("Staff_"):
				var sprite := node.get_child(0) as AnimatedSprite2D
				if sprite.sprite_frames.has_animation(&"reach_s"):
					# Each on their own clock.
					_vendors[sprite] = 2.0 + _vendors.size() * 2.3
					sprite.animation_finished.connect(sprite.play.bind(&"idle_s"))


func _physics_process(delta: float) -> void:
	for sprite: AnimatedSprite2D in _vendors:
		_vendors[sprite] -= delta
		if _vendors[sprite] <= 0.0:
			_vendors[sprite] = 7.0 + sprite.get_parent().get_index() % 4 * 1.3
			sprite.play(&"reach_s")
	for person: Node2D in _browsers:
		# Stopped at a counter, they look at it.
		if (person.get(&"path") as PackedVector2Array).is_empty():
			person.call(&"face", Vector2.UP, false)
		person.call(&"step", delta)


const FIXTURES := {
	"desk": preload("res://assets/environment/flushing/desk.png"),
	"pool": preload("res://assets/environment/flushing/pool.png"),
	"shutter": preload("res://assets/environment/flushing/shutter.png"),
	"stock": preload("res://assets/environment/flushing/stock.png"),
	"kitchen": preload("res://assets/environment/flushing/kitchen.png"),
	"tea": preload("res://assets/environment/flushing/tea.png"),
	"dumplings": preload("res://assets/environment/flushing/dumplings.png"),
}


func _draw_room(art: Node2D) -> void:
	var accent := Color("367370")
	match name:
		&"ArcadeBasement": accent = Color("712835")
		&"ArcadeSecond": accent = Color("244448")
		&"ArcadeService": accent = Color("49404a")
	art.draw_rect(Rect2(Vector2.ZERO, room_size), floor_color.darkened(0.2))
	for x: int in range(0, int(room_size.x), 32):
		for y: int in range(32, int(room_size.y), 32):
			var tile := Rect2(x, y, 32, 32)
			var tone := floor_color.lightened(0.14 if (x+y)%64 else 0.08)
			if x in [32, int(room_size.x)-64] or y in [32, int(room_size.y)-64]:
				tone = accent
			art.draw_rect(tile.grow(-0.5), tone)
			art.draw_rect(Rect2(x+1, y+1, 30, 1), tone.lightened(0.15))
			art.draw_rect(Rect2(x-2, y-2, 4, 4), accent.darkened(0.15))
	art.draw_rect(Rect2(Vector2.ZERO, room_size).grow(-8), WALL, false, 16)
	art.draw_rect(Rect2(0, 0, room_size.x, 32), accent)
	for x: int in range(0, int(room_size.x), 64):
		art.draw_rect(Rect2(x, 0, 63, 30), accent.lightened(0.12))
		art.draw_rect(Rect2(x+5, 4, 54, 4), Color("ffedbc"))
	art.draw_rect(Rect2(0, 28, room_size.x, 5), WALL)
	art.draw_rect(Rect2(0, 33, room_size.x, 8), Color("241b3438"))
	if _floor_wear != null:
		art.draw_texture(_floor_wear, Vector2.ZERO)
	var table := 0
	for feature: Dictionary in features:
		var r: Rect2 = feature["rect"]
		var kind: String = feature["kind"]
		var label: String = feature.get("text", "")
		match kind:
			"stall":
				# The counter itself stands in the world; only its shadow is floor.
				art.draw_rect(Rect2(r.position+Vector2(-3, 5), r.size), Color("1e132d59"))
			"table":
				_place(art, r, FIXTURES["tea" if table%2 else "dumplings"])
				table += 1
			"counter":
				if label == "kitchen":
					_place(art, Rect2(r.position, Vector2(160, 64)), FIXTURES["kitchen"])
					_place(art, Rect2(r.position+Vector2(160, 0), Vector2(160, 64)), FIXTURES["kitchen"], true)
				else:
					_place(art, r, FIXTURES["stock"])
			"shutter", "desk", "pool":
				_place(art, r, FIXTURES[kind], kind=="pool" and r.position.y>300)
			"stairs", "door":
				_passage(art, r, label, kind=="stairs")
			"poster":
				var left := r.position.x < room_size.x*0.8
				art.draw_texture_rect_region(preload("res://assets/environment/flushing/travel.png"), r,
						Rect2(7 if left else 152, 111, 62, 46))
				art.draw_rect(r, WALL, false, 3)
			"window":
				art.draw_texture_rect_region(preload("res://assets/environment/flushing/arcade.png"), r, Rect2(0, 5, 448, 68), Color("9ca6d7"))
				for x: int in range(0, int(r.size.x), 40):
					art.draw_rect(Rect2(r.position.x+x, r.position.y, 4, r.size.y), WALL)
				art.draw_rect(r, WALL, false, 4)
			"shelf":
				# A blockout aisle: DEV art until Overtime Sports has its own.
				art.draw_rect(Rect2(r.position + Vector2(-3, 5), r.size), Color("1e132d59"))
				art.draw_rect(r, Color("1d2a52"))
				for y: int in range(int(r.position.y) + 8, int(r.end.y) - 8, 24):
					art.draw_rect(Rect2(r.position.x + 6, y, r.size.x - 12, 14), Color("d7d3c8"))
					art.draw_rect(Rect2(r.position.x + 6, y + 14, r.size.x - 12, 3), Color("a8232b"))
				art.draw_string(ThemeDB.fallback_font, r.position + Vector2(2, -4), label,
						HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4, 9, Color("fff2ce"))
			"partition":
				art.draw_rect(r, WALL)
				art.draw_rect(r.grow(-4), accent.lightened(0.2))


func _place(art: Node2D, r: Rect2, sprite: Texture2D, flip: bool = false) -> void:
	var size := Vector2(r.size.x, sprite.get_height())
	art.draw_rect(Rect2(r.position+Vector2(-3, 5), r.size), Color("1e132d59"))
	art.draw_texture_rect(sprite, Rect2(Vector2(r.position.x, r.end.y-size.y),
			Vector2(-size.x if flip else size.x, size.y)), false)


func _passage(art: Node2D, r: Rect2, label: String, stairs: bool) -> void:
	art.draw_rect(r, WALL)
	var center := r.get_center()
	if stairs:
		var down := label == "BASEMENT" or name == &"ArcadeSecond"
		for i: int in 12:
			var tone := Color("d1b18c").darkened(0.065*(11-i if down else i))
			art.draw_rect(Rect2(r.position+Vector2(7, i*8), Vector2(82, 6)), tone)
		for x: int in [3, 91]:
			art.draw_rect(Rect2(r.position+Vector2(x, 0), Vector2(3, 96)), Color("ffc976"))
		label = ("▼ " if down else "▲ ") + ("GROUND" if label=="STAIRS" else label)
		center.y = r.position.y+10
	elif r.size.x < r.size.y:
		art.draw_rect(r.grow(-4), Color("c6965b"))
		center.x = r.end.x-39
	else:
		art.draw_rect(r.grow(-3), Color("966f48"))
		art.draw_rect(r.grow(-5), Color("362632"))
	var span := maxf(56, label.length()*7+12)
	var plate := Rect2(center-Vector2(span/2, 9), Vector2(span, 18))
	art.draw_rect(plate, Color("162537"))
	art.draw_rect(plate, Color("deb77e"), false, 1)
	art.draw_string(ThemeDB.fallback_font, plate.position+Vector2(0, 13), label, HORIZONTAL_ALIGNMENT_CENTER, span, 10, Color("fff2ce"))
