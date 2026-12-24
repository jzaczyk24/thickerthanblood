extends TestCase
## Task 3: eight-direction walk and idle animations.

const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")
const FRAMES: SpriteFrames = preload("res://assets/characters/sergio/sergio_frames.tres")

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


## Playtest 02: straight north and south are the derived cycle
## (tools/make_walk_ns.gd). Sergio's diagonal walks are the pipeline export
## James approved on 2026-12-23; every other row stays James's sheet.
func test_only_the_straight_north_and_south_walks_are_derived() -> void:
	for who: String in ["sergio", "alex"]:
		var frames: SpriteFrames = load("res://assets/characters/%s/%s_frames.tres" % [who, who])
		for direction: int in Direction8.COUNT:
			for moving: bool in [false, true]:
				var animation: StringName = DirectionalSprite.animation_name(direction, moving)
				var derived: bool = animation in [&"walk_n", &"walk_s"]
				var redrawn: bool = who == "sergio" and animation in [&"walk_se", &"walk_sw", &"walk_nw", &"walk_ne"]
				for i: int in frames.get_frame_count(animation):
					var atlas := frames.get_frame_texture(animation, i) as AtlasTexture
					var expected: String = ("res://assets/characters/derived/%s_walk_ns.png" % who if derived
							else "res://assets/characters/%s/%s_sheet.png" % [who, who])
					if redrawn:
						expected = "res://assets/sprites/characters/sergio/sergio_overworld.png"
					assert_eq(atlas.atlas.resource_path, expected, "%s %s %d" % [who, animation, i])
					if not derived:
						var column: int = i + (1 if moving else 0)
						assert_eq(atlas.region, Rect2(column * 48, direction * 64, 48, 64), "%s %s %d region" % [who, animation, i])


## The feet take turns: the two passing frames are different pictures.
func test_derived_walks_alternate_feet() -> void:
	for who: String in ["sergio", "alex"]:
		var sheet: Image = (load("res://assets/characters/derived/%s_walk_ns.png" % who) as Texture2D).get_image()
		for row: int in 2:
			var first: Image = sheet.get_region(Rect2i(0, row * 64, 48, 64))
			var second: Image = sheet.get_region(Rect2i(96, row * 64, 48, 64))
			assert_true(first.get_data() != second.get_data(), "%s row %d" % [who, row])
			assert_eq(first.get_used_rect().end.y, 64, "%s row %d keeps a foot on the ground" % [who, row])
			assert_eq(second.get_used_rect().end.y, 64, "%s row %d keeps a foot on the ground" % [who, row])


## Playtest 03: the same for the 1990 boys, over James's Before Eleven sheets
## (column 0 idle, columns 1-4 walk; rows e, se, s, sw, w, nw, n, ne).
func test_1990_boys_derive_only_their_north_and_south_walks() -> void:
	for who: String in ["sergio_1990", "alex_1990"]:
		var frames: SpriteFrames = load("res://assets/characters/prologue/%s_frames.tres" % who)
		var sheet_path: String = "res://assets/environment/prologue/before_eleven/cast/%s_sheet.png" % who
		for direction: int in Direction8.COUNT:
			for moving: bool in [false, true]:
				var animation: StringName = DirectionalSprite.animation_name(direction, moving)
				var derived: bool = animation in [&"walk_n", &"walk_s"]
				for i: int in frames.get_frame_count(animation):
					var atlas := frames.get_frame_texture(animation, i) as AtlasTexture
					assert_eq(atlas.atlas.resource_path, "res://assets/characters/derived/%s_walk_ns.png" % who if derived
							else sheet_path, "%s %s %d" % [who, animation, i])


## Narrower than the idle they come from, feet alternating, one foot always down.
func test_1990_walks_are_narrow_and_alternate() -> void:
	for who: String in ["sergio_1990", "alex_1990"]:
		var sheet: Image = (load("res://assets/characters/derived/%s_walk_ns.png" % who) as Texture2D).get_image()
		var source: Image = (load("res://assets/environment/prologue/before_eleven/cast/%s_sheet.png" % who) as Texture2D).get_image()
		for row: int in 2:
			var idle: Image = source.get_region(Rect2i(0, [2, 6][row] * 64, 48, 64))
			var frames: Array[Image] = []
			for i: int in 4:
				frames.append(sheet.get_region(Rect2i(i * 48, row * 64, 48, 64)))
				assert_eq(frames[i].get_used_rect().end.y, idle.get_used_rect().end.y, "%s row %d frame %d grounded" % [who, row, i])
				# Below the knee: the feet stand closer together than in the idle.
				assert_true(frames[i].get_region(Rect2i(0, 56, 48, 8)).get_used_rect().size.x
						< idle.get_region(Rect2i(0, 56, 48, 8)).get_used_rect().size.x, "%s row %d frame %d narrow" % [who, row, i])
				assert_true(frames[i].get_used_rect().size.x <= idle.get_used_rect().size.x, "%s: arms no wider" % who)
			assert_true(frames[0].get_data() != frames[2].get_data(), "%s row %d alternates" % [who, row])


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
	box.size = Vector2(32, 200)
	shape.shape = box
	wall.position = Vector2(28, 0)
	wall.add_child(shape)
	scratch.add_child(wall)
	Input.action_press(&"move_right")
	await physics_frames(30)
	assert_eq(sprite.animation, &"walk_e")
	assert_true(player.get_real_velocity().length() < 1.0, "blocked by the wall")
