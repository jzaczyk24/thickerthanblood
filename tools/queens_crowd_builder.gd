extends RefCounted
## The places a Queens street's crowd uses (brief "Queens Pedestrians"), worked
## out from the street as built: clear sidewalk lines, shop doors, the subway,
## bus stops, delivery loops and crosswalks. Called by build_queens_streets.gd.

const TILE: float = 32.0
## Half the width of a walking lane pair, plus a shoulder.
const LANE: float = 18.0
const SHORTEST: float = 160.0
## Where a sidewalk line may run, pixels in from the street's edge; the first
## with the least in the way wins.
const INSETS: Array[float] = [32.0, 40.0, 26.0, 48.0]
const STAIR_SIZE := Vector2(80, 56)
## Entrances and poles by cast. LIC keeps the underground 7.
const STAIRS: Dictionary = {"astoria": "astoria", "jackson_heights": "jackson_heights", "jamaica": "jamaica"}
const POLES: Dictionary = {"astoria": "blue", "jackson_heights": "blue", "jamaica": "green", "lic": "steel"}

## Ground with something standing on it.
var blocked: Array[Rect2] = []
var _doors: Array[Vector2] = []
var _keep_clear: Array[Rect2] = []


func build(Parts: GDScript, root: Node, world: Node2D, data: Dictionary, plan: Dictionary,
		rects: Dictionary[String, Rect2i]) -> void:
	var crowd_data: Dictionary = data["crowd"]
	_collect(root, Vector2.ZERO)
	var fronts: Array = plan["fronts"]
	for front: Dictionary in fronts:
		_doors.append(front["at"] + Vector2(front["door_x"], 6.0))
	_keep_clear.append(Rect2(plan["spawn"] - Vector2(72, 48), Vector2(144, 96)))

	var subway := PackedVector2Array()
	for i: int in crowd_data.get("subway", []).size():
		var at: Vector2 = _spot(crowd_data["subway"][i], rects)
		var stair := Node2D.new()
		stair.set_script(load("res://src/world/neighborhood/subway_stair.gd"))
		stair.name = "Subway%d" % (i + 1)
		stair.position = at
		if STAIRS.has(crowd_data["cast"]):
			stair.set(&"art", load("res://assets/environment/%s/stair.png" % STAIRS[crowd_data["cast"]]))
		Parts.own(root, world, stair)
		assert(not _keep_clear[0].has_point(at), "%s: stair on the arrival" % data["id"])
		subway.append(at + Vector2(0, 8))
		blocked.append(Rect2(at - Vector2(STAIR_SIZE.x / 2.0, STAIR_SIZE.y), STAIR_SIZE))

	var stops: Array[Vector2] = []
	for i: int in crowd_data.get("bus_stops", []).size():
		var at: Vector2 = _spot(crowd_data["bus_stops"][i], rects)
		var pole: Node2D = (load("res://src/world/props/street_prop.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		pole.set_script(load("res://src/world/props/bus_stop.gd"))
		pole.name = "BusStop%d" % (i + 1)
		pole.position = at
		pole.set(&"texture", load("res://assets/environment/queens/stop_%s.png" % POLES[crowd_data["cast"]]))
		pole.set(&"base", Vector2i(12, 84))
		pole.set(&"footprint_radius", 3.0)
		Parts.own(root, world, pole)
		stops.append(at)
		blocked.append(Rect2(at - Vector2(4, 6), Vector2(8, 8)))

	var routes: Array[PackedVector2Array] = _routes(plan, rects)
	var doors: Array[PackedVector2Array] = []
	var deliveries: Array[PackedVector2Array] = []
	var groups := PackedVector2Array()
	for front: Dictionary in fronts:
		var door: Vector2 = front["at"] + Vector2(front["door_x"], 0.0)
		var way := PackedVector2Array([door + Vector2(0, 8), door + Vector2(0, 40)])
		var join: Vector2 = _nearest(routes, way[1])
		if join != Vector2.INF and join.distance_to(way[1]) < 320.0 and _clear(way[0], way[1], 8.0) and _clear(way[1], join, 4.0):
			way.append(join)
			doors.append(way)
		var from: Vector2 = door + Vector2(96, 40)
		var to: Vector2 = door + Vector2(-96, 40)
		if front["goods"] and _clear(from, to, 8.0):
			deliveries.append(PackedVector2Array([from, to]))
	for front: Dictionary in fronts:
		for side: float in [-128.0, 128.0]:
			var at: Vector2 = front["at"] + Vector2(float(front["door_x"]) + side, 24.0)
			if _stands(at) and _stands(at + Vector2(28, 0)) and _stands(at - Vector2(28, 0)) \
					and not Array(groups).any(func(g: Vector2) -> bool: return g.distance_to(at) < 200.0):
				groups.append(at)
				break
	var waits := PackedVector2Array()
	for at: Vector2 in stops:
		for n: int in [-2, -1, 1, 2]:
			var spot: Vector2 = at + Vector2(n * 24.0, 4.0)
			if _stands(spot):
				waits.append(spot)

	_sounds(Parts, root, world, data, rects, subway, stops)

	var crowd := Node2D.new()
	crowd.set_script(load("res://src/world/pedestrians/pedestrian_director.gd"))
	crowd.name = "Pedestrians"
	crowd.set(&"neighborhood", crowd_data["cast"])
	crowd.set(&"crowding", float(crowd_data["crowding"]))
	crowd.set(&"discreet", true)
	crowd.set(&"routes", routes)
	crowd.set(&"doors", doors)
	crowd.set(&"subway", subway)
	crowd.set(&"waits", waits)
	crowd.set(&"groups", groups)
	crowd.set(&"deliveries", deliveries)
	crowd.set(&"crosswalks", _crosswalks(plan, rects, routes))
	crowd.set(&"blocked", blocked)
	Parts.own(root, world, crowd)
	print("  crowd: %d routes, %d doors, %d stairs, %d queue spots, %d groups, %d deliveries"
			% [routes.size(), doors.size(), subway.size(), waits.size(), groups.size(), deliveries.size()])


## The street's own sounds ([LocalSound]): along a street, along the west
## shore, or at the first bus stop.
func _sounds(Parts: GDScript, root: Node, world: Node2D, data: Dictionary, rects: Dictionary[String, Rect2i],
		_subway: PackedVector2Array, stops: Array[Vector2]) -> void:
	for entry: Dictionary in data.get("sounds", []):
		var sound := Node2D.new()
		sound.set_script(load("res://src/audio/local_sound.gd"))
		sound.name = String(entry["id"]).to_pascal_case()
		var from := Vector2.ZERO
		var to := Vector2.ZERO
		if entry.has("street"):
			var road := Rect2(Vector2(rects[entry["street"]].position) * TILE, Vector2(rects[entry["street"]].size) * TILE)
			var down: bool = road.size.y > road.size.x
			from = Vector2(road.get_center().x, road.position.y) if down else Vector2(road.position.x, road.get_center().y)
			to = Vector2(road.get_center().x, road.end.y) if down else Vector2(road.end.x, road.get_center().y)
		elif entry.has("shore_x"):
			from = Vector2(float(entry["shore_x"]) * TILE, 0.0)
			to = Vector2(from.x, 100000.0)
		else:
			from = stops[0]
			to = from
		sound.set(&"id", StringName(String(entry["id"])))
		sound.set(&"mode", entry.get("mode", "repeat"))
		sound.set(&"from", from)
		sound.set(&"to", to)
		var every: Array = entry.get("every", [20.0, 40.0])
		sound.set(&"every_min", float(every[0]))
		sound.set(&"every_max", float(every[1]))
		sound.set(&"volume_db", float(entry.get("db", -10.0)))
		sound.set(&"reach", float(entry.get("reach", 520.0)))
		Parts.own(root, world, sound)


## A place on a street's sidewalk, {street, at, dx, side}, as for the car.
func _spot(entry: Dictionary, rects: Dictionary[String, Rect2i]) -> Vector2:
	var road: Rect2i = rects[entry["street"]]
	var cross: Rect2i = rects[entry["at"]]
	var dx: int = int(entry["dx"])
	var x: float = (cross.end.x + dx if dx > 0 else cross.position.x + dx) * TILE
	var south: bool = entry.get("side", "north") == "south"
	return Vector2(x, road.end.y * TILE - 20.0 if south else road.position.y * TILE + 56.0)


func _collect(node: Node, origin: Vector2) -> void:
	var here: Vector2 = origin + ((node as Node2D).position if node is Node2D else Vector2.ZERO)
	if node is CollisionShape2D and node.get_parent() is StaticBody2D:
		var shape: CollisionShape2D = node
		if not shape.disabled and shape.shape != null:
			var rect: Rect2 = shape.shape.get_rect()
			blocked.append(Rect2(rect.position + here, rect.size))
		return
	if node is CollisionPolygon2D and node.get_parent() is StaticBody2D:
		var points: PackedVector2Array = (node as CollisionPolygon2D).polygon
		var box := Rect2(points[0], Vector2.ZERO)
		for point: Vector2 in points:
			box = box.expand(point)
		blocked.append(Rect2(box.position + here, box.size))
		return
	for child: Node in node.get_children():
		_collect(child, here)


func _hits(at: Vector2, grow: float) -> bool:
	for rect: Rect2 in blocked:
		if rect.grow(grow).has_point(at):
			return true
	return false


func _clear(from: Vector2, to: Vector2, grow: float) -> bool:
	var steps: int = maxi(1, ceili(from.distance_to(to) / 8.0))
	for i: int in steps + 1:
		if _hits(from.lerp(to, float(i) / steps), grow):
			return false
	return true


## Somewhere a person may stand: clear, off every doorway and the arrival.
func _stands(at: Vector2) -> bool:
	return not _hits(at, 14.0) and not _doors.any(func(d: Vector2) -> bool: return d.distance_to(at) < 64.0) \
			and not _keep_clear.any(func(r: Rect2) -> bool: return r.has_point(at))


## The stretches of [param from]-[param to] where both lanes are clear.
func _stretches(from: Vector2, to: Vector2) -> Array[PackedVector2Array]:
	var along: Vector2 = (to - from).normalized()
	var across: Vector2 = along.orthogonal()
	var length: float = from.distance_to(to)
	var out: Array[PackedVector2Array] = []
	var start: float = -1.0
	var t: float = 0.0
	while t <= length + 8.0:
		var at: Vector2 = from + along * minf(t, length)
		var open: bool = t <= length and not (_hits(at, 6.0) or _hits(at + across * LANE, 4.0) or _hits(at - across * LANE, 4.0))
		if open and start < 0.0:
			start = t
		elif not open and start >= 0.0:
			var end: float = minf(t - 8.0, length)
			if end - start >= SHORTEST:
				out.append(PackedVector2Array([from + along * start, from + along * end]))
			start = -1.0
		t += 8.0
	return out


static func _length(parts: Array[PackedVector2Array]) -> float:
	var total: float = 0.0
	for part: PackedVector2Array in parts:
		total += part[0].distance_to(part[1])
	return total


func _best(lines: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var best: Array[PackedVector2Array] = []
	for line: PackedVector2Array in lines:
		var parts: Array[PackedVector2Array] = _stretches(line[0], line[1])
		if _length(parts) > _length(best) + 64.0:
			best = parts
	return best


## One line down each side of every street, a third down a pedestrian street,
## and the boardwalk and the diagonal where there are any.
func _routes(plan: Dictionary, rects: Dictionary[String, Rect2i]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for street: Dictionary in plan["streets"]:
		var tiles: Rect2i = rects[street["name"]]
		var road := Rect2(Vector2(tiles.position) * TILE, Vector2(tiles.size) * TILE)
		var down: bool = road.size.y > road.size.x
		for side: int in [0, 1]:
			var lines: Array[PackedVector2Array] = []
			for inset: float in INSETS:
				if down:
					var x: float = road.position.x + inset if side == 0 else road.end.x - inset
					lines.append(PackedVector2Array([Vector2(x, road.position.y + TILE), Vector2(x, road.end.y - TILE)]))
				else:
					var y: float = road.position.y + inset if side == 0 else road.end.y - inset
					lines.append(PackedVector2Array([Vector2(road.position.x + TILE, y), Vector2(road.end.x - TILE, y)]))
			out.append_array(_best(lines))
		if tiles in plan["paved"]:
			var middle: Vector2 = road.get_center()
			out.append_array(_stretches(Vector2(middle.x, road.position.y + TILE), Vector2(middle.x, road.end.y - TILE)) if down
					else _stretches(Vector2(road.position.x + TILE, middle.y), Vector2(road.end.x - TILE, middle.y)))
	for walk: Rect2i in plan["walks"]:
		var area := Rect2(Vector2(walk.position) * TILE, Vector2(walk.size) * TILE)
		for y: float in [area.position.y + 40.0, area.end.y - 40.0]:
			out.append_array(_stretches(Vector2(area.position.x + TILE, y), Vector2(area.end.x, y)))
	for diagonal: Dictionary in plan["diagonals"]:
		var corner: Vector2 = Vector2(diagonal["corner"]) * TILE
		var reach := Vector2.ONE * (2.0 * int(diagonal["steps"]) - 2.0) * TILE
		for x: float in [2.5 * TILE, 4.5 * TILE]:
			var from: Vector2 = corner + Vector2(x, 0)
			out.append_array(_stretches(from, from - reach))
	return out


static func _nearest(routes: Array[PackedVector2Array], at: Vector2) -> Vector2:
	var best := Vector2.INF
	for route: PackedVector2Array in routes:
		var point: Vector2 = Geometry2D.get_closest_point_to_segment(at, route[0], route[1])
		if at.distance_to(point) < at.distance_to(best):
			best = point
	return best


## Where a sidewalk line crosses another road, step over to the painted
## stripes just outside the crossing.
func _crosswalks(plan: Dictionary, rects: Dictionary[String, Rect2i], routes: Array[PackedVector2Array]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for route: PackedVector2Array in routes:
		var down: bool = is_equal_approx(route[0].x, route[1].x)
		if not down and not is_equal_approx(route[0].y, route[1].y):
			continue
		var line: float = route[0].x if down else route[0].y
		for own: Dictionary in plan["streets"]:
			var mine: Rect2i = rects[own["name"]]
			var box := Rect2(Vector2(mine.position) * TILE, Vector2(mine.size) * TILE)
			if (mine.size.y > mine.size.x) != down or not box.has_point(route[0]):
				continue
			for other: Dictionary in plan["streets"]:
				var theirs: Rect2i = rects[other["name"]]
				if (theirs.size.y > theirs.size.x) == down or not theirs.intersects(mine) or theirs in plan["paved"]:
					continue
				var road := Rect2(Vector2(theirs.position) * TILE, Vector2(theirs.size) * TILE)
				var first: bool = line < (box.get_center().x if down else box.get_center().y)
				var at: float = (box.position.x - 16.0 if first else box.end.x + 16.0) if down \
						else (box.position.y - 16.0 if first else box.end.y + 16.0)
				var from: float = (road.position.y if down else road.position.x) + TILE
				var to: float = (road.end.y if down else road.end.x) - TILE
				var probe: Vector2 = Vector2(at, from + 80.0) if down else Vector2(from + 80.0, at)
				if not _hits(probe, 4.0):
					out.append({"axis": "y" if down else "x", "line": line, "from": from, "to": to, "at": at})
	return out
