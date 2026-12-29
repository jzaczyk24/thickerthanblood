extends TestCase

const Director := preload("res://src/world/pedestrians/pedestrian_director.gd")
const Person := preload("res://src/world/pedestrians/pedestrian.gd")


func test_every_pedestrian_uses_native_idle_and_walk_in_all_eight_directions() -> void:
	var crowd := Director.new()
	tree.root.add_child(crowd)
	assert_eq(crowd._frames.size(), 12)
	for look: String in crowd._frames:
		var frames: SpriteFrames = crowd._frames[look]
		var person := Person.new()
		crowd.add_child(person)
		person.setup(frames, Vector2.DOWN, false)
		assert_eq(person._sprite.offset, Vector2(0, -32))
		assert_eq(person._sprite.scale, Vector2.ONE * MapScale.CHARACTER)
		for index: int in Direction8.COUNT:
			var suffix := Direction8.name_of(index).to_lower()
			for moving: bool in [false, true]:
				var tag := StringName(("walk_" if moving else "idle_") + suffix)
				person.face(Direction8.VECTORS[index], moving)
				assert_eq(person._sprite.animation, tag, look)
				assert_eq(frames.get_frame_count(tag), 8 if moving else 4, look)
				assert_true(frames.get_animation_loop(tag))
				for frame: int in frames.get_frame_count(tag):
					assert_eq(frames.get_frame_texture(tag, frame).get_size(), Vector2(48, 64))
		person.free()
	crowd.free()


func test_waiting_and_conversation_have_dedicated_cycles() -> void:
	var crowd := Director.new()
	tree.root.add_child(crowd)
	for role: int in [Person.Kind.WAITING, Person.Kind.CHATTING]:
		var waiting := role == Person.Kind.WAITING
		var roster: Array[String] = Director.WAITING if waiting else Director.CHATTING
		for key: int in roster.size():
			for index: int in Direction8.COUNT:
				crowd._stand(key, Vector2.ZERO, Direction8.VECTORS[index], role)
				var person := crowd.get_child(0) as Person
				var tag := StringName(("wait_" if waiting else "chat_") + Direction8.name_of(index).to_lower())
				assert_eq(person._sprite.animation, tag, roster[key])
				assert_eq(person._sprite.sprite_frames.get_frame_count(tag), 4)
				person.free()
	crowd.free()


func test_delivery_loop_and_conversation_pair_use_their_own_art() -> void:
	var crowd := Director.new()
	tree.root.add_child(crowd)
	crowd.groups = PackedVector2Array([Vector2(300, 0)])
	crowd.deliveries = [PackedVector2Array([Vector2(20, 0), Vector2(120, 0)])]
	crowd._fill_standing(Vector2.ZERO, 16)
	assert_eq(crowd.get_child_count(), 3)
	var left := crowd.get_child(0) as Person
	var right := crowd.get_child(1) as Person
	var porter := crowd.get_child(2) as Person
	assert_eq(left._sprite.animation, &"chat_e")
	assert_eq(right._sprite.animation, &"chat_w")
	assert_true(left._sprite.sprite_frames != right._sprite.sprite_frames)
	assert_eq(porter._sprite.sprite_frames, crowd._frames["porter"])
	for i: int in 10:
		porter.step(1.0 / 60.0)
	assert_eq(porter._sprite.animation, &"walk_e")
	for i: int in 140:
		porter.step(1.0 / 60.0)
	assert_eq(porter._sprite.animation, &"idle_e")
	crowd.free()


func test_walkers_keep_off_reserved_ground_and_opposite_ways_keep_apart() -> void:
	var crowd := Director.new()
	tree.root.add_child(crowd)
	crowd.rng.seed = 2002
	crowd.routes = [PackedVector2Array([Vector2(-900, 0), Vector2(900, 0)])]
	crowd.reserved = [Rect2(-100, -40, 200, 80)]
	crowd._warm(Vector2.ZERO)
	assert_true(crowd.get_child_count() > 4)
	for person: Node2D in crowd.get_children():
		assert_true(not crowd.reserved[0].has_point(person.position))
		var way: float = (person.path[0] - person.position).x
		assert_true(signf(person.position.y) == signf(way), "each keeps to its own side")
	crowd.free()


func test_a_stair_mouth_and_a_crosswalk_move_walkers_over() -> void:
	var crowd := Director.new()
	tree.root.add_child(crowd)
	crowd.keepouts = [Rect2(100, -40, 96, 60)]
	crowd.crosswalks = [{"axis": "x", "line": 200.0, "from": 0.0, "to": 100.0, "at": 150.0}]
	var person: Node2D = crowd._make(Vector2(140, 0), "student", Vector2.RIGHT, false)
	person.path = PackedVector2Array([Vector2(600, 0)])
	assert_eq(crowd._shift_for(person), Vector2(0, 22))
	person.position = Vector2(50, 200)
	assert_eq(crowd._shift_for(person), Vector2(0, -50))
	crowd.free()


## The shift is taken off before asking for the next one, so it must not be
## taken off twice: walkers used to drift off the sidewalk into the road.
func test_passing_the_party_never_drifts_a_walker_off_their_side() -> void:
	var crowd := Director.new()
	tree.root.add_child(crowd)
	crowd.party = func() -> Array[Rect2]: return [Rect2(-18, -16, 36, 16)] as Array[Rect2]
	var person: Node2D = crowd._make(Vector2(150, 16), "student", Vector2.LEFT, false)
	person.path = PackedVector2Array([Vector2(-600, 16)])
	var highest: float = INF
	for i: int in 300:
		crowd._physics_process(1.0 / 60.0)
		if not is_instance_valid(person) or person.get_parent() != crowd:
			break
		highest = minf(highest, person.position.y)
	assert_true(highest >= -Director.BEHIND - 0.5, "went up to %.1f" % highest)
	assert_true(highest <= -Director.BEHIND + 0.5, "never got behind: %.1f" % highest)
	crowd.free()


func test_a_walker_holds_the_crosswalk_line_while_crossing() -> void:
	var crowd := Director.new()
	tree.root.add_child(crowd)
	crowd.crosswalks = [{"axis": "x", "line": 200.0, "from": -300.0, "to": 300.0, "at": 150.0}]
	var person: Node2D = crowd._make(Vector2(250, 200), "student", Vector2.LEFT, false)
	person.path = PackedVector2Array([Vector2(-600, 200)])
	for i: int in 120:
		crowd._physics_process(1.0 / 60.0)
	assert_true(absf(person.position.y - 150.0) < 1.0, "at %.1f" % person.position.y)
	crowd.free()
