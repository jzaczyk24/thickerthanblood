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
## Opposite flows keep to their own side of a sidewalk.
const BAND: float = 14.0
## Feet closer than this, across and in depth, are one on top of the other:
## about a shoulder's width.
const SHOULDER := Vector2(28.0, 14.0)
## How long someone is held up behind another before they just carry on.
const PATIENCE: float = 1.2
## A walker this close across, and this far in front, would hide one of the
## party; they pass this far behind instead.
const COVER := Vector2(110.0, 60.0)
const BEHIND: float = 14.0
## The screen with head room, for a crowd nobody may appear or vanish in.
const IN_SIGHT := Vector2(356, 268)
## A discreet crowd never packs a short stretch: one person for this much
## sidewalk nearby, pixels.
const ELBOW: float = 180.0
## Nobody wears what someone this close is wearing.
const SAME_LOOK: float = 120.0

## Select before entering the tree. Only the selected cast loads.
@export_enum("flushing", "astoria", "jackson_heights", "jamaica", "lic")
var neighborhood: String = "flushing"
## How this neighborhood's crowd compares with the chosen density.
@export var crowding: float = 1.0
## Nobody appears or vanishes in sight except by a door or a stair, and those
## who reach the end of their sidewalk turn back.
@export var discreet: bool = false
## Ground with something on it: nobody steps aside into it.
@export var blocked: Array[Rect2] = []
## Only these looks of the neighborhood's cast, when not empty (an hour of
## the day at Gantry Plaza).
@export var cast: PackedStringArray = []

var _looks: Array[String] = LOOKS
var _waiting: Array[String] = WAITING
var _chatting: Array[String] = CHATTING
var _delivery: String = DELIVERY_LOOK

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

## Ground nobody is placed on or stands on: the party's arrival, the path west.
var reserved: Array[Rect2] = []
## Stair mouths and the like: walkers step round the bottom of them.
var keepouts: Array[Rect2] = []
## Where a sidewalk line is shifted onto the painted crosswalk:
## {axis: "x" or "y", line, from, to, at}.
@export var crosswalks: Array[Dictionary] = []
## Where the party's feet are; walkers pass to one side of them.
var party: Callable = func() -> Array[Rect2]: return [] as Array[Rect2]
## The street's traffic; walkers don't step off the kerb in front of it.
var traffic: Node
## What the camera looks at, for a discreet crowd.
var view: Callable
## Fill the whole neighborhood at once, on screen too, before the first look.
var prewarm: bool = false
## Passing pairs that stayed face on face for over half a second.
var overlaps: int = 0

## Overridable so tests are repeatable.
var rng := RandomNumberGenerator.new()

var _frames: Dictionary[String, SpriteFrames] = {}
var _remaining: Array[String] = []
var _held: Dictionary[int, bool] = {}


func _ready() -> void:
	y_sort_enabled = true
	var directory := LOOKS_DIR
	match neighborhood:
		"astoria":
			_looks = ["architect", "film_student", "florist", "market_regular", "diner_cook",
					"barista", "record_digger", "park_pair", "chess_regular", "boxer", "diner_server"]
			_waiting = ["record_digger", "film_student", "chess_regular", "diner_server", "architect", "florist"]
			_chatting = ["florist", "barista", "diner_cook", "chess_regular", "boxer", "diner_server"]
			_delivery = "bakery_run"
		"jackson_heights":
			_looks = ["travel_agent", "language_student", "produce_regular", "fabric_buyer", "tea_counter",
					"flower_seller", "radio_fan", "plaza_pair", "crossword", "cricket_player", "pharmacy_clerk"]
			_waiting = ["radio_fan", "language_student", "crossword", "pharmacy_clerk", "travel_agent", "produce_regular"]
			_chatting = ["produce_regular", "flower_seller", "tea_counter", "crossword", "cricket_player", "pharmacy_clerk"]
			_delivery = "fruit_run"
		"jamaica":
			_looks = ["court_clerk", "campus_reader", "sunday_shopper", "sneaker_buyer", "grill_cook",
					"salon_stylist", "beatmaker", "avenue_pair", "racing_form", "ballplayer", "boutique_clerk"]
			_waiting = ["beatmaker", "campus_reader", "racing_form", "boutique_clerk", "court_clerk", "sunday_shopper"]
			_chatting = ["sunday_shopper", "salon_stylist", "grill_cook", "racing_form", "ballplayer", "boutique_clerk"]
			_delivery = "stereo_run"
		"lic":
			_looks = ["draftsman", "art_student", "gallery_regular", "lunch_run", "welder",
					"printmaker", "bike_courier", "ferry_pair", "yard_foreman", "track_runner", "studio_assistant"]
			_waiting = ["bike_courier", "art_student", "yard_foreman", "studio_assistant", "draftsman", "gallery_regular"]
			_chatting = ["gallery_regular", "printmaker", "welder", "yard_foreman", "track_runner", "studio_assistant"]
			_delivery = "freight_run"
		"flushing":
			pass
		_:
			push_error("Unknown pedestrian neighborhood " + neighborhood)
			return
	if neighborhood != "flushing":
		directory = "res://assets/sprites/queens/" + neighborhood + "/"
	if not cast.is_empty():
		var only := func(look: String) -> bool: return cast.has(look)
		_looks = _looks.filter(only)
		# Only some looks are drawn waiting or chatting, so each roster
		# narrows on its own, and stays whole if nobody in it is out.
		if not _waiting.filter(only).is_empty():
			_waiting = _waiting.filter(only)
		if not _chatting.filter(only).is_empty():
			_chatting = _chatting.filter(only)
	for look: String in _looks + _waiting + _chatting + [_delivery]:
		_frames[look] = load(directory + look + ".frames.tres")


func player_position() -> Vector2:
	var level: Level = owner as Level
	return level.player.global_position if level != null and level.player != null else Vector2.ZERO


## How many are wanted nearby.
func target_count() -> int:
	return roundi(float(Density.call(&"target")) * crowding)


## Sidewalk within the nearby box, pixels.
func _sidewalk(centre: Vector2) -> float:
	var total: float = 0.0
	var box := Rect2(centre - NEAR, NEAR * 2.0)
	for route: PackedVector2Array in routes:
		var span: Rect2 = Rect2(route[0], Vector2.ZERO).expand(route[1]).grow(0.5).intersection(box)
		total += maxf(span.size.x, span.size.y) if span.has_area() else 0.0
	return total


## The target, and in a discreet crowd never more than the sidewalk holds.
func _wanted(centre: Vector2) -> int:
	if not discreet:
		return target_count()
	return mini(target_count(), roundi(_sidewalk(centre) / ELBOW))


func _in_sight(at: Vector2, centre: Vector2, half: Vector2 = SCREEN) -> bool:
	if not discreet:
		return _within(at, centre, half)
	return _within(at, view.call() if view.is_valid() else centre, IN_SIGHT)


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
	var crowd: Array[Node] = get_children()
	for node: Node in crowd:
		var person: Node2D = node
		var shift: Vector2 = person.get(&"shift")
		if not _within(person.position, centre, FORGET) and not (discreet and _in_sight(person.position, centre)):
			_drop(person)
			continue
		person.position -= shift
		var alive: bool = true
		if _may_walk(person, delta):
			alive = person.call(&"step", delta)
		var wanted: Vector2 = _shift_for(person)
		shift = shift.move_toward(wanted, 80.0 * delta)
		person.position += shift
		person.set(&"shift", shift)
		if not alive:
			_drop(person)
		elif discreet:
			_turn_back(person)
	_count_overlaps(delta)
	if prewarm:
		prewarm = false
		_warm(centre)
	_fill(centre)


## At the end of the sidewalk: back the other way.
func _turn_back(person: Node2D) -> void:
	var kind: int = person.get(&"kind")
	if (kind != Ped.Kind.WALKER and kind != Ped.Kind.EMERGING) or not (person.get(&"path") as PackedVector2Array).is_empty():
		return
	var at: Vector2 = person.position - (person.get(&"shift") as Vector2)
	var route: PackedVector2Array = _route_at(at)
	if route.is_empty():
		return
	var end: Vector2 = route[0] if at.distance_squared_to(route[0]) > at.distance_squared_to(route[1]) else route[1]
	person.set(&"kind", Ped.Kind.WALKER)
	person.set(&"path", PackedVector2Array([end + _lane(end - at)]))


## The next thing they would walk towards, or INF when standing.
static func _heading(person: Node2D) -> Vector2:
	var path: PackedVector2Array = person.get(&"path")
	return Vector2.INF if path.is_empty() else path[0] - person.position


## Held at the kerb for traffic, or behind someone going the same way.
func _may_walk(person: Node2D, delta: float) -> bool:
	var toward: Vector2 = _heading(person)
	if toward == Vector2.INF:
		return true
	var step: Vector2 = toward.limit_length(float(person.get(&"speed")) * delta)
	if traffic != null and not traffic.call(&"may_step", person.position, person.position + step + toward.limit_length(12.0)):
		person.call(&"wait_here")
		return false
	var held: float = person.get(&"held")
	# Up and down an avenue, bodies hide one another from further apart.
	var upright: bool = absf(toward.y) > absf(toward.x)
	var room := Vector2(24.0, 36.0) if upright else Vector2(21.0, SHOULDER.y)
	var ahead: Vector2 = person.position + toward.limit_length(room.y if upright else SHOULDER.x)
	for node: Node in get_children():
		var other: Node2D = node
		if other == person or absf(other.position.y - ahead.y) >= room.y or absf(other.position.x - ahead.x) >= room.x:
			continue
		var theirs: Vector2 = _heading(other)
		# Only queue behind someone going our way; others are crossed.
		if theirs != Vector2.INF and theirs.dot(toward) > 0.0 and (other.position - person.position).dot(toward) > 0.0 \
				and held < PATIENCE:
			person.set(&"held", held + delta)
			person.call(&"wait_here")
			return false
	person.set(&"held", maxf(0.0, held - delta * 0.5))
	return true


## Off their line, unless that would put them into something.
func _shift_for(person: Node2D) -> Vector2:
	var move: Vector2 = _wanted_shift(person)
	if move != Vector2.ZERO:
		for rect: Rect2 in blocked:
			if rect.grow(4.0).has_point(person.position + move):
				return Vector2.ZERO
	return move


## Off their line: onto the crosswalk, or round a stair mouth.
func _wanted_shift(person: Node2D) -> Vector2:
	var kind: int = person.get(&"kind")
	if kind != Ped.Kind.WALKER:
		return Vector2.ZERO
	# Asked with the last shift already taken off.
	var at: Vector2 = person.position
	for walk: Dictionary in crosswalks:
		var along: float = at.x if walk["axis"] == "x" else at.y
		var across: float = at.y if walk["axis"] == "x" else at.x
		if along < float(walk["from"]) or along > float(walk["to"]) or absf(across - float(walk["line"])) > 24.0:
			continue
		var move: float = float(walk["at"]) - float(walk["line"])
		return Vector2(0.0, move) if walk["axis"] == "x" else Vector2(move, 0.0)
	# Past the party, walkers go behind: drawn under them, never over a face.
	if not (person.get(&"path") as PackedVector2Array).is_empty():
		for feet: Rect2 in party.call():
			var stand: float = feet.get_center().y + 8.0
			if absf(at.x - feet.get_center().x) < COVER.x and at.y > stand - BEHIND and at.y < stand + COVER.y:
				return Vector2(0.0, stand - BEHIND - at.y)
	for rect: Rect2 in keepouts:
		if rect.grow_individual(32, 0, 32, 0).has_point(at):
			return Vector2(0.0, rect.end.y - at.y + 2.0)
	return Vector2.ZERO


func _count_overlaps(delta: float) -> void:
	var crowd: Array[Node] = get_children()
	for i: int in crowd.size():
		var person: Node2D = crowd[i]
		var close: bool = false
		for j: int in range(i + 1, crowd.size()):
			var gap: Vector2 = ((crowd[j] as Node2D).position - person.position).abs()
			if gap.x < 16.0 and gap.y < 10.0:
				close = true
				break
		var since: float = person.get(&"touching")
		if close and since <= 0.5 and since + delta > 0.5:
			overlaps += 1
		person.set(&"touching", since + delta if close else 0.0)


func _taken(at: Vector2) -> bool:
	return reserved.any(func(r: Rect2) -> bool: return r.has_point(at))


func _crowded(at: Vector2, room: Vector2 = SHOULDER) -> bool:
	for node: Node in get_children():
		var gap: Vector2 = ((node as Node2D).position - at).abs()
		if gap.x < room.x and gap.y < room.y:
			return true
	return false


## Walkers placed anywhere nearby, so the street is busy before it is seen.
func _warm(centre: Vector2) -> void:
	var target: int = _wanted(centre)
	if target == 0:
		return
	_fill_standing(centre, target, true)
	for i: int in target * 4:
		if near_count() >= target:
			return
		_add_moving(centre, true)


func _drop(person: Node2D) -> void:
	_held.erase(int(person.get(&"spot")))
	remove_child(person)
	person.queue_free()


## Fills the nearby box up to the target, or thins it out.
func _fill(centre: Vector2) -> void:
	var target: int = _wanted(centre)
	var near: int = near_count()
	if near > target:
		# Those out of sight go first; nobody vanishes in front of the player.
		for node: Node in get_children():
			var person: Node2D = node
			if near <= target:
				break
			if not _in_sight(person.position, centre):
				_drop(person)
				near -= 1
		return
	_fill_standing(centre, target)
	for i: int in mini(SPAWNS_PER_TICK, target - near_count()):
		_add_moving(centre)


## People with a fixed place: waiting at a stop, talking, delivering. Each
## group of spots has its own key range.
func _fill_standing(centre: Vector2, target: int, anywhere: bool = false) -> void:
	var limit: int = int(target * 0.45)
	var standing: int = _held.size()
	for i: int in waits.size():
		if standing >= limit:
			return
		if _within(waits[i], centre, NEAR) and not _held.has(i) and (anywhere or not _in_sight(waits[i], centre, SCREEN * 0.6)):
			# Leave room for shoulders and bags without moving the pole or its sound zone.
			var shift := Vector2([-20, -4, 4, 20][i % 4], -6 if i % 2 else 0)
			if _taken(waits[i] + shift) or _crowded(waits[i] + shift):
				continue
			_stand(i, waits[i] + shift, Vector2.DOWN, Ped.Kind.WAITING)
			standing += 1
	for i: int in groups.size():
		var key: int = 1000 + i * 2
		if standing + 2 > limit or _held.has(key) or _held.has(key + 1):
			continue
		if not _within(groups[i], centre, NEAR) or (not anywhere and _in_sight(groups[i], centre, SCREEN * 0.6)) \
				or _taken(groups[i]):
			continue
		for n: int in 2:
			var offset := Vector2(24, 6 if i % 2 else -6) * (1 if n else -1)
			_stand(key + n, groups[i] + offset, -offset, Ped.Kind.CHATTING)
			standing += 1
	for i: int in deliveries.size():
		var key: int = 2000 + i
		if standing < limit and _within(deliveries[i][0], centre, NEAR) and not _held.has(key) \
				and (anywhere or not discreet or not _in_sight(deliveries[i][0], centre)):
			var worker: Node2D = _make(deliveries[i][0], _delivery, Vector2.DOWN, false)
			worker.set(&"kind", Ped.Kind.WORKER)
			worker.set(&"spot", key)
			worker.set(&"loop", deliveries[i])
			worker.set(&"speed", 45.0)
			_held[key] = true
			standing += 1


func _stand(key: int, at: Vector2, facing: Vector2, kind: int) -> void:
	var roster: Array[String] = _waiting if kind == Ped.Kind.WAITING else _chatting
	var person: Node2D = _make(at, roster[posmod(key, roster.size())], facing, false)
	person.call(&"stand", kind, facing, key)
	person.set(&"spot", key)
	_held[key] = true


func _make(at: Vector2, look: String, facing: Vector2, fade_in: bool) -> Node2D:
	var person: Node2D = Ped.new()
	person.position = at
	person.set_meta(&"look", look)
	add_child(person)
	person.call(&"setup", _frames[look], facing, fade_in)
	return person


func _add_moving(centre: Vector2, anywhere: bool = false) -> void:
	var roll: float = rng.randf()
	# Draw without replacement so consecutive arrivals do not all wear the same coat.
	if _remaining.is_empty():
		_remaining.assign(_looks)
	var look: String = _remaining.pop_at(rng.randi_range(0, _remaining.size() - 1))
	# Out of the subway or a door in view, or in from just off screen.
	if not anywhere and roll < 0.12 and _emerge(centre, _subway_ways(), look):
		return
	if not anywhere and roll < 0.28 and _emerge(centre, doors, look):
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
		if (anywhere or not _in_sight(at, centre)) and _within(at, centre, NEAR):
			var forward: bool = rng.randf() < 0.5
			var way_along: Vector2 = route[1] - route[0] if forward else route[0] - route[1]
			var band: Vector2 = _lane(way_along)
			if _taken(at + band) or _crowded(at + band):
				continue
			var person: Node2D = _make(at + band, _unlike_neighbours(look, at + band), way_along, false)
			var goal: Vector2 = (route[1] if forward else route[0]) + band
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


## A step to the walker's own side, so the two directions don't share a line.
func _lane(way: Vector2) -> Vector2:
	var across: Vector2 = way.normalized().orthogonal()
	return -across * (BAND + rng.randf_range(-4.0, 4.0))


## [param look], or another if someone close already wears it.
func _unlike_neighbours(look: String, at: Vector2) -> String:
	var worn: Array[String] = []
	for node: Node in get_children():
		if (node as Node2D).position.distance_to(at) < SAME_LOOK:
			worn.append(String(node.get_meta(&"look", "")))
	if not worn.has(look):
		return look
	var free: Array[String] = _looks.filter(func(l: String) -> bool: return not worn.has(l))
	return look if free.is_empty() else free[rng.randi() % free.size()]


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
	# The threshold is still occupied: someone else, next time.
	if _taken(way[0]) or _crowded(way[0], SHOULDER * 1.5):
		return false
	var person: Node2D = _make(way[0], _unlike_neighbours(look, way[0]), Vector2.DOWN, true)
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
