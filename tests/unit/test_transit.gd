extends TestCase

const Transit: GDScript = preload("res://src/dev/transit.gd")
const Page: GDScript = preload("res://src/dev/dev_pause.gd")
var _save: String


func before_each() -> void:
	_save = SaveGame.path
	SaveGame.path = "user://test_transit.json"
	DevBuild.slice = &"whitestone"
	GameState.reset()
	GameState.join_party(&"alex")
	GameState.join_party(&"tina")
	GameState.join_party(&"darius")
	GameState.money = 2831
	GameState.set_flag(&"transit_check")


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	tree.paused = false
	DevBuild.leave()
	BusService.just_arrived = false
	MusicManager.stop(0.0)
	SaveGame.delete()
	SaveGame.path = _save
	GameState.reset()


func _arrive(id: String) -> Level:
	var path: String = Transit.STOPS[id][1]
	for tick: int in 240:
		await tree.process_frame
		if tree.current_scene != null and tree.current_scene.scene_file_path == path:
			await physics_frames(4)
			var level := tree.current_scene as Level
			assert_true(not level.dialogue_box.is_open())
			assert_true(level.player.controls_enabled)
			assert_eq(GameState.money, 2831)
			assert_eq(GameState.party.members.size(), 4)
			assert_true(GameState.is_flag_set(&"transit_check"))
			assert_eq(DevBuild.slice, &"whitestone")
			assert_eq(SaveGame.path, "user://test_transit.json")
			assert_true(not level.player.test_move(level.player.global_transform, Vector2.ZERO, null, 0.08, true), "spawn clear: " + id)
			return level
	fail("did not arrive at " + id)
	return null


func _choose(level: Level, node: String, index: int) -> void:
	var target := level.get_node("World/" + node) as Interactable
	level.player.global_position = target.global_position + Vector2(0, 26)
	level.player.facing = Vector2.UP
	await physics_frames(2)
	assert_true(level.player.try_interact(), node)
	assert_true(level.dialogue_box.is_choosing(), "boarding " + node)
	if not level.dialogue_box.is_choosing():
		return
	level.dialogue_box.call(&"_select", index)
	level.dialogue_box.call(&"_confirm")


func test_bus_train_transfer_and_return_in_one_session() -> void:
	GameState.set_location(GameState.FIRST_LEVEL, &"arrival")
	tree.change_scene_to_file(GameState.FIRST_LEVEL)
	var street := await _arrive("whitestone")
	await _choose(street, "BusStop1/Interactable", 1)
	await physics_frames(3)
	assert_eq(tree.current_scene, street)
	assert_true(not GameState.is_flag_set(BusService.BY_BUS_FLAG))
	await _choose(street, "BusStop2/Interactable", 0)
	street = await _arrive("flushing")
	for i in range(1, 5):
		await _choose(street, "SubwayDoor%d" % i, 3)
		await physics_frames(2)
		assert_eq(tree.current_scene, street)
	await _choose(street, "SubwayDoor1", 0)
	street = await _arrive("jackson")
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, street.player.global_position, street.player.facing)))
	var saved_at := street.player.global_position
	assert_true(SaveGame.restore(GameState, SaveGame.read()))
	tree.change_scene_to_file(GameState.level_path)
	street = await _arrive("jackson")
	assert_eq(street.player.global_position, saved_at)
	assert_true(not (street.get_node(^"%DiStefanoCar") as StoryProp).visible)
	await _choose(street, "TransitReturn", 1)
	street = await _arrive("lic")
	await _choose(street, "TransitReturn", 2)
	street = await _arrive("astoria")
	await _choose(street, "TransitReturn", 1)
	street = await _arrive("main")
	assert_eq(GameState.spawn, &"train")
	for i in range(1, 5):
		await _choose(street, "BusStop%d/Interactable" % i, 1 if i == 1 else 2)
		await physics_frames(2)
		assert_eq(tree.current_scene, street)
	await _choose(street, "BusStop2/Interactable", 0)
	street = await _arrive("jamaica")
	await _choose(street, "TransitReturn", 2)
	street = await _arrive("whitestone")
	assert_true(not GameState.is_flag_set(BusService.BY_BUS_FLAG))


func test_shortcuts_keep_the_slice_and_release_has_no_preview() -> void:
	assert_true(Transit.travel(tree, "malba"))
	var street := await _arrive("malba")
	var menu: RefCounted = Page.new()
	var options: PackedStringArray = menu.call(&"rows", tree)
	var row := options.find("Travel: Flushing / Main St (7)")
	assert_true(row >= 0)
	assert_eq(menu.call(&"pick", row, tree), "close")
	street = await _arrive("main")
	DevBuild.leave()
	assert_true(not Transit.travel(tree, "jackson"))
	var previous := DevBuild.available
	DevBuild.slice = &"whitestone"
	DevBuild.available = func() -> bool: return false
	assert_true(not Transit.travel(tree, "main"))
	DevBuild.available = previous
