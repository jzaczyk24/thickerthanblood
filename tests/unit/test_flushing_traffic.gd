extends TestCase
## FL02 traffic: the two flows take turns, queue, wait for people, stay within
## bounds and are never saved.

const DT: float = 1.0 / 60.0


func _traffic(center: Vector2 = Vector2(11696, 17776)) -> TrafficDirector:
	var traffic := TrafficDirector.new()
	traffic.view_center = func() -> Vector2: return center
	tree.root.add_child(traffic)
	traffic.set_physics_process(false)
	traffic.rng.seed = 2002
	return traffic


func _run(traffic: TrafficDirector, seconds: float, each: Callable = Callable()) -> void:
	for i: int in int(seconds / DT):
		traffic._physics_process(DT)
		if each.is_valid():
			each.call()


## True while vehicles of both axes are inside the crossing box.
func _crossed_over(traffic: TrafficDirector) -> bool:
	var box := Rect2(11584, 17664, 224, 224)
	var axes: Dictionary = {}
	for lane: Dictionary in traffic.data["lanes"]:
		for vehicle: Node2D in traffic.lanes[lane["id"]]:
			if (vehicle.call(&"footprint") as Rect2).intersects(box):
				axes[lane["axis"]] = true
	return axes.size() > 1


func test_traffic_takes_turns_at_the_crossing_and_stays_bounded() -> void:
	var traffic: TrafficDirector = _traffic()
	var seen := {"clash": 0, "most": 0, "x": false, "y": false}
	_run(traffic, 90.0, func() -> void:
		seen["clash"] += 1 if _crossed_over(traffic) else 0
		seen["most"] = maxi(seen["most"], traffic.vehicle_count())
		seen[traffic.green] = true)
	assert_eq(seen["clash"], 0, "never both flows in the crossing")
	assert_true(seen["most"] > 0 and seen["most"] <= TrafficDirector.MAX_ACTIVE, "bounded: %d" % seen["most"])
	assert_true(seen["x"] and seen["y"], "both flows get a turn")
	traffic.free()


func test_vehicles_wait_for_someone_in_the_road_then_recover() -> void:
	var feet: Array[Rect2] = [Rect2(12200, 17824, 36, 16)]
	var traffic: TrafficDirector = _traffic(Vector2(12200, 17776))
	traffic.people = func() -> Array[Rect2]: return feet
	_run(traffic, 60.0)
	assert_eq(traffic.driven_into, 0, "nobody is driven into")
	var eastbound: Array = traffic.lanes["roosevelt_eb"]
	var stopped: int = 0
	for vehicle: Node2D in eastbound:
		if (vehicle.call(&"footprint") as Rect2).end.x <= feet[0].position.x:
			assert_eq(vehicle.speed, 0.0, "the queue waits")
			stopped += 1
	assert_true(stopped >= 1 and eastbound.size() <= TrafficDirector.MAX_PER_LANE, "a bounded queue of %d" % stopped)
	var first: Node2D = eastbound[0]
	var from: float = first.position.x
	feet.clear()
	_run(traffic, 4.0)
	assert_true(not is_instance_valid(first) or first.position.x > from + 40.0, "it moves off again")
	traffic.free()


func test_a_vehicle_stops_short_of_someone_who_steps_out() -> void:
	var feet: Array[Rect2] = []
	var traffic: TrafficDirector = _traffic(Vector2(14000, 17776))
	traffic.people = func() -> Array[Rect2]: return feet
	_run(traffic, 3.0)
	var car: Node2D = traffic.lanes["roosevelt_eb"][0]
	feet.append(Rect2((car.call(&"footprint") as Rect2).end.x + 6.0, 17824, 36, 16))
	_run(traffic, 2.0)
	assert_eq(traffic.driven_into, 0)
	assert_true((car.call(&"footprint") as Rect2).end.x <= feet[0].position.x)
	assert_eq(car.speed, 0.0)
	traffic.free()


func test_a_street_is_moving_within_five_seconds() -> void:
	for center: Vector2 in [Vector2(19056, 17904), Vector2(11696, 17904)]:
		var traffic: TrafficDirector = _traffic(center)
		_run(traffic, 5.0)
		var moving: bool = false
		for lane_id: String in traffic.lanes:
			for vehicle: Node2D in traffic.lanes[lane_id]:
				moving = moving or (vehicle.speed > 0.0 and traffic.visible_now(vehicle))
		assert_true(moving, "moving traffic in view at %s" % center)
		traffic.free()


func test_the_bus_stands_then_pulls_out_once() -> void:
	var traffic: TrafficDirector = _traffic(Vector2(19056, 17904))
	assert_true(traffic.stage_bus(1.0))
	var bus: Node2D = null
	for vehicle: Node2D in traffic.lanes["roosevelt_eb"]:
		if vehicle.id == "q14":
			bus = vehicle
	var at: float = bus.position.x
	_run(traffic, 0.5)
	assert_eq(bus.position.x, at)
	_run(traffic, 2.0)
	assert_true(bus.position.x > at + 20.0)
	traffic.free()


## Cars are solid (James, 2026-12-29): he stops at the side of one, it waits
## while he is against it, and he is never inside it.
func test_a_car_cannot_be_walked_through() -> void:
	var traffic: TrafficDirector = _traffic(Vector2(14000, 17776))
	var player: Player = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate() as Player
	tree.root.add_child(player)
	player.global_position = Vector2(14000, 17920)
	traffic.people = func() -> Array[Rect2]:
		return [Rect2(player.global_position + Vector2(-18, -16), Vector2(36, 16))] as Array[Rect2]
	var car: Node2D = traffic._make(traffic.lane_data("roosevelt_eb"), "taxi", 14000.0)
	car.set(&"speed", 0.0)
	car.set(&"dwell", 60.0)
	traffic.lanes["roosevelt_eb"].append(car)
	var side: float = (car.call(&"footprint") as Rect2).end.y
	await physics_frames(3)
	Input.action_press(&"move_up")
	await physics_frames(90)
	Input.action_release(&"move_up")
	assert_true(player.global_position.y - 18.0 >= side - 1.0,
			"stopped at the car's side: %.1f, side %.1f" % [player.global_position.y, side])
	assert_true(player.global_position.y < 17920.0 - 20.0, "he did walk up to it")
	player.free()
	traffic.free()


func test_traffic_off_means_none() -> void:
	var density: GDScript = load("res://src/world/pedestrians/pedestrian_density.gd")
	density.call(&"set_id", &"off")
	var traffic: TrafficDirector = _traffic()
	_run(traffic, 2.0)
	assert_eq(traffic.vehicle_count(), 0)
	density.call(&"reset")
	traffic.free()
