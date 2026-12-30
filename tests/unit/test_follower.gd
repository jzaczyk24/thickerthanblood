extends TestCase
## Sergio leads and Alex follows (James, 2026-12-17).

const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")
const FollowerScene: PackedScene = preload("res://src/actors/follower/follower.tscn")
const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const PIZZERIA: String = "res://src/levels/pizzeria/pizzeria.tscn"

var player: Player
var follower: Follower


func before_each() -> void:
	player = PlayerScene.instantiate()
	player.position = Vector2(200, 200)
	scratch.add_child(player)
	follower = FollowerScene.instantiate()
	follower.leader = player
	scratch.add_child(follower)
	await tree.physics_frame


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	GameState.reset()


func _walk(action: StringName, frames: int) -> void:
	Input.action_press(action)
	for i: int in frames:
		await tree.physics_frame
	Input.action_release(action)
	await tree.physics_frame


func test_starts_behind_the_leader() -> void:
	assert_almost_eq(follower.global_position.distance_to(player.global_position), follower.follow_distance, 0.5)


func test_follows_the_same_path_at_a_distance() -> void:
	await _walk(&"move_right", 30)
	assert_almost_eq(follower.global_position.y, player.global_position.y, 0.5, "same row")
	assert_almost_eq(player.global_position.x - follower.global_position.x, follower.follow_distance, 1.0, "behind")
	assert_eq(follower.get_facing(), Vector2.RIGHT)


func test_retraces_a_corner_instead_of_cutting_it() -> void:
	await _walk(&"move_right", 30)
	var corner: Vector2 = player.global_position
	await _walk(&"move_down", 6)
	# 6 ticks at 160 px/s is 16 px down, less than the follow distance, so
	# Alex is still on the horizontal leg, not cutting diagonally.
	assert_almost_eq(follower.global_position.y, corner.y, 0.5, "still on the first leg")
	assert_true(follower.global_position.x < corner.x)


func test_stops_when_the_leader_stops() -> void:
	await _walk(&"move_down", 20)
	var at: Vector2 = follower.global_position
	for i: int in 10:
		await tree.physics_frame
	assert_eq(follower.global_position, at, "stands still")
	var sprite: DirectionalSprite = follower.get_node("%Sprite")
	assert_true(String(sprite.animation).begins_with("idle_"), "idle animation")


func test_snaps_behind_after_a_teleport() -> void:
	player.global_position = Vector2(900, 900)
	player.facing = Vector2.UP
	await tree.physics_frame
	await tree.physics_frame
	assert_almost_eq(follower.global_position.distance_to(Vector2(900, 900 + follower.follow_distance)), 0.0, 0.5, "behind, not walking across the map")


func test_both_levels_have_alex_following_the_player() -> void:
	for path: String in [STREET, PIZZERIA]:
		var level: Level = (load(path) as PackedScene).instantiate()
		scratch.add_child(level)
		var alex: Follower = level.find_child("Alex", true, false) as Follower
		assert_true(alex != null, "%s has Alex" % path)
		if alex != null:
			assert_eq(alex.leader, level.player, "following the player")
		level.free()


func test_player_is_sergio_at_48x64() -> void:
	var sprite: AnimatedSprite2D = player.get_node("%Sprite")
	assert_eq(sprite.sprite_frames.resource_path, "res://assets/characters/sergio/sergio_frames.tres")
	assert_eq(sprite.offset, Vector2(0, -32))
	assert_eq(Vector2i(sprite.sprite_frames.get_frame_texture(&"idle_s", 0).get_size()), Vector2i(48, 64))


## Party 01: the same path, each companion at their own distance, no cutting
## the corner and nobody on top of anybody.
func test_three_companions_hold_their_own_distances_on_one_path() -> void:
	var others: Array[Follower] = [follower]
	for i: int in [2, 3]:
		var next: Follower = FollowerScene.instantiate()
		next.follow_distance = follower.follow_distance * i
		next.ahead = others.duplicate()
		next.leader = player
		scratch.add_child(next)
		others.append(next)
	await _walk(&"move_right", 90)
	for i: int in others.size():
		assert_almost_eq(player.global_position.x - others[i].global_position.x,
				follower.follow_distance * (i + 1), 1.5, "companion %d" % i)
	var corner: Vector2 = player.global_position
	await _walk(&"move_down", 6)
	for other: Follower in others:
		assert_almost_eq(other.global_position.y, corner.y, 0.5, "still on the first leg")
	await _walk(&"move_down", 30)
	for i: int in 120:
		await tree.physics_frame
	for a: int in others.size():
		var gap: Vector2 = (others[a].global_position - player.global_position).abs()
		assert_true(gap.x >= 12.0 or gap.y >= 12.0, "companion %d is not under the leader" % a)
		for b: int in range(a + 1, others.size()):
			assert_true(others[a].global_position.distance_to(others[b].global_position) > 16.0,
					"companions %d and %d apart" % [a, b])


func test_companions_have_nothing_to_collide_or_interact_with() -> void:
	assert_true(follower.find_children("*", "CollisionObject2D", true, false).is_empty())
