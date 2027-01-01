extends TestCase
## Tina's EMS station (source/art/ems_station, docs/EMS_STATION.md): the bay's
## camera and collision, the optional close-ups, and the Night Shift handoff
## on the way out: only after the story is done, once, with one reward.

const STATION: String = "res://src/levels/queens/ems_station.tscn"
const WEST: String = "res://src/levels/whitestone/14th_ave_west.tscn"
const LIGHT: EquipmentData = preload("res://data/equipment/weapons/personal/night_shift.tres")
const D: String = "res://data/dialogue/queens_ems_partner.txt"

var _old_save_path: String


func before_each() -> void:
	_old_save_path = SaveGame.path
	SaveGame.path = "user://test_ems_station.json"
	SaveGame.delete()
	GameState.reset()


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	SaveGame.delete()
	SaveGame.path = _old_save_path
	GameState.reset()


func _open() -> Level:
	GameState.join_party(&"alex")
	GameState.set_location(STATION, &"entrance")
	tree.change_scene_to_file(STATION)
	return await _wait(STATION)


func _wait(path: String) -> Level:
	for i: int in 180:
		await tree.process_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == path \
				and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return tree.current_scene as Level
	fail("never reached %s" % path)
	return null


func _free(level: Level, at: Vector2) -> bool:
	var probe := PhysicsShapeQueryParameters2D.new()
	var feet := CircleShape2D.new()
	feet.radius = 9.5
	probe.shape = feet
	probe.transform = Transform2D(0.0, at + Vector2(0, -8))
	probe.collision_mask = level.player.collision_mask
	probe.exclude = [level.player.get_rid()]
	return level.get_world_2d().direct_space_state.intersect_shape(probe, 1).is_empty()


func _finish_story() -> void:
	var runner := DialogueRunner.new(DialogueScript.load_file(D), GameState)
	runner.event_raised.connect(func(event_name: StringName) -> void: WorldEvents.handle(event_name))
	runner.start(&"start")
	for i: int in 30:
		if not runner.is_running():
			break
		if runner.is_waiting_for_choice():
			runner.choose(0)
		else:
			runner.advance()


func _leave(level: Level) -> void:
	var door: Door = level.get_node(^"World/ExitDoor")
	level.player.global_position = door.global_position + Vector2(0, 2)
	await physics_frames(4)


func test_the_bay_the_camera_and_the_wings() -> void:
	var level: Level = await _open()
	assert_eq(Rect2i(level.camera.limit_left, level.camera.limit_top,
			level.camera.limit_right - level.camera.limit_left, level.camera.limit_bottom - level.camera.limit_top),
			Rect2i(-128, -40, 640, 360))
	assert_eq((level.get_node(^"Bay") as Sprite2D).position, Vector2(-128, -40))
	var door: Door = level.get_node(^"World/ExitDoor")
	assert_eq(door.position, Vector2(192, 314))
	assert_eq(door.target_level, WEST)
	assert_eq(door.target_spawn, &"car_west")
	assert_eq(level.find_spawn(&"entrance").position, Vector2(192, 288))
	# Arriving feet stand clear of the doors, and the way out has somewhere to land.
	assert_true(level.find_spawn(&"entrance").position.y + 2.0 < door.position.y - 6.0)
	assert_true(FileAccess.get_file_as_string(WEST).contains('id = &"car_west"'))
	assert_eq((level.get_node(^"World/Partner") as Node2D).position, Vector2(128, 192))
	assert_true(level.get_node_or_null(^"World/Partner/QuestMarker") != null)
	# Both wings and around the rig's front corners.
	for at: Vector2 in [Vector2(-100, 170), Vector2(-100, 300), Vector2(490, 200), Vector2(440, 110),
			Vector2(170, 180), Vector2(345, 180), Vector2(192, 250), Vector2(-100, 265)]:
		assert_true(_free(level, at), "%s is open" % at)
	for at: Vector2 in [Vector2(256, 140), Vector2(80, 110), Vector2(-44, 225), Vector2(375, 150),
			Vector2(-120, 200), Vector2(508, 200)]:
		assert_true(not _free(level, at), "%s is solid" % at)


func test_dispatch_and_coffee_are_optional_and_grant_nothing() -> void:
	var level: Level = await _open()
	var money: int = GameState.money
	for spot_name: String in ["DispatchDesk", "CoffeeCounter"]:
		var spot: ViewSpot = level.get_node("World/" + spot_name)
		assert_true(spot.interactable.interact(level.player))
		var view: ViewInsert = level.get_node_or_null(^"ViewInsert")
		assert_true(view != null and not level.player.controls_enabled, spot_name)
		view.close()
		await tree.process_frame
		assert_true(level.player.controls_enabled)
		assert_true(level.get_node_or_null(^"ViewInsert") == null)
	assert_eq(GameState.money, money)
	assert_true(not GameState.party.owns(LIGHT))


func test_leaving_before_the_story_shows_no_handoff() -> void:
	var level: Level = await _open()
	await _leave(level)
	var out: Level = await _wait(WEST)
	assert_true(out != null)
	assert_true(not GameState.is_flag_set(&"ems_handoff_seen"))
	assert_true(not GameState.party.owns(LIGHT))


func test_the_handoff_plays_once_on_the_way_out() -> void:
	var level: Level = await _open()
	_finish_story()
	assert_true(Quests.is_done(&"tina_personal_story"))
	assert_true(GameState.party.owns(LIGHT))
	var owned: int = GameState.party.inventory.get_count(LIGHT)
	await _leave(level)
	var view: ViewInsert = level.get_node_or_null(^"ViewInsert")
	assert_true(view != null, "the flashlight changes hands")
	assert_eq(tree.current_scene, level, "the doors wait for it")
	view.close()
	await _wait(WEST)
	assert_true(GameState.is_flag_set(&"ems_handoff_seen"))
	assert_eq(GameState.party.inventory.get_count(LIGHT), owned, "no second light")
	# Saved, reloaded and visited again: straight out, nothing new.
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, Vector2(100, 100), Vector2.DOWN)))
	GameState.reset()
	assert_true(SaveGame.restore(GameState, SaveGame.read()))
	assert_true(GameState.is_flag_set(&"ems_handoff_seen"))
	tree.current_scene.free()
	tree.current_scene = null
	level = await _open()
	_finish_story()
	await _leave(level)
	await _wait(WEST)
	assert_eq(GameState.party.inventory.get_count(LIGHT), owned)
