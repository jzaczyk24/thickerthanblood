extends TestCase
## Fit & Finish: the staging defects found in the playthrough screenshots.

const PlayerScene: PackedScene = preload("res://src/actors/player/player.tscn")
const FollowerScene: PackedScene = preload("res://src/actors/follower/follower.tscn")
const DELI: String = "res://src/levels/whitestone/deli.tscn"
const COUNTERS: Dictionary[String, String] = {
	DELI: "CounterTop",
	"res://src/levels/whitestone/electronics_shop.tscn": "CounterTop",
	"res://src/levels/pizzeria/pizzeria.tscn": "Counter",
	"res://src/levels/bodega/bodega.tscn": "Counter",
	"res://src/levels/clothing_shop/clothing_shop.tscn": "Counter",
}


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	GameState.reset()


func _load(path: String, spawn: StringName) -> Level:
	GameState.set_flag(&"pro_complete")
	GameState.set_location(path, spawn)
	var level: Level = (load(path) as PackedScene).instantiate()
	tree.root.add_child(level)
	tree.current_scene = level
	return level


## Arriving at the edge of a map, the view is already there, not easing over.
func test_the_camera_is_on_the_spot_at_once() -> void:
	var level: Level = _load("res://src/levels/whitestone/14th_ave_east.tscn", &"from_150th")
	await physics_frames(1)
	var half: Vector2 = tree.root.get_visible_rect().size / 2.0
	var want := Vector2(maxf(level.player.global_position.x, half.x), level.player.global_position.y)
	assert_vec_almost_eq(level.camera.get_screen_center_position(), want, 1.0, "no drift after arriving")


## Coming in from a map edge, both brothers' feet are far enough inside it once
## Alex has stepped up beside him.
func test_seam_arrivals_leave_room_for_both() -> void:
	for entry: Array in [["149th_street", &"from_12th_west"], ["14th_ave_east", &"from_150th"]]:
		var path: String = "res://src/levels/whitestone/%s.tscn" % entry[0]
		var level: Level = _load(path, entry[1] as StringName)
		await physics_frames(90)
		for who: Node2D in [level.player, level.get_node(^"World/Alex") as Node2D]:
			var at: Vector2 = who.global_position
			assert_true(at.x >= 40.0 and at.y >= 76.0, "%s: %s at %s" % [entry[0], who.name, at])
		level.free()
		tree.current_scene = null


func test_alex_steps_out_from_behind_and_stays_out_of_solids() -> void:
	var player: Player = PlayerScene.instantiate()
	player.position = Vector2(300, 300)
	scratch.add_child(player)
	var follower: Follower = FollowerScene.instantiate()
	follower.leader = player
	scratch.add_child(follower)
	await physics_frames(2)
	assert_true(absf(follower.global_position.x - player.global_position.x) < 1.0, "starts in line")
	await physics_frames(70)
	var apart: Vector2 = (follower.global_position - player.global_position).abs()
	assert_true(apart.x >= Follower.STACKED.x, "beside him, not behind (%s)" % apart)
	# A wall where "behind" would be: he doesn't stand in it.
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(60, 30)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector2(600, 260)
	scratch.add_child(wall)
	player.global_position = Vector2(600, 310)
	player.facing = Vector2.DOWN
	await physics_frames(5)
	var feet: Vector2 = follower.global_position - Vector2(0, Follower.FEET_LIFT)
	assert_true(not Rect2(570, 245, 60, 30).intersects(Rect2(feet - Follower.FEET / 2.0, Follower.FEET)),
			"not in the wall (%s)" % follower.global_position)


## Sergio stops in front of a counter, the clerk is behind it, and they can
## still talk across it.
func test_shop_counters() -> void:
	for path: String in COUNTERS:
		var level: Level = _load(path, &"entrance")
		var counter: PlaceholderBlock = level.get_node("World/" + COUNTERS[path]) as PlaceholderBlock
		var clerk: Npc = level.find_children("*", "Npc", true, false)[0] as Npc
		assert_true(clerk.global_position.y < counter.global_position.y, "%s: clerk behind" % path.get_file())
		var player: Player = level.player
		player.global_position = Vector2(clerk.global_position.x, counter.global_position.y + 80.0)
		await physics_frames(2)
		Input.action_press(&"move_up")
		await physics_frames(60)
		Input.action_release(&"move_up")
		await physics_frames(2)
		assert_true(player.global_position.y >= counter.global_position.y + 26.0,
				"%s: stops in front (%s, counter %s)" % [path.get_file(), player.global_position.y, counter.global_position.y])
		assert_true(player.find_interact_target() != null, "%s: can talk across it" % path.get_file())
		level.free()
		tree.current_scene = null


func test_bakery_staff_and_cart_stand_behind_the_counter() -> void:
	GameState.set_flag(&"pro_speakers_in_car")
	GameState.set_location("res://src/levels/prologue/bakery.tscn", &"entry")
	var level: Level = (load("res://src/levels/prologue/bakery.tscn") as PackedScene).instantiate()
	tree.root.add_child(level)
	tree.current_scene = level
	await physics_frames(5)
	var case: StoryProp = level.get_node(^"World/DisplayCase")
	var top: float = case.global_position.y + case.art_rect.position.y
	var baker: Npc = level.get_node(^"World/Baker") as Npc
	assert_true(baker.global_position.y > top + 20.0 and baker.global_position.y < case.global_position.y, "the case cuts him off")
	var consts: Dictionary = (load("res://src/levels/prologue/bakery.gd") as GDScript).get_script_constant_map()
	var spot: Vector2 = consts["BEHIND_SPOT"]
	assert_true(spot.y > top + 15.0 and spot.y < case.global_position.y, "the cart too")


## Walked in from the next map, stopped: he steps up beside rather than
## staying half off the top of the screen.
func test_alex_steps_out_after_crossing_a_seam() -> void:
	var player: Player = PlayerScene.instantiate()
	player.position = Vector2(300, 300)
	player.facing = Vector2.DOWN
	scratch.add_child(player)
	var follower: Follower = FollowerScene.instantiate()
	follower.leader = player
	scratch.add_child(follower)
	await physics_frames(2)
	follower.place_at(Vector2(300, 260))
	await physics_frames(70)
	assert_true(absf(follower.global_position.x - player.global_position.x) >= Follower.STACKED.x, "beside him")


func test_fade_in_frees_itself() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var fade: FadeIn = FadeIn.over(tree.root)
	await tree.create_timer(FadeIn.SECONDS + 0.2).timeout
	await tree.process_frame
	assert_true(not is_instance_valid(fade), "the fade should be gone")
