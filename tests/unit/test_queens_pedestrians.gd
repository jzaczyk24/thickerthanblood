extends TestCase
## Queens Pedestrians: each of the four streets has its own cast and places,
## nobody walks or stands inside anything solid, nobody appears or vanishes in
## sight except by a door or stair, and Flushing keeps its own behaviour.

const Person := preload("res://src/world/pedestrians/pedestrian.gd")
const Density := preload("res://src/world/pedestrians/pedestrian_density.gd")
const CASTS: Dictionary[String, String] = {"astoria": "astoria", "jackson_heights": "jackson_heights",
		"jamaica": "jamaica", "long_island_city": "lic"}
## Far enough that the player's camera shows the person.
const SEEN := Vector2(320, 180)

var _streets: Array[Node] = []


func before_each() -> void:
	GameState.reset()
	Density.reset()


func after_each() -> void:
	for node: Node in _streets:
		node.free()
	_streets.clear()
	MusicManager.stop(0.0)
	GameState.reset()
	Density.reset()


func _street(area: String) -> QueensStreet:
	var path: String = WhitestoneStreet.HOOD_DIR + area + ".tscn"
	GameState.set_location(path, &"car")
	var street: QueensStreet = (load(path) as PackedScene).instantiate() as QueensStreet
	tree.root.add_child(street)
	_streets.append(street)
	await physics_frames(3)
	return street


## Whether a walker's or a stander's feet at [param at] are in something.
func _solid(street: Node2D, at: Vector2) -> String:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	for hit: Dictionary in street.get_world_2d().direct_space_state.intersect_point(query):
		if hit["collider"] is StaticBody2D:
			return String((hit["collider"] as Node).get_parent().name) + "/" + String((hit["collider"] as Node).name)
	return ""


func _walkable(street: Node2D, from: Vector2, to: Vector2, what: String) -> void:
	var steps: int = maxi(1, ceili(from.distance_to(to) / 6.0))
	for i: int in steps + 1:
		var at: Vector2 = from.lerp(to, float(i) / steps)
		var hit: String = _solid(street, at)
		if not hit.is_empty():
			fail("%s runs into %s at %s" % [what, hit, at])
			return


func test_every_street_has_its_own_cast_and_places_on_clear_ground() -> void:
	for area: String in CASTS:
		var street: QueensStreet = await _street(area)
		var crowd: PedestrianDirector = street.get_node(^"World/Pedestrians")
		assert_eq(crowd.neighborhood, CASTS[area])
		assert_eq(crowd._frames.size(), 12, area)
		assert_true(crowd.routes.size() >= 10, area + " sidewalks")
		assert_true(crowd.doors.size() >= 3, area + " doorways: %d" % crowd.doors.size())
		assert_true(not crowd.subway.is_empty(), area + " subway")
		assert_true(not crowd.waits.is_empty(), area + " bus queue")
		assert_true(not crowd.groups.is_empty(), area + " conversations")
		assert_true(not crowd.deliveries.is_empty(), area + " deliveries")
		assert_true(not crowd.crosswalks.is_empty(), area + " crosswalks")
		for route: PackedVector2Array in crowd.routes:
			var across: Vector2 = (route[1] - route[0]).normalized().orthogonal() * 18.0
			for offset: Vector2 in [across, Vector2.ZERO, -across]:
				_walkable(street, route[0] + offset, route[1] + offset, "%s route %s" % [area, route])
		for way: PackedVector2Array in crowd.doors:
			for i: int in way.size() - 1:
				_walkable(street, way[i], way[i + 1], area + " door way")
		for loop: PackedVector2Array in crowd.deliveries:
			_walkable(street, loop[0], loop[1], area + " delivery")
		for at: Vector2 in crowd.waits:
			assert_eq(_solid(street, at), "", area + " queue spot")
		for at: Vector2 in crowd.groups:
			assert_eq(_solid(street, at), "", area + " conversation spot")
			for node: Node in street.get_node(^"World").get_children():
				if node is Door:
					assert_true((node as Door).position.distance_to(at) > 56.0, "%s talkers at %s" % [area, node.name])
		street.free()
		_streets.clear()
		await physics_frames(2)


func test_crowds_differ_by_neighborhood() -> void:
	var wanted: Dictionary[String, int] = {}
	for area: String in CASTS:
		var street: QueensStreet = await _street(area)
		wanted[area] = (street.get_node(^"World/Pedestrians") as PedestrianDirector).target_count()
		street.free()
		_streets.clear()
	assert_true(wanted["jackson_heights"] > wanted["astoria"], str(wanted))
	assert_true(wanted["jamaica"] > wanted["long_island_city"], str(wanted))
	Density.set_id(&"off")
	var none := PedestrianDirector.new()
	none.crowding = 1.25
	assert_eq(none.target_count(), 0)
	none.free()


## Walks the party's view along each street's arrival sidewalk for a while.
func test_nobody_appears_vanishes_or_walks_through_anything_in_sight() -> void:
	for area: String in CASTS:
		var street: QueensStreet = await _street(area)
		var crowd: PedestrianDirector = street.get_node(^"World/Pedestrians")
		crowd.set_physics_process(false)
		crowd.rng.seed = 2002
		crowd.view = func() -> Vector2: return street.player.global_position
		var start: Vector2 = street.player.global_position
		var known: Dictionary[Node, Vector2] = {}
		for node: Node in crowd.get_children():
			known[node] = (node as Node2D).position
		var most: int = 0
		var bad: PackedStringArray = []
		for tick: int in 3600:
			# Out along the sidewalk and back, at a walking pace.
			street.player.global_position = start + Vector2(1.0, 0.0) * (900.0 - absf(float(tick % 1800) - 900.0))
			var centre: Vector2 = street.player.global_position
			crowd._physics_process(1.0 / 60.0)
			var now: Dictionary[Node, Vector2] = {}
			for node: Node in crowd.get_children():
				var person: Node2D = node
				now[node] = person.position
				if not known.has(node) and tick > 0:
					var from_door: bool = person.get(&"kind") == Person.Kind.EMERGING
					if not from_door and absf(person.position.x - centre.x) < SEEN.x and absf(person.position.y - centre.y) < SEEN.y:
						bad.append("appeared at %s, player %s, kind %s" % [person.position, centre, person.get(&"kind")])
				if tick % 20 == 0 and not _solid(street, person.position).is_empty():
					bad.append("inside %s at %s kind %s" % [_solid(street, person.position), person.position, person.get(&"kind")])
			for node: Variant in known:
				if now.has(node):
					continue
				var at: Vector2 = known[node]
				var entered: bool = crowd.doors.any(func(w: PackedVector2Array) -> bool: return w[0].distance_to(at) < 4.0)
				if not entered and absf(at.x - centre.x) < SEEN.x and absf(at.y - centre.y) < SEEN.y:
					bad.append("vanished at %s, player %s" % [at, centre])
			known = now
			most = maxi(most, crowd.near_count())
		assert_true(bad.is_empty(), "%s: %d, %s" % [area, bad.size(), "; ".join(bad.slice(0, 4))])
		assert_true(most >= 6, "%s is populated: %d" % [area, most])
		var kinds: Dictionary[int, bool] = {}
		for node: Node in crowd.get_children():
			kinds[int(node.get(&"kind"))] = true
		street.free()
		_streets.clear()
		await physics_frames(2)


func test_a_discreet_walker_turns_back_at_the_end_and_flushing_stands() -> void:
	for discreet: bool in [true, false]:
		var crowd := PedestrianDirector.new()
		tree.root.add_child(crowd)
		crowd.discreet = discreet
		crowd.routes = [PackedVector2Array([Vector2(-60, 0), Vector2(60, 0)])]
		var person: Node2D = crowd._make(Vector2(55, 0), "student", Vector2.RIGHT, false)
		person.path = PackedVector2Array([Vector2(60, 0)])
		for i: int in 30:
			crowd._physics_process(1.0 / 60.0)
			if not is_instance_valid(person):
				break
		assert_eq(person.path.is_empty(), not discreet)
		crowd.free()


## The elevated pillars line Roosevelt Avenue: the party arrives clear of them.
func test_the_party_can_walk_along_the_street_from_every_arrival() -> void:
	for area: String in CASTS:
		var street: QueensStreet = await _street(area)
		var start: Vector2 = street.player.global_position
		for action: StringName in [&"move_left", &"move_right"]:
			street.player.global_position = start
			street.player.reset_physics_interpolation()
			await physics_frames(2)
			Input.action_press(action)
			await physics_frames(150)
			Input.action_release(action)
			assert_true(absf(street.player.global_position.x - start.x) > 190.0,
					"%s %s stopped after %.0f" % [area, action, absf(street.player.global_position.x - start.x)])
		street.free()
		_streets.clear()
		await physics_frames(2)
