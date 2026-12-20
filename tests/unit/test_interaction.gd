extends TestCase
## Task 4: the interact action, the player's facing probe and Interactable.

const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")
const LevelScene: PackedScene = preload("res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn")

var player: Player
var hits: int = 0


func before_each() -> void:
	player = PlayerScene.instantiate()
	scratch.add_child(player)
	hits = 0
	await tree.physics_frame


## A 12 x 12 Interactable whose centre is [param offset] from the player's feet.
func _add_interactable(offset: Vector2) -> Interactable:
	var area := Interactable.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 12)
	shape.shape = box
	area.add_child(shape)
	area.position = player.position + Vector2(0, -4) + offset
	area.interacted.connect(func(_by: Node2D) -> void: hits += 1)
	scratch.add_child(area)
	await tree.physics_frame
	return area


func _press_interact(frames: int = 1) -> void:
	Input.action_press(&"interact")
	await physics_frames(frames)
	Input.action_release(&"interact")
	await physics_frames(2)


func test_interact_action_exists() -> void:
	assert_true(InputMap.has_action(&"interact"), "interact action")
	assert_true(InputMap.action_get_events(&"interact").size() >= 2, "keyboard and gamepad bindings")


func test_interactable_is_on_layer_4_only() -> void:
	var area: Interactable = await _add_interactable(Vector2(0, 12))
	assert_eq(area.collision_layer, 8, "layer 4")
	assert_eq(area.collision_mask, 0, "detects nothing itself")


func test_facing_interactable_fires_once() -> void:
	await _add_interactable(Vector2(0, 12))
	await _press_interact()
	assert_eq(hits, 1, "one interaction")


func test_holding_interact_fires_once() -> void:
	await _add_interactable(Vector2(0, 12))
	await _press_interact(20)
	assert_eq(hits, 1, "no repeat while held")


func test_each_press_fires_again() -> void:
	await _add_interactable(Vector2(0, 12))
	await _press_interact()
	await _press_interact()
	assert_eq(hits, 2, "two presses, two interactions")


func test_facing_away_does_not_fire() -> void:
	await _add_interactable(Vector2(0, 12))
	player.facing = Vector2.UP
	await _press_interact()
	assert_eq(hits, 0, "behind the player")


func test_out_of_reach_does_not_fire() -> void:
	await _add_interactable(Vector2(0, Player.INTERACT_REACH + 10.0))
	await _press_interact()
	assert_eq(hits, 0, "too far")


func test_reaches_in_all_8_directions() -> void:
	for i: int in Direction8.VECTORS.size():
		var direction: Vector2 = Direction8.VECTORS[i]
		var area: Interactable = await _add_interactable(direction * 10.0)
		player.facing = direction
		hits = 0
		assert_true(player.try_interact(), "hit facing %s" % Direction8.name_of(i))
		assert_eq(hits, 1, "fired facing %s" % Direction8.name_of(i))
		area.free()
		await tree.physics_frame


func test_disabled_interactable_does_nothing() -> void:
	var area: Interactable = await _add_interactable(Vector2(0, 12))
	area.enabled = false
	var emitted: Array[Interactable] = []
	player.interacted.connect(func(target: Interactable) -> void: emitted.append(target))
	assert_true(not player.try_interact(), "returns false")
	assert_eq(hits, 0, "no signal from the interactable")
	assert_eq(emitted.size(), 0, "no signal from the player")


func test_player_reports_what_it_interacted_with() -> void:
	var area: Interactable = await _add_interactable(Vector2(0, 12))
	var emitted: Array[Interactable] = []
	player.interacted.connect(func(target: Interactable) -> void: emitted.append(target))
	await _press_interact()
	assert_eq(emitted, [area] as Array[Interactable], "player signal names the target")


func test_disabled_controls_block_moving_and_interacting() -> void:
	await _add_interactable(Vector2(0, 12))
	player.controls_enabled = false
	Input.action_press(&"move_right")
	await _press_interact()
	assert_eq(player.velocity, Vector2.ZERO, "no movement")
	assert_eq(hits, 0, "no interaction")


func test_bus_stops_on_150th_street_are_interactable() -> void:
	player.free()
	var level: Node = LevelScene.instantiate()
	scratch.add_child(level)
	var level_player: Player = level.get_node("%Player")
	var stop: Node2D = level.get_node("World/BusStop1")
	var area: Interactable = stop.get_node("Interactable")
	area.interacted.connect(func(_by: Node2D) -> void: hits += 1)
	# Stand just east of the stop, facing west.
	level_player.global_position = stop.global_position + Vector2(12, 4)
	level_player.facing = Vector2.LEFT
	await tree.physics_frame
	assert_true(level_player.try_interact(), "bus stop interactable")
	assert_eq(hits, 1, "fired once")


# ---- point-blank range (QA handoff P1, 2026-12-20) -------------------------------
# The probe starts at the player's chest (0, -8). Walking right into a
# target can put that origin inside the target's area; the ray must still
# find it.

func test_point_blank_inside_the_area_fires_once() -> void:
	# The area's centre sits on the probe's origin.
	await _add_interactable(Vector2(0, -4))
	var emitted: Array[Interactable] = []
	player.interacted.connect(func(target: Interactable) -> void: emitted.append(target))
	player.facing = Vector2.DOWN
	assert_true(player.try_interact(), "found from inside")
	assert_eq(hits, 1, "exactly one interaction")
	assert_eq(emitted.size(), 1, "exactly one player signal")


func test_point_blank_by_button_press() -> void:
	await _add_interactable(Vector2(0, -1))
	player.facing = Vector2.DOWN
	await _press_interact()
	assert_eq(hits, 1, "the press works at point-blank range")


func test_point_blank_in_every_direction() -> void:
	for i: int in Direction8.VECTORS.size():
		var direction: Vector2 = Direction8.VECTORS[i]
		var area: Interactable = await _add_interactable(Vector2(0, -4) + direction * 3.0)
		player.facing = direction
		hits = 0
		assert_true(player.try_interact(), "point-blank facing %s" % Direction8.name_of(i))
		assert_eq(hits, 1)
		area.free()
		await tree.physics_frame


func test_point_blank_disabled_target_does_nothing() -> void:
	var area: Interactable = await _add_interactable(Vector2(0, -4))
	area.enabled = false
	assert_true(not player.try_interact(), "disabled stays disabled")
	assert_eq(hits, 0)


## Standing inside one target while facing another: the one in front wins.
func test_target_in_front_beats_one_you_are_standing_in() -> void:
	var behind: Interactable = await _add_interactable(Vector2(0, -4))
	var behind_hits: Dictionary = {"n": 0}
	behind.interacted.connect(func(_by: Node2D) -> void: behind_hits["n"] += 1)
	var front := Interactable.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 12)
	shape.shape = box
	front.add_child(shape)
	front.position = player.position + Vector2(-20, -8)
	var front_hits: Dictionary = {"n": 0}
	front.interacted.connect(func(_by: Node2D) -> void: front_hits["n"] += 1)
	scratch.add_child(front)
	await tree.physics_frame
	player.facing = Vector2.LEFT
	assert_true(player.try_interact())
	assert_eq(front_hits["n"], 1, "the target he's facing")
	assert_eq(behind_hits["n"], 0, "not the one he's standing in")


## Standing inside a target with nothing in front: touching it is enough,
## whichever way he faces (a ray that starts inside an area hits it).
func test_overlapping_a_target_facing_away_still_reaches_it() -> void:
	await _add_interactable(Vector2(0, -4))
	player.facing = Vector2.UP
	assert_true(player.try_interact(), "he's standing in it")
	assert_eq(hits, 1)


## Two targets ahead: the nearer one.
func test_nearer_of_two_targets_ahead_wins() -> void:
	var near: Interactable = await _add_interactable(Vector2(0, 10))
	var far: Interactable = await _add_interactable(Vector2(0, 24))
	var got: Array[Interactable] = []
	player.interacted.connect(func(target: Interactable) -> void: got.append(target))
	assert_true(player.try_interact())
	assert_eq(got, [near] as Array[Interactable])
	assert_true(far != near)
