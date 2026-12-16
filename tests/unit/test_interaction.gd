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
