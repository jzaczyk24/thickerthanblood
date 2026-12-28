extends TestCase
## Whitestone 09 staging: Alex watches the hockey from the sidewalk, Ettore's
## car drives in (watched or skipped), the 2002 key hook has its own spot,
## the house cues resolve, and Pippo's objective follows the witness.

const Walkthrough := preload("res://tests/support/prologue_walkthrough.gd")
const P := preload("res://src/levels/prologue/prologue_scene.gd")
const PINCHE_GATO: StringName = &"substory_01_pinche_gato"
const HOOK: Vector2 = Vector2(130, 143)
const HOOK_HALF: Vector2 = Vector2(14, 40)


func before_each() -> void:
	GameState.reset()
	Engine.time_scale = 4.0


func after_each() -> void:
	Engine.time_scale = 1.0
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _open(walk: RefCounted, path: String, stage: StringName, flags: Array[StringName]) -> PrologueScene:
	for flag: StringName in flags:
		GameState.set_flag(flag)
	GameState.set_flag(P.STAGE_FLAG, String(stage))
	GameState.set_location(path, &"")
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	tree.change_scene_to_file(path)
	await walk.call(&"reach", path)
	await walk.call(&"settle")
	return tree.current_scene as PrologueScene


func _check(walk: RefCounted) -> void:
	for message: String in walk.get(&"failures"):
		fail(message)


func test_alex_watches_the_hockey_from_the_sidewalk() -> void:
	var walk: RefCounted = Walkthrough.new(tree)
	var street: PrologueScene = await _open(walk, P.STREET, &"street", [&"pro_alex_met"])
	var framing: StreetHockeyFraming = load("res://data/prologue/street_hockey_framing.tres")
	var watch: Vector2 = framing.curb_anchor + Vector2(-70, -30)
	street.call(&"_take_a_shift")
	await walk.call(&"settle")
	var alex: Node2D = street.get(&"alex")
	assert_vec_almost_eq(alex.global_position, watch, 3.0, "Alex is on the sidewalk")
	assert_true(not street.player.can_run, "no running through the shift")
	await physics_frames(120)
	assert_vec_almost_eq(alex.global_position, watch, 3.0, "and he stays there while they play")
	var puck: Node2D = street.get(&"_puck")
	assert_true(puck.global_position.y > watch.y, "the puck is down the street from him")
	# Leaving mid-shift and coming back picks the shift up again by itself.
	street = await _open(walk, P.STREET, &"street", [])
	alex = street.get(&"alex")
	assert_vec_almost_eq(alex.global_position, watch, 3.0, "and Alex takes the same spot")
	_check(walk)


func test_ettore_pulls_up_the_same_whether_watched_or_skipped() -> void:
	var walk: RefCounted = Walkthrough.new(tree)
	var ends: Array[Array] = []
	for skip: bool in [false, true]:
		GameState.reset()
		var street: PrologueScene = await _open(walk, P.STREET, &"street",
				[&"pro_alex_met", &"pro_hockey_done", &"pro_lou_met"])
		var car: StoryProp = street.get(&"_car")
		var ettore: Npc = street.get(&"_ettore")
		var parked: Vector2 = car.global_position
		var done: Array[bool] = [false]
		var arrive: Callable = func() -> void:
			await street.call(&"_ettore_pulls_up")
			done[0] = true
		arrive.call()
		var seen_driving: bool = false
		for i: int in 1200:
			if done[0]:
				break
			if car.visible and car.global_position.x < parked.x - 100.0:
				seen_driving = true
				assert_true(not ettore.visible, "nobody is out while it's moving")
				if skip:
					await walk.call(&"press", &"interact")
			await tree.physics_frame
		assert_true(done[0], "the arrival finished")
		assert_true(seen_driving or skip, "the car is seen driving in")
		assert_vec_almost_eq(car.global_position, parked, 0.5, "the car stops where it always parked")
		assert_true(ettore.visible, "Ettore is out")
		assert_true(street.player.controls_enabled, "control is back")
		ends.append([car.global_position, ettore.global_position,
				(street.get(&"_trunk") as Node2D).global_position,
				(street.get(&"_car_door") as Node2D).global_position])
	assert_eq(ends[1], ends[0], "skipping ends exactly where watching does")
	_check(walk)


func test_the_2002_hook_hangs_keys_from_both_sides_and_only_the_hook() -> void:
	var walk: RefCounted = Walkthrough.new(tree)
	for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
		GameState.reset()
		var house: PrologueScene = await _open(walk, P.MALBA_HOUSE, &"2002", [])
		assert_true(not (house.get(&"_phone") as StoryProp).visible, "no phone to mistake it for in 2002")
		assert_true(not (house.get(&"_keys") as StoryProp).visible)
		await walk.call(&"use", HOOK, HOOK_HALF, side)
		await walk.call(&"settle")
		assert_true(GameState.is_flag_set(&"pro_keys_hung"), "keys hung from %s" % side)
		assert_true((house.get(&"_keys") as StoryProp).visible, "and they're on the hook")
		assert_true(GameState.is_flag_set(&"pro_plates_asked"), "then Ettore asks")
	# Where the 1990 phone was, nothing happens.
	GameState.reset()
	await _open(walk, P.MALBA_HOUSE, &"2002", [])
	await walk.call(&"go_to", Vector2(166, 192), Vector2.UP)
	await walk.call(&"press", &"interact")
	await physics_frames(30)
	assert_true(not GameState.is_flag_set(&"pro_keys_hung"), "the phone's old spot hangs nothing")
	assert_true(not GameState.is_flag_set(&"pro_plates_asked"))
	# A save after hanging them: still hung, and not asked twice.
	var house_again: PrologueScene = await _open(walk, P.MALBA_HOUSE, &"2002",
			[&"pro_keys_hung", &"pro_plates_asked"])
	assert_true((house_again.get(&"_keys") as StoryProp).visible)
	assert_true(not house_again.dialogue_box.is_open(), "nothing said again")
	_check(walk)


func test_pippos_objective_points_to_12th_and_moves_on() -> void:
	GameState.set_location(P.STREET, &"")
	GameState.set_flag(Quests.stage_flag(PINCHE_GATO), 2)
	assert_eq(Quests.objective(PINCHE_GATO), "Look for Pippo on 12th Ave.")
	var saved: Dictionary = SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)
	GameState.reset()
	assert_true(SaveGame.restore(GameState, saved))
	assert_eq(Quests.objective(PINCHE_GATO), "Look for Pippo on 12th Ave.", "kept through a save")
	Quests.advance(PINCHE_GATO, 3)
	assert_true(Quests.objective(PINCHE_GATO) != "Look for Pippo on 12th Ave.", "gone at the next stage")
