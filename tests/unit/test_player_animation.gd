extends TestCase
## Task 3: eight-direction walk and idle animations.

const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")
const FRAMES: SpriteFrames = preload("res://assets/placeholder/characters/player_frames.tres")

## Input actions to hold for each Direction8 index.
const ACTIONS: Array[Array] = [
	[&"move_right"], [&"move_right", &"move_down"], [&"move_down"], [&"move_left", &"move_down"],
	[&"move_left"], [&"move_left", &"move_up"], [&"move_up"], [&"move_right", &"move_up"],
]

var player: Player
var sprite: DirectionalSprite


func before_each() -> void:
	player = PlayerScene.instantiate()
	scratch.add_child(player)
	sprite = player.get_node("%Sprite")
	await tree.physics_frame


func _hold(actions: Array) -> void:
	for action: StringName in actions:
		Input.action_press(action)


func _release(actions: Array) -> void:
	for action: StringName in actions:
		Input.action_release(action)


func test_frames_have_idle_and_walk_for_every_direction() -> void:
	for direction: int in Direction8.COUNT:
		var idle: StringName = DirectionalSprite.animation_name(direction, false)
		var walk: StringName = DirectionalSprite.animation_name(direction, true)
		assert_true(FRAMES.has_animation(idle), "missing %s" % idle)
		assert_true(FRAMES.has_animation(walk), "missing %s" % walk)
		assert_eq(FRAMES.get_frame_count(idle), 1, "%s frames" % idle)
		assert_eq(FRAMES.get_frame_count(walk), 4, "%s frames" % walk)


func test_starts_idle_facing_south() -> void:
	assert_eq(sprite.animation, &"idle_s")
	assert_true(sprite.is_playing(), "playing")


func test_walk_and_idle_match_facing_in_all_eight_directions() -> void:
	for direction: int in Direction8.COUNT:
		var actions: Array = ACTIONS[direction]
		_hold(actions)
		await physics_frames(2)
		assert_eq(sprite.animation, DirectionalSprite.animation_name(direction, true), "walking %s" % Direction8.name_of(direction))
		_release(actions)
		await physics_frames(2)
		assert_eq(sprite.animation, DirectionalSprite.animation_name(direction, false), "idle %s" % Direction8.name_of(direction))


func test_walk_cycle_advances() -> void:
	Input.action_press(&"move_down")
	await physics_frames(20)  # 1/3 s at 8 fps is about 2-3 frames
	assert_true(sprite.frame > 0, "walk frame advanced (frame %d)" % sprite.frame)


func test_turning_mid_walk_keeps_step_frame() -> void:
	Input.action_press(&"move_down")
	await physics_frames(20)
	var step: int = sprite.frame
	Input.action_press(&"move_right")
	await tree.physics_frame
	assert_eq(sprite.animation, &"walk_se", "turned")
	assert_eq(sprite.frame, step, "kept the step")


func test_walking_into_wall_still_animates_walk() -> void:
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(16, 100)
	shape.shape = box
	wall.position = Vector2(12, 0)
	wall.add_child(shape)
	scratch.add_child(wall)
	Input.action_press(&"move_right")
	await physics_frames(30)
	assert_eq(sprite.animation, &"walk_e")
	assert_true(player.get_real_velocity().length() < 1.0, "blocked by the wall")
