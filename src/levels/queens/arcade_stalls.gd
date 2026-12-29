class_name ArcadeStalls
extends RefCounted
## The arcade's four staffed counters and its browsers (FL02). Staff stand
## behind their counter whatever the crowd setting; browsers follow it. All of
## them are scenery: no bodies, no prompts, nothing saved. Art replaces the
## stand-ins by ID (docs/flushing/FL02_PLACEMENT.md).

const ART: String = "res://assets/environment/flushing/fl02/arcade/"
const Ped: GDScript = preload("res://src/world/pedestrians/pedestrian.gd")
const Density: GDScript = preload("res://src/world/pedestrians/pedestrian_density.gd")
const LOOKS_DIR: String = "res://assets/sprites/flushing/"
const TIMES: String = "res://data/flushing/arcade_staff.json"
const FLOOR_WEAR: String = ART + "floor_wear.png"
## In the order the builder lists the stalls: {id, FL01 art, stand-in staff}.
const STALLS: Array[Dictionary] = [
	{"id": "watches", "old": "jewelry", "look": "vendor"},
	{"id": "music", "old": "music", "look": "student"},
	{"id": "phones", "old": "phones", "look": "commuter"},
	{"id": "bags", "old": "bags", "look": "shopper"},
]
## The staff's feet below the counter's back edge.
const STAFF_DEPTH: float = 20.0
## Each browser's beat, room pixels. None of it enters the centre aisle
## (x 336 to 528) or a counter.
const BEATS: Array[Array] = [
	[Vector2(240, 262), Vector2(312, 262)],
	[Vector2(624, 262), Vector2(548, 262), Vector2(548, 454), Vector2(624, 454)],
	[Vector2(240, 454), Vector2(168, 454)],
]
const BROWSER_LOOKS: Array[String] = ["shopper", "student", "reader"]


## Puts the counters into [param world], sorted by feet with everyone else.
static func add_counters(world: Node2D, counters: Array[Rect2]) -> void:
	for i: int in mini(counters.size(), STALLS.size()):
		var stall: Dictionary = STALLS[i]
		var rect: Rect2 = counters[i]
		var id: String = stall["id"]
		var rear: String = ART + id + ".png"
		if ResourceLoader.exists(rear):
			_counter(world, "Counter_" + id + "_rear", rect, load(rear), rect.position.y + 1.0)
		var props: String = ART + id + "_props.png"
		if ResourceLoader.exists(props):
			_counter(world, "Counter_" + id + "_props", rect, load(props), rect.position.y + 2.0)
		var staff: Node2D = _staff(id, stall["look"])
		staff.name = "Staff_" + id
		staff.position = Vector2(rect.get_center().x, rect.position.y + STAFF_DEPTH)
		world.add_child(staff)
		var front: String = ART + id + "_front.png"
		var texture: Texture2D = load(front) if ResourceLoader.exists(front) \
				else load("res://assets/environment/flushing/%s.png" % stall["old"])
		_counter(world, "Counter_" + id, rect, texture, rect.end.y)


## A counter piece whose bottom sits on the footprint's, sorted at [param sort_y].
static func _counter(world: Node2D, node_name: String, rect: Rect2, texture: Texture2D, sort_y: float) -> void:
	var sprite := Sprite2D.new()
	sprite.name = node_name
	sprite.texture = texture
	sprite.centered = false
	sprite.position = Vector2(rect.position.x, sort_y)
	sprite.offset = Vector2(0.0, rect.end.y - sort_y - texture.get_height())
	world.add_child(sprite)


static func _staff(id: String, look: String) -> Node2D:
	var path: String = ART + id + "_staff.png"
	var frames: SpriteFrames = _sheet(id, load(path)) if ResourceLoader.exists(path) \
			else load(LOOKS_DIR + look + ".frames.tres")
	var person: Node2D = Ped.new()
	person.call(&"setup", frames, Vector2.DOWN, false)
	return person


## A vendor's row of cells: four to stand by, four to reach for something,
## each held for its own time.
static func _sheet(id: String, sheet: Texture2D) -> SpriteFrames:
	var ms: Array = (JSON.parse_string(FileAccess.get_file_as_string(TIMES)) as Dictionary)[id]
	var frames := SpriteFrames.new()
	for row: Array in [[&"idle_s", 0, true], [&"reach_s", 4, false]]:
		frames.add_animation(row[0])
		frames.set_animation_speed(row[0], 1.0)
		frames.set_animation_loop(row[0], row[2])
		for i: int in range(row[1], int(row[1]) + 4):
			var cell := AtlasTexture.new()
			cell.atlas = sheet
			cell.region = Rect2(i * 48, 0, 48, 64)
			frames.add_frame(row[0], cell, float(ms[i]) / 1000.0)
	return frames


## How many browse at each crowd setting: off 0, low 1, normal 2, high 3.
static func browser_count() -> int:
	return clampi(Density.index, 0, BEATS.size())


static func add_browsers(world: Node2D) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for i: int in browser_count():
		var person: Node2D = Ped.new()
		person.name = "Browser%d" % (i + 1)
		person.position = BEATS[i][0]
		var loop := PackedVector2Array(BEATS[i].slice(1))
		var back: Array = BEATS[i].duplicate()
		back.reverse()
		loop.append_array(PackedVector2Array(back.slice(1)))
		world.add_child(person)
		person.call(&"setup", load(LOOKS_DIR + BROWSER_LOOKS[i] + ".frames.tres"), Vector2.UP, false)
		person.set(&"speed", 34.0)
		person.set(&"loop", loop)
		# Staggered, so they never set off together.
		person.set(&"pause", 2.0 + i * 1.7)
		out.append(person)
	return out
