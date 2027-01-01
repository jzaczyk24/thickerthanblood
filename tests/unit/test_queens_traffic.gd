extends TestCase
## The other Queens maps' traffic (docs/traffic/QUEENS_TRAFFIC.md): each table
## checked against the built street, then a long soak per neighborhood with
## the party and walkers crossing in front of it.

const DT: float = 1.0 / 60.0
const TILE: float = 32.0
const HOODS: Array[String] = ["astoria", "jackson_heights", "jamaica", "long_island_city"]
const TABLE: String = "res://data/traffic/%s.json"
const STREET: String = "res://src/levels/queens/streets/%s.tscn"
## Seconds of each soak.
const SOAK: float = 420.0


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	GameState.reset()


func _traffic(hood: String, center: Vector2) -> TrafficDirector:
	var traffic := TrafficDirector.new(TABLE % hood)
	traffic.view_center = func() -> Vector2: return center
	tree.root.add_child(traffic)
	traffic.set_physics_process(false)
	traffic.rng.seed = 2002
	return traffic


## Each signalled junction of a table, as a map point.
func _junctions(traffic: TrafficDirector) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var seen: Dictionary = {}
	for lane: Dictionary in traffic.data["lanes"]:
		for box: Dictionary in traffic.boxes(lane["id"]):
			var key: String = box["key"]
			if traffic.is_signalled(key) and not seen.has(key):
				seen[key] = true
				var parts: PackedStringArray = key.split("_")
				out.append(Vector2(float(parts[0]), float(parts[1])))
	return out


static func _deepest(data: Dictionary) -> float:
	var out: float = 0.0
	for kind: String in data["traffic"]:
		out = maxf(out, float(data["vehicles"][kind]["depth"]))
	return out


static func _longest(data: Dictionary) -> float:
	var out: float = 0.0
	for kind: String in data["traffic"]:
		out = maxf(out, float(data["vehicles"][kind]["length"]))
	return out


## The strip a lane's vehicles cover, end to end.
static func _strip(lane: Dictionary, depth: float) -> Rect2:
	var from: float = lane["extent"][0]
	var to: float = lane["extent"][1]
	var at: float = lane["at"]
	return Rect2(from, at - depth / 2.0, to - from, depth) if lane["axis"] == "x" \
			else Rect2(at - depth / 2.0, from, depth, to - from)


## The piece of the street a shape belongs to.
static func _owner_of(node: Node) -> String:
	while node.get_parent() != null and node.get_parent().name != "World":
		node = node.get_parent()
	return String(node.name)


## Every solid and every place people arrive at, on the street as built.
func _collect(node: Node, solids: Array, spots: Array) -> void:
	if node is CollisionShape2D and node.get_parent() is StaticBody2D and node.get_parent().name != "Bounds":
		var shape: CollisionShape2D = node
		if not shape.disabled and shape.shape is RectangleShape2D or shape.shape is CircleShape2D:
			var rect: Rect2 = shape.shape.get_rect()
			solids.append([_owner_of(node), Rect2(rect.position + shape.global_position, rect.size)])
	if node is TrafficDirector:
		return
	var script: String = (node.get_script() as Script).resource_path if node.get_script() != null else ""
	if script.ends_with("subway_stair.gd"):
		solids.append([String(node.name), Rect2((node as Node2D).global_position - Vector2(40, 56), Vector2(80, 56))])
	if node is SpawnPoint or script.ends_with("bus_stop.gd") or (node is Area2D and node.name.begins_with("Door_")):
		spots.append([String(node.name), (node as Node2D).global_position])
	for child: Node in node.get_children():
		_collect(child, solids, spots)


func test_every_lane_is_on_road_and_clear_of_everything_built() -> void:
	for hood: String in HOODS:
		var level: Node = (load(STREET % hood) as PackedScene).instantiate()
		tree.root.add_child(level)
		await physics_frames(2)
		var solids: Array = []
		var spots: Array = []
		_collect(level, solids, spots)
		assert_true(solids.any(func(s: Array) -> bool: return s[0] == "DiStefanoCar"), hood + ": the parked car is checked")
		var ground: QueensGround = level.get_node(^"Streets") as QueensGround
		var traffic: TrafficDirector = _traffic(hood, Vector2.ZERO)
		var depth: float = _deepest(traffic.data)
		var player: Vector2 = (level.get_node(^"World/Player") as Node2D).global_position
		# CarArrival drives down here from the arrival (car_arrival.gd).
		var pulling_up := Rect2(player + Vector2(48, -368), Vector2(96, 768))
		for lane: Dictionary in traffic.data["lanes"]:
			var id: String = "%s %s" % [hood, lane["id"]]
			var strip: Rect2 = _strip(lane, depth)
			for solid: Array in solids:
				assert_true(not strip.intersects(solid[1]), "%s runs into %s %s" % [id, solid[0], solid[1]])
			for spot: Array in spots:
				assert_true(not strip.grow(8.0).has_point(spot[1]), "%s covers %s" % [id, spot[0]])
			assert_true(not strip.intersects(pulling_up), id + " crosses where the car pulls up")
			var along: Vector2 = Vector2.RIGHT if lane["axis"] == "x" else Vector2.DOWN
			var step: float = 0.0
			var off_road: int = 0
			while step < strip.size.dot(along) - 1.0:
				var here: Vector2 = strip.position + along * step + strip.size * (Vector2.ONE - along) / 2.0
				var on: bool = false
				for street: Rect2 in ground.streets:
					on = on or street.has_point(here)
				off_road += 0 if on else 1
				step += TILE
			assert_eq(off_road, 0, id + " stays on a road")
			# A vehicle held at one crossing never reaches back into the last.
			var boxes: Array = traffic.boxes(lane["id"])
			for i: int in boxes.size() - 1:
				assert_true(boxes[i + 1]["stop"] - boxes[i]["clear"] >= _longest(traffic.data) + TrafficDirector.GAP * 2.0,
						"%s: room between crossings %d" % [id, i])
		assert_true(_junctions(traffic).size() >= 1, hood + " has a junction where both ways run")
		assert_true(not traffic.data.has("kerb_bay") and not traffic.stage_bus(), hood + " has no bus bay")
		traffic.free()
		level.free()


func test_the_pedestrian_mall_gantry_and_malba_stay_free_of_vehicles() -> void:
	assert_true(not FileAccess.file_exists(TABLE % "malba") and not FileAccess.file_exists(TABLE % "gantry_plaza"))
	var traffic: TrafficDirector = _traffic("jamaica", Vector2.ZERO)
	for lane: Dictionary in traffic.data["lanes"]:
		if lane["axis"] == "y":
			assert_true(absf(float(lane["at"]) - 20080.0) > 224.0, "not down 165th St")
	traffic.free()


## A crowd of rectangles round one junction: the party walking a loop across
## both roads with the followers in its steps, and walkers on the crosswalks
## who come and go.
func _people(at: Vector2, clock: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var time: float = clock[0]
	# Out for half a minute, then on the sidewalk, clear of the road.
	for i: int in 4:
		var t: float = time - i * 0.4
		if fposmod(t, 50.0) < 22.0:
			var feet: Vector2 = at + Vector2(sin(t * 0.55) * 230.0, sin(t * 0.8) * 200.0)
			out.append(Rect2(feet - Vector2(18, 16), Vector2(36, 16)))
	for i: int in 4:
		var t: float = fposmod(time + i * 11.0, 37.0)
		if t < 7.0:
			var side: float = 128.0 if i % 2 == 0 else -128.0
			var cross: float = -128.0 + t * 37.0
			var spot: Vector2 = at + (Vector2(side, cross) if i < 2 else Vector2(cross, side))
			out.append(Rect2(spot - Vector2(10, 8), Vector2(20, 10)))
	return out


func _soak(hood: String) -> void:
	var probe: TrafficDirector = _traffic(hood, Vector2.ZERO)
	var junctions: Array[Vector2] = _junctions(probe)
	probe.free()
	for at: Vector2 in junctions:
		var traffic: TrafficDirector = _traffic(hood, at)
		var clock: Array = [0.0]
		traffic.people = func() -> Array[Rect2]: return _people(at, clock)
		var box := Rect2(at - Vector2.ONE * 112.0, Vector2.ONE * 224.0)
		var still: Dictionary = {}
		var seen: Dictionary = {"clash": 0, "overlap": 0, "moved_into": 0, "longest": 0.0, "x": 0, "y": 0, "most": 0}
		var last: Dictionary = {}
		for i: int in int(SOAK / DT):
			clock[0] = i * DT
			var rects: Array[Rect2] = _people(at, clock)
			traffic._physics_process(DT)
			var all: Array = []
			var axes: Dictionary = {}
			for lane: Dictionary in traffic.data["lanes"]:
				for vehicle: Node2D in traffic.lanes[lane["id"]]:
					var print_now: Rect2 = vehicle.call(&"footprint")
					var key: int = vehicle.get_instance_id()
					if print_now.intersects(box):
						axes[lane["axis"]] = true
					for other: Rect2 in all:
						seen["overlap"] += 1 if print_now.grow(-1.0).intersects(other) else 0
					all.append(print_now)
					var moved: bool = last.has(key) and last[key] != vehicle.position
					if moved:
						for rect: Rect2 in rects:
							seen["moved_into"] += 1 if print_now.grow(-1.0).intersects(rect) else 0
						if print_now.intersects(box):
							seen[lane["axis"]] += 1
					still[key] = 0.0 if moved else float(still.get(key, 0.0)) + DT
					seen["longest"] = maxf(seen["longest"], still[key])
					last[key] = vehicle.position
			seen["clash"] += 1 if axes.size() > 1 else 0
			seen["most"] = maxi(seen["most"], traffic.vehicle_count())
		var where: String = "%s at %s" % [hood, at]
		print("    soak %s: longest stop %.1f s, ticks through x %d y %d, most %d, queue %d"
				% [where, seen["longest"], seen["x"], seen["y"], seen["most"], traffic.max_queue])
		assert_eq(traffic.driven_into, 0, where + ": nobody driven into")
		assert_eq(seen["moved_into"], 0, where + ": nothing moves onto anyone")
		assert_eq(seen["clash"], 0, where + ": never both ways in the crossing")
		assert_eq(seen["overlap"], 0, where + ": no vehicle inside another")
		assert_true(seen["longest"] < 45.0, "%s: no deadlock, longest stop %.1f s" % [where, seen["longest"]])
		assert_true(seen["x"] > 600 and seen["y"] > 600, "%s: both ways keep getting through %d %d" % [where, seen["x"], seen["y"]])
		assert_true(seen["most"] > 0 and seen["most"] <= TrafficDirector.MAX_ACTIVE, "%s: bounded %d" % [where, seen["most"]])
		traffic.free()


func test_soak_astoria() -> void:
	_soak("astoria")


func test_soak_jackson_heights() -> void:
	_soak("jackson_heights")


func test_soak_jamaica() -> void:
	_soak("jamaica")


func test_soak_long_island_city() -> void:
	_soak("long_island_city")


## Both ways reach every junction at once, with nobody about.
func test_simultaneous_approaches_take_turns_and_clear() -> void:
	for hood: String in HOODS:
		var probe: TrafficDirector = _traffic(hood, Vector2.ZERO)
		var junctions: Array[Vector2] = _junctions(probe)
		probe.free()
		for at: Vector2 in junctions:
			var traffic: TrafficDirector = _traffic(hood, at)
			var pair: Array[Node2D] = []
			for lane: Dictionary in traffic.data["lanes"]:
				for box: Dictionary in traffic.boxes(lane["id"]):
					if box["key"] == "%d_%d" % [at.x, at.y]:
						var car: Node2D = traffic._make(lane, "sedan", float(box["stop"]) - 192.0)
						traffic.lanes[lane["id"]].append(car)
						traffic._active[lane["id"]] = true
						pair.append(car)
			assert_eq(pair.size(), 2)
			var gone: Array = [false, false]
			var clash: int = 0
			for i: int in int(30.0 / DT):
				traffic._physics_process(DT)
				var inside: int = 0
				for n: int in 2:
					if not is_instance_valid(pair[n]) or pair[n].is_queued_for_deletion():
						gone[n] = true
						continue
					var print_now: Rect2 = pair[n].call(&"footprint")
					inside += 1 if print_now.intersects(Rect2(at - Vector2.ONE * 112.0, Vector2.ONE * 224.0)) else 0
					gone[n] = gone[n] or print_now.get_center().distance_to(at) > 250.0 and i > 240
				clash += 1 if inside > 1 else 0
			assert_eq(clash, 0, "%s %s: one at a time" % [hood, at])
			assert_true(gone[0] and gone[1], "%s %s: both get through" % [hood, at])
			traffic.free()


func test_no_lane_stops_on_a_crossing_it_cannot_leave() -> void:
	# Jamaica Ave at 165th St's mouth: someone stands just past the crossing.
	var traffic: TrafficDirector = _traffic("jamaica", Vector2(20080, 5744))
	var feet: Array[Rect2] = [Rect2(20080 + 180, 5744, 36, 16)]
	traffic.people = func() -> Array[Rect2]: return feet
	for i: int in int(40.0 / DT):
		traffic._physics_process(DT)
	assert_eq(traffic.driven_into, 0)
	var waiting: int = 0
	for vehicle: Node2D in traffic.lanes["jamaica_e"]:
		var print_now: Rect2 = vehicle.call(&"footprint")
		if print_now.end.x <= feet[0].position.x:
			assert_true(print_now.end.x <= 20080.0 - TrafficDirector.BOX_HALF + 1.0,
					"held short of the crosswalk: %.0f" % print_now.end.x)
			waiting += 1
	assert_true(waiting > 0, "a queue formed")
	traffic.free()


func test_the_street_scenes_carry_traffic_that_minds_every_follower() -> void:
	for hood: String in HOODS:
		GameState.reset()
		GameState.set_location(STREET % hood, &"car")
		tree.change_scene_to_file(STREET % hood)
		for i: int in 4:
			await tree.process_frame
		var level: QueensStreet = tree.current_scene as QueensStreet
		await physics_frames(5)
		var traffic: TrafficDirector = level.get_node(^"World/Traffic")
		assert_eq(traffic, level.traffic)
		assert_eq(level.get_node(^"World/Pedestrians").get(&"traffic"), traffic, hood + ": walkers wait at the kerb")
		var rects: Array[Rect2] = traffic.people.call()
		for feet: Rect2 in level.party_feet():
			assert_true(rects.has(feet), hood + ": the party and followers are seen")
		assert_eq(level.party_feet().size(), 1 + level.field_party.active().size())
		assert_true(level.field_party.active().size() >= 1)
