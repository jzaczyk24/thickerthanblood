class_name PedestrianDirector
extends Node2D
## Keeps the sidewalks around the player busy (brief FL01 section 8). Only
## the neighborhood near the player is simulated: people appear just off
## screen, or out of a door or the subway, walk the sidewalks, and are dropped
## once far behind. The level's builder fills in the places.

const Ped: GDScript = preload("res://src/world/pedestrians/pedestrian.gd")
const Density: GDScript = preload("res://src/world/pedestrians/pedestrian_density.gd")
const LOOKS_DIR: String = "res://assets/sprites/flushing/"
const LOOKS: Array[String] = ["accountant", "student", "grandmother", "shopper", "cook",
		"vendor", "commuter", "family", "reader", "point_guard", "nurse"]
const WAITING: Array[String] = ["commuter", "student", "reader", "nurse", "accountant", "grandmother"]
const CHATTING: Array[String] = ["grandmother", "vendor", "cook", "reader", "point_guard", "nurse"]
## Half sizes, pixels: what counts as nearby, what the screen shows, and past
## what a walker is forgotten.
const NEAR := Vector2(480, 320)
const SCREEN := Vector2(352, 216)
const FORGET := Vector2(640, 420)
const SPAWNS_PER_TICK: int = 2
const DELIVERY_LOOK: String = "porter"

## Sidewalk centre lines, each two points.
@export var routes: Array[PackedVector2Array] = []
## Commercial doors people use: each the way from the door to its sidewalk.
@export var doors: Array[PackedVector2Array] = []
@export var subway: PackedVector2Array = PackedVector2Array()
## Where people wait for a bus.
@export var waits: PackedVector2Array = PackedVector2Array()
## Conversation spots, the middle of each group.
@export var groups: PackedVector2Array = PackedVector2Array()
## Delivery loops: two or more points each.
@export var deliveries: Array[PackedVector2Array] = []

## Overridable so tests are repeatable.
var rng := RandomNumberGenerator.new()

var _frames: Dictionary[String, SpriteFrames] = {}
var _remaining: Array[String] = []
var _held: Dictionary[int, bool] = {}


func _ready() -> void:
	y_sort_enabled = true
	for look: String in LOOKS + [DELIVERY_LOOK]:
		_frames[look] = load(LOOKS_DIR + look + ".frames.tres")


func player_position() -> Vector2:
	var level: Level = owner as Level
	return level.player.global_position if level != null and level.player != null else Vector2.ZERO


func people() -> Array[Node]:
	return get_children()


static func _within(at: Vector2, centre: Vector2, half: Vector2) -> bool:
	return absf(at.x - centre.x) <= half.x and absf(at.y - centre.y) <= half.y


## Ambient pedestrians within the nearby box right now.
func near_count() -> int:
	var centre: Vector2 = player_position()
	var count: int = 0
	for person: Node in get_children():
		if _within((person as Node2D).position, centre, NEAR):
			count += 1
	return count


func _physics_process(delta: float) -> void:
	var centre: Vector2 = player_position()
	for node: Node in get_children():
		var person: Node2D = node
		if not _within(person.position, centre, FORGET) or not person.call(&"step", delta):
			_drop(person)
	_fill(centre)


func _drop(person: Node2D) -> void:
	_held.erase(int(person.get(&"spot")))
	remove_child(person)
	person.queue_free()


## Fills the nearby box up to the target, or thins it out.
func _fill(centre: Vector2) -> void:
	var target: int = Density.call(&"target")
	var near: int = near_count()
	if near > target:
		# Those out of sight go first; nobody vanishes in front of the player.
		for node: Node in get_children():
			var person: Node2D = node
			if near <= target:
				break
			if not _within(person.position, centre, SCREEN):
				_drop(person)
				near -= 1
		return
	_fill_standing(centre, target)
	for i: int in mini(SPAWNS_PER_TICK, target - near_count()):
		_add_moving(centre)


## People with a fixed place: waiting at a stop, talking, delivering. Each
## group of spots has its own key range.
func _fill_standing(centre: Vector2, target: int) -> void:
	var limit: int = int(target * 0.45)
	var standing: int = _held.size()
	for i: int in waits.size():
		if standing >= limit:
			return
		if _within(waits[i], centre, NEAR) and not _held.has(i) and not _within(waits[i], centre, SCREEN * 0.6):
			# Leave room for shoulders and bags without moving the pole or its sound zone.
			var shift := Vector2([-20, -4, 4, 20][i % 4], -6 if i % 2 else 0)
			_stand(i, waits[i] + shift, Vector2.DOWN, Ped.Kind.WAITING)
			standing += 1
	for i: int in groups.size():
		var key: int = 1000 + i * 2
		if standing + 2 > limit or _held.has(key) or _held.has(key + 1):
			continue
		if not _within(groups[i], centre, NEAR) or _within(groups[i], centre, SCREEN * 0.6):
			continue
		for n: int in 2:
			var offset := Vector2(24, 6 if i % 2 else -6) * (1 if n else -1)
			_stand(key + n, groups[i] + offset, -offset, Ped.Kind.CHATTING)
			standing += 1
	for i: int in deliveries.size():
		var key: int = 2000 + i
		if standing < limit and _within(deliveries[i][0], centre, NEAR) and not _held.has(key):
			var worker: Node2D = _make(deliveries[i][0], DELIVERY_LOOK, Vector2.DOWN, false)
			worker.set(&"kind", Ped.Kind.WORKER)
			worker.set(&"spot", key)
			worker.set(&"loop", deliveries[i])
			worker.set(&"speed", 45.0)
			_held[key] = true
			standing += 1


func _stand(key: int, at: Vector2, facing: Vector2, kind: int) -> void:
	var roster: Array[String] = WAITING if kind == Ped.Kind.WAITING else CHATTING
	var person: Node2D = _make(at, roster[posmod(key, roster.size())], facing, false)
	person.call(&"stand", kind, facing, key)
	person.set(&"spot", key)
	_held[key] = true


func _make(at: Vector2, look: String, facing: Vector2, fade_in: bool) -> Node2D:
	var person: Node2D = Ped.new()
	person.position = at
	add_child(person)
	person.call(&"setup", _frames[look], facing, fade_in)
	return person


func _add_moving(centre: Vector2) -> void:
	var roll: float = rng.randf()
	# Draw without replacement so consecutive arrivals do not all wear the same coat.
	if _remaining.is_empty():
		_remaining.assign(LOOKS)
	var look: String = _remaining.pop_at(rng.randi_range(0, _remaining.size() - 1))
	# Out of the subway or a door in view, or in from just off screen.
	if roll < 0.12 and _emerge(centre, _subway_ways(), look):
		return
	if roll < 0.28 and _emerge(centre, doors, look):
		return
	var options: Array[PackedVector2Array] = []
	for route: PackedVector2Array in routes:
		var box := Rect2(route[0], Vector2.ZERO).expand(route[1]).grow(1.0)
		if box.intersects(Rect2(centre - NEAR, NEAR * 2.0)):
			options.append(route)
	if options.is_empty():
		return
	var route: PackedVector2Array = options[rng.randi() % options.size()]
	for attempt: int in 6:
		var at: Vector2 = _point_near(route, centre)
		if not _within(at, centre, SCREEN) and _within(at, centre, NEAR):
			var forward: bool = rng.randf() < 0.5
			var person: Node2D = _make(at + _lane(route), look, route[1] - route[0] if forward else route[0] - route[1], false)
			var goal: Vector2 = (route[1] if forward else route[0]) + _lane(route)
			var door: int = _door_toward(at, goal)
			if door >= 0 and rng.randf() < 0.3:
				# Along the sidewalk, then up the way in.
				var way: PackedVector2Array = doors[door].duplicate()
				way.reverse()
				way[0] = Vector2(way[0].x, person.position.y)
				person.set(&"kind", Ped.Kind.ENTERING)
				person.set(&"path", way)
			else:
				person.set(&"path", PackedVector2Array([goal]))
			person.set(&"speed", rng.randf_range(38.0, 70.0))
			return


## Somewhere along [param route] near [param centre].
func _point_near(route: PackedVector2Array, centre: Vector2) -> Vector2:
	var along: Vector2 = (route[1] - route[0]).normalized()
	var t: float = (centre - route[0]).dot(along) + rng.randf_range(-1.0, 1.0) * (NEAR.x if absf(along.x) > 0.5 else NEAR.y)
	return route[0] + along * clampf(t, 0.0, route[0].distance_to(route[1]))


## A step to one side, so two walkers don't share one line.
func _lane(route: PackedVector2Array) -> Vector2:
	var across: Vector2 = (route[1] - route[0]).normalized().orthogonal()
	return across * rng.randf_range(-20.0, 20.0)


## A door ahead of someone on an avenue's sidewalk, or -1.
func _door_toward(at: Vector2, goal: Vector2) -> int:
	var along: Vector2 = (goal - at).normalized()
	if absf(along.x) < 0.5:
		return -1
	for i: int in doors.size():
		var on_walk: Vector2 = doors[i][doors[i].size() - 1]
		var ahead: float = (on_walk - at).dot(along)
		if ahead > 40.0 and ahead < 400.0 and absf(on_walk.y - at.y) < 24.0:
			return i
	return -1


func _subway_ways() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for at: Vector2 in subway:
		out.append(PackedVector2Array([at, at + Vector2(0.0, 8.0)]))
	return out


## The sidewalk running closest to [param at].
func _route_at(at: Vector2) -> PackedVector2Array:
	var best := PackedVector2Array()
	var nearest: float = INF
	for route: PackedVector2Array in routes:
		var gap: float = at.distance_to(Geometry2D.get_closest_point_to_segment(at, route[0], route[1]))
		if gap < nearest:
			nearest = gap
			best = route
	return best


## Someone comes out of a nearby door or stair and joins the sidewalk.
func _emerge(centre: Vector2, ways: Array[PackedVector2Array], look: String) -> bool:
	var near: Array[PackedVector2Array] = []
	for way: PackedVector2Array in ways:
		if _within(way[0], centre, NEAR):
			near.append(way)
	if near.is_empty():
		return false
	var way: PackedVector2Array = near[rng.randi() % near.size()]
	var person: Node2D = _make(way[0], look, Vector2.DOWN, true)
	person.set(&"kind", Ped.Kind.EMERGING)
	var path: PackedVector2Array = way.slice(1)
	var route: PackedVector2Array = _route_at(way[way.size() - 1])
	if not route.is_empty():
		var end: Vector2 = route[0] if rng.randf() < 0.5 else route[1]
		var join: Vector2 = Geometry2D.get_closest_point_to_segment(way[way.size() - 1], route[0], route[1])
		path.append(join)
		path.append(end)
	person.set(&"path", path)
	person.set(&"speed", rng.randf_range(38.0, 60.0))
	return true
