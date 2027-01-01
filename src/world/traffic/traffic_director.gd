class_name TrafficDirector
extends Node2D
## Street traffic, started in Flushing (FL02) and laid on other Queens maps by
## their own tables (docs/traffic/QUEENS_TRAFFIC.md): straight lanes, only as
## far as the camera needs. Vehicles queue, take turns at crossings, never stop
## on one they can't leave, and wait for the party and for anyone already in
## the road. Nothing here is saved.
##
## A table either gives each lane one crossing ("stop" and "clear", Flushing) or
## names a "neighborhood", whose street table places a box at every street the
## lane passes; boxes where both axes run take turns independently.

const DATA: String = "res://data/flushing/traffic.json"
const TILE: float = 32.0
## Half a seven-tile street plus its striped crosswalk, px.
const BOX_HALF: float = 144.0
const Vehicle: GDScript = preload("res://src/world/traffic/vehicle.gd")
const Density: GDScript = preload("res://src/world/pedestrians/pedestrian_density.gd")

## Half the screen, px.
const VIEW := Vector2(320, 180)
## Clear road kept behind a leader and short of a person.
const GAP: float = 28.0
const ACCEL: float = 90.0
const BRAKE: float = 220.0
const MAX_PER_LANE: int = 4
const MAX_ACTIVE: int = 10
const MIN_GREEN: float = 6.0
## A car passing this near across the lane can be heard.
const PASS_NEAR: float = 120.0

## Set by a development slice so a run repeats; 0 is a fresh shuffle.
static var qa_seed: int = 0

var data: Dictionary = {}
var rng := RandomNumberGenerator.new()
## Lane id -> vehicles, leader first.
var lanes: Dictionary[String, Array] = {}
## Which axis may enter the (first) crossing.
var green: String:
	get:
		return "x" if _junctions.is_empty() else _junctions.values()[0].axis
var max_queue: int = 0
## Ticks a person overlapped a standing vehicle: they walked into it.
var clip_ticks: int = 0
## Ticks a vehicle moved while overlapping a person. Should stay zero.
var driven_into: int = 0
## Overridable: the rectangles people stand on. Set by the level.
var people: Callable = func() -> Array[Rect2]: return [] as Array[Rect2]
## Overridable: the middle of the view.
var view_center: Callable = func() -> Vector2: return Vector2.ZERO

## One crossing's turn taking.
class Junction:
	extends RefCounted
	var axis: String = "x"
	var time: float = 0.0
	var switching: bool = false
	var axes: Dictionary[String, bool] = {}


var _junctions: Dictionary[String, Junction] = {}
## Lane id -> its boxes, in the order met: {stop, clear (progress), key}.
var _boxes: Dictionary[String, Array] = {}
var _next_gap: Dictionary[String, float] = {}
var _active: Dictionary[String, bool] = {}
var _pass_cooldown: float = 0.0


func _init(data_path: String = DATA) -> void:
	y_sort_enabled = true
	data = JSON.parse_string(FileAccess.get_file_as_string(data_path))
	var streets: Array = []
	if data.has("neighborhood"):
		var hood: Neighborhood = load("res://data/neighborhoods/%s.tres" % data["neighborhood"])
		streets = hood.streets
	for lane: Dictionary in data["lanes"]:
		var lane_id: String = lane["id"]
		lanes[lane_id] = []
		_boxes[lane_id] = _boxes_of(lane, streets)
		for box: Dictionary in _boxes[lane_id]:
			if not _junctions.has(box["key"]):
				_junctions[box["key"]] = Junction.new()
			_junctions[box["key"]].axes[lane["axis"]] = true


static func _boxes_of(lane: Dictionary, streets: Array) -> Array:
	var sign_of: float = float(lane["dir"])
	if lane.has("stop"):
		return [{"stop": float(lane["stop"]) * sign_of, "clear": float(lane["clear"]) * sign_of, "key": "main"}]
	var across_axis: int = 1 if lane["axis"] == "x" else 0
	var along_axis: int = 1 - across_axis
	var at: float = float(lane["at"])
	# The street the lane runs down, for naming the crossing alike from both.
	var own: float = at
	for street: Dictionary in streets:
		var points: PackedVector2Array = street["points"]
		if is_equal_approx(points[0][across_axis], points[1][across_axis]) \
				and absf(points[0][across_axis] * TILE - at) < TILE * 2.0:
			own = points[0][across_axis] * TILE
	var out: Array = []
	var ends := Vector2(float(lane["extent"][0]), float(lane["extent"][1]))
	for street: Dictionary in streets:
		var points: PackedVector2Array = street["points"]
		if not is_equal_approx(points[0][along_axis], points[1][along_axis]):
			continue
		var center: float = points[0][along_axis] * TILE
		var from: float = minf(points[0][across_axis], points[1][across_axis]) * TILE
		var to: float = maxf(points[0][across_axis], points[1][across_axis]) * TILE
		if center < ends.x or center > ends.y or at < from or at > to:
			continue
		var key: String = "%d_%d" % ([center, own] if lane["axis"] == "x" else [own, center])
		out.append({"stop": center * sign_of - BOX_HALF, "clear": center * sign_of + BOX_HALF, "key": key})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["stop"] < b["stop"])
	return out


## The crossings a lane passes, in order, as {stop, clear, key} in progress.
func boxes(lane_id: String) -> Array:
	return _boxes[lane_id]


## True where lanes of both axes pass, so they take turns.
func is_signalled(key: String) -> bool:
	return _junctions[key].axes.size() > 1


func _on_box(lane_id: String, from: float, to: float) -> Dictionary:
	for box: Dictionary in _boxes[lane_id]:
		if to > float(box["stop"]) and from < float(box["clear"]):
			return box
	return {}


func _ready() -> void:
	if qa_seed != 0:
		rng.seed = qa_seed
	else:
		rng.randomize()


func lane_data(lane_id: String) -> Dictionary:
	for lane: Dictionary in data["lanes"]:
		if lane["id"] == lane_id:
			return lane
	return {}


func vehicle_count() -> int:
	var count: int = 0
	for lane_id: String in lanes:
		count += lanes[lane_id].size()
	return count


## Progress along a lane: grows the way the traffic goes.
static func progress(lane: Dictionary, at: Vector2) -> float:
	return (at.x if lane["axis"] == "x" else at.y) * float(lane["dir"])


static func point(lane: Dictionary, u: float) -> Vector2:
	var along: float = u * float(lane["dir"])
	return Vector2(along, float(lane["at"])) if lane["axis"] == "x" else Vector2(float(lane["at"]), along)


func _view() -> Rect2:
	var center: Vector2 = view_center.call()
	return Rect2(center - VIEW, VIEW * 2.0)


func visible_now(vehicle: Node2D) -> bool:
	var box: Rect2 = vehicle.call(&"footprint")
	var clip: Vector2 = vehicle.get(&"clip")
	if clip != Vector2.ZERO:
		# Past a road's end it is behind the buildings, and not drawn.
		var sideways: bool = vehicle.get(&"heading") in ["e", "w"]
		var tall: float = 0.0 if sideways else float(vehicle.get(&"height"))
		if (box.end.x if sideways else box.end.y) <= clip.x - tall or (box.position.x if sideways else box.position.y) >= clip.y:
			return false
	# The art stands taller than its footprint.
	box = box.grow_individual(8, float(vehicle.get(&"height")), 8, 8)
	return box.intersects(_view())


## [from, to] in progress of the stretch this lane keeps traffic on.
func _window(lane: Dictionary) -> Vector2:
	var center: float = progress(lane, view_center.call())
	var half: float = (VIEW.x if lane["axis"] == "x" else VIEW.y) + 420.0
	var ends := Vector2(float(lane["extent"][0]), float(lane["extent"][1])) * float(lane["dir"])
	return Vector2(maxf(center - half, minf(ends.x, ends.y)), minf(center + half, maxf(ends.x, ends.y)))


func _wanted(lane: Dictionary) -> bool:
	if Density.call(&"target") == 0:
		return false
	var center: Vector2 = view_center.call()
	var across: float = absf((center.y if lane["axis"] == "x" else center.x) - float(lane["at"]))
	var reach: float = (VIEW.y if lane["axis"] == "x" else VIEW.x) + 260.0
	var window: Vector2 = _window(lane)
	return across < reach and window.y > window.x


func _make(lane: Dictionary, kind: String, u: float) -> Node2D:
	var spec: Dictionary = data["vehicles"][kind]
	var vehicle: Node2D = Vehicle.new()
	vehicle.set(&"id", kind)
	vehicle.set(&"heading", lane["dirname"])
	var skins: Array = spec.get("skins", [kind])
	vehicle.set(&"skin", skins[rng.randi() % skins.size()])
	vehicle.set(&"length", float(spec["length"]))
	vehicle.set(&"depth", float(spec["depth"]))
	vehicle.set(&"height", float(spec["height"]))
	vehicle.set(&"color", Color(String(spec["colors"][rng.randi() % spec["colors"].size()])))
	vehicle.set(&"cruise", rng.randf_range(80.0, 125.0))
	vehicle.set(&"speed", vehicle.get(&"cruise"))
	vehicle.position = point(lane, u)
	if data.has("neighborhood"):
		vehicle.set(&"clip", Vector2(float(lane["extent"][0]), float(lane["extent"][1])))
	add_child(vehicle)
	return vehicle


func _pick() -> String:
	var mix: Array = data["traffic"]
	return mix[rng.randi() % mix.size()]


## Fills a lane that has just come into play, so the street is already moving.
func _seed(lane: Dictionary) -> void:
	var window: Vector2 = _window(lane)
	var u: float = window.y - rng.randf_range(80.0, 200.0)
	var list: Array = lanes[lane["id"]]
	# What is still there keeps its place; newcomers only join behind it.
	if not list.is_empty():
		return
	while u > window.x and list.size() < MAX_PER_LANE - 1 and vehicle_count() < MAX_ACTIVE:
		var kind: String = _pick()
		var length: float = data["vehicles"][kind]["length"]
		var at: float = u - length / 2.0
		if _spot_clear(lane, at, length, float(data["vehicles"][kind]["depth"])):
			list.append(_make(lane, kind, at))
		u = at - length / 2.0 - rng.randf_range(140.0, 420.0)


## No one in or just ahead of the spot, and it isn't on a crossing.
func _spot_clear(lane: Dictionary, u: float, length: float, depth: float) -> bool:
	if not _on_box(lane["id"], u - length / 2.0, u + length / 2.0).is_empty():
		return false
	for rect: Rect2 in people.call():
		var span: Dictionary = _span(lane, rect, depth)
		if not span.is_empty() and float(span["far"]) > u - length / 2.0 and float(span["near"]) < u + length / 2.0 + 160.0:
			return false
	return true


## Where [param rect] sits along the lane, {} if it isn't in it.
static func _span(lane: Dictionary, rect: Rect2, depth: float) -> Dictionary:
	var at: float = float(lane["at"])
	var across_from: float = rect.position.y if lane["axis"] == "x" else rect.position.x
	var across_to: float = rect.end.y if lane["axis"] == "x" else rect.end.x
	if across_to < at - depth / 2.0 - 6.0 or across_from > at + depth / 2.0 + 6.0:
		return {}
	var a: float = progress(lane, rect.position)
	var b: float = progress(lane, rect.end)
	return {"near": minf(a, b), "far": maxf(a, b)}


## The Q14 standing at its kerb bay, about to pull out. False if the lane
## has something there already, or this map has no bay.
func stage_bus(dwell: float = 2.5) -> bool:
	if not data.has("kerb_bay"):
		return false
	var bay: Dictionary = data["kerb_bay"]
	var lane: Dictionary = lane_data(bay["lane"])
	var u: float = progress(lane, Vector2(float(bay["at"]), float(lane["at"])))
	var spec: Dictionary = data["vehicles"]["q14"]
	var list: Array = lanes[lane["id"]]
	for vehicle: Node2D in list.duplicate():
		if absf(progress(lane, vehicle.position) - u) < (float(vehicle.get(&"length")) + float(spec["length"])) / 2.0 + GAP * 2.0:
			list.erase(vehicle)
			vehicle.free()
	if not _spot_clear(lane, u, float(spec["length"]), float(spec["depth"])):
		return false
	var bus: Node2D = _make(lane, "q14", u)
	bus.set(&"speed", 0.0)
	bus.set(&"cruise", 95.0)
	bus.set(&"dwell", dwell)
	var index: int = 0
	while index < list.size() and progress(lane, (list[index] as Node2D).position) > u:
		index += 1
	list.insert(index, bus)
	_active[lane["id"]] = true
	return true


func _physics_process(delta: float) -> void:
	_pass_cooldown = maxf(0.0, _pass_cooldown - delta)
	var rects: Array[Rect2] = people.call()
	for lane: Dictionary in data["lanes"]:
		var lane_id: String = lane["id"]
		var wanted: bool = _wanted(lane)
		if wanted and not _active.get(lane_id, false):
			_seed(lane)
		_active[lane_id] = wanted
		_drive(lane, delta, rects)
		_retire(lane, wanted)
		if wanted:
			_spawn(lane)
	_signals(delta)


func _drive(lane: Dictionary, delta: float, rects: Array[Rect2]) -> void:
	var list: Array = lanes[lane["id"]]
	var lane_boxes: Array = _boxes[lane["id"]]
	var leader_rear: float = INF
	var queued: int = 0
	for vehicle: Node2D in list:
		var length: float = vehicle.get(&"length")
		var depth: float = vehicle.get(&"depth")
		var u: float = progress(lane, vehicle.position)
		var front: float = u + length / 2.0
		var rear: float = u - length / 2.0
		# Free road ahead of the bumper.
		var room: float = leader_rear - front
		var touched: bool = false
		for rect: Rect2 in rects:
			var span: Dictionary = _span(lane, rect, depth)
			if span.is_empty() or float(span["far"]) <= rear:
				continue
			room = minf(room, float(span["near"]) - front)
			if (vehicle.call(&"footprint") as Rect2).intersects(rect):
				touched = true
		# The first crossing it has not yet left.
		var box: Dictionary = {}
		for each: Dictionary in lane_boxes:
			if rear < float(each["clear"]):
				box = each
				break
		if vehicle.get(&"reserved"):
			if box.is_empty() or box["key"] != vehicle.get(&"holding"):
				vehicle.set(&"reserved", false)
		elif not box.is_empty() and front <= float(box["stop"]) + 1.0:
			var stop: float = box["stop"]
			var speed_now: float = vehicle.get(&"speed")
			var near: bool = stop - front <= speed_now * speed_now / (2.0 * BRAKE) + 60.0
			# Never enter a crossing there is no room to leave.
			var fits: bool = room >= float(box["clear"]) - front + length + GAP
			var junction: Junction = _junctions[box["key"]]
			var go: bool = junction.axes.size() < 2 or (junction.axis == lane["axis"] and not junction.switching)
			if near and fits and go:
				vehicle.set(&"reserved", true)
				vehicle.set(&"holding", box["key"])
			else:
				room = minf(room, stop - front + GAP)
		var dwell: float = vehicle.get(&"dwell")
		if dwell > 0.0:
			vehicle.set(&"dwell", dwell - delta)
			if dwell - delta <= 0.0:
				FlushingSound.play(vehicle, &"q14_depart")
			room = 0.0
		var limit: float = minf(float(vehicle.get(&"cruise")), sqrt(2.0 * BRAKE * maxf(0.0, room - GAP)))
		var speed: float = vehicle.get(&"speed")
		speed = minf(limit, speed + ACCEL * delta)
		# Whatever steps out, the bumper never moves past the free road.
		var advance: float = minf(speed * delta, maxf(0.0, room - GAP))
		vehicle.set(&"speed", speed if advance > 0.0 else 0.0)
		if touched:
			if advance > 0.0:
				driven_into += 1
			else:
				clip_ticks += 1
		if advance > 0.0:
			vehicle.position = point(lane, u + advance)
			if vehicle.get(&"clip") != Vector2.ZERO:
				vehicle.queue_redraw()
		else:
			queued += 1
		_pass_by(lane, vehicle)
		leader_rear = rear + advance
	max_queue = maxi(max_queue, queued)


func _pass_by(lane: Dictionary, vehicle: Node2D) -> void:
	if vehicle.get(&"sounded") or float(vehicle.get(&"speed")) < 60.0:
		return
	var ear: Vector2 = view_center.call()
	var offset: Vector2 = vehicle.position - ear
	var along: float = offset.x if lane["axis"] == "x" else offset.y
	var across: float = offset.y if lane["axis"] == "x" else offset.x
	if absf(along) > 40.0 or absf(across) > PASS_NEAR:
		return
	vehicle.set(&"sounded", true)
	if _pass_cooldown <= 0.0 and rng.randf() < 0.6:
		_pass_cooldown = 3.0
		FlushingSound.play(vehicle, &"car_pass_01" if rng.randf() < 0.5 else &"car_pass_02", -4.0)


## Only what nobody can see goes.
func _retire(lane: Dictionary, wanted: bool) -> void:
	var list: Array = lanes[lane["id"]]
	var window: Vector2 = _window(lane)
	for vehicle: Node2D in list.duplicate():
		var u: float = progress(lane, vehicle.position)
		var half: float = float(vehicle.get(&"length")) / 2.0
		var gone: bool = not wanted or u - half > window.y or u + half < window.x - 500.0
		if gone and not visible_now(vehicle):
			list.erase(vehicle)
			remove_child(vehicle)
			vehicle.queue_free()


func _spawn(lane: Dictionary) -> void:
	var list: Array = lanes[lane["id"]]
	if list.size() >= MAX_PER_LANE or vehicle_count() >= MAX_ACTIVE:
		return
	var lane_id: String = lane["id"]
	if not _next_gap.has(lane_id):
		_next_gap[lane_id] = rng.randf_range(140.0, 460.0)
	var window: Vector2 = _window(lane)
	var kind: String = _pick()
	var length: float = data["vehicles"][kind]["length"]
	var u: float = window.x + length / 2.0
	# An entry that falls on a crossing comes in from behind it instead.
	var box: Dictionary = _on_box(lane_id, u - length / 2.0, u + length / 2.0)
	if not box.is_empty():
		u = float(box["stop"]) - length / 2.0 - 1.0
		# Coming down from the road's top end the roof shows first: start
		# further back, out of sight.
		if data.has("neighborhood") and lane["axis"] == "y" and lane["dir"] > 0:
			u -= float(data["vehicles"][kind]["height"])
	if not list.is_empty():
		var last: Node2D = list.back()
		if progress(lane, last.position) - float(last.get(&"length")) / 2.0 < u + length / 2.0 + _next_gap[lane_id]:
			return
	if not _spot_clear(lane, u, length, float(data["vehicles"][kind]["depth"])):
		return
	var vehicle: Node2D = _make(lane, kind, u)
	if visible_now(vehicle):
		remove_child(vehicle)
		vehicle.free()
		return
	list.append(vehicle)
	_next_gap.erase(lane_id)


## Each crossing's two flows take turns, and it empties before the other starts.
func _signals(delta: float) -> void:
	var holding: Dictionary[String, int] = {}
	var waiting: Dictionary[String, int] = {}
	for lane: Dictionary in data["lanes"]:
		for vehicle: Node2D in lanes[lane["id"]]:
			if vehicle.get(&"reserved"):
				var held: String = vehicle.get(&"holding")
				holding[held] = holding.get(held, 0) + 1
				continue
			var front: float = progress(lane, vehicle.position) + float(vehicle.get(&"length")) / 2.0
			for box: Dictionary in _boxes[lane["id"]]:
				var stop: float = box["stop"]
				if front <= stop + 1.0 and stop - front < 120.0:
					var queue: String = "%s:%s" % [box["key"], lane["axis"]]
					waiting[queue] = waiting.get(queue, 0) + 1
					break
	for key: String in _junctions:
		var junction: Junction = _junctions[key]
		junction.time += delta
		var held: int = holding.get(key, 0)
		var other: String = "y" if junction.axis == "x" else "x"
		var mine: int = waiting.get("%s:%s" % [key, junction.axis], 0)
		if not junction.switching and waiting.get("%s:%s" % [key, other], 0) > 0 \
				and (junction.time >= MIN_GREEN or mine + held == 0):
			junction.switching = true
		if junction.switching and held == 0:
			junction.axis = other
			junction.time = 0.0
			junction.switching = false


## Whether someone on foot at [param from] may step to [param to]: not off the
## kerb in front of a vehicle that is nearly there.
func may_step(from: Vector2, to: Vector2) -> bool:
	for lane: Dictionary in data["lanes"]:
		for vehicle: Node2D in lanes[lane["id"]]:
			var depth: float = vehicle.get(&"depth")
			var spot := Rect2(to - Vector2(10, 8), Vector2(20, 10))
			var was := Rect2(from - Vector2(10, 8), Vector2(20, 10))
			var span: Dictionary = _span(lane, spot, depth)
			# Already in the road: keep going, the traffic waits.
			if span.is_empty() or not _span(lane, was, depth).is_empty():
				continue
			var u: float = progress(lane, vehicle.position)
			var half: float = float(vehicle.get(&"length")) / 2.0
			var ahead: float = float(vehicle.get(&"speed")) * 2.0 + 48.0
			if float(span["far"]) >= u - half and float(span["near"]) <= u + half + ahead:
				return false
	return true
