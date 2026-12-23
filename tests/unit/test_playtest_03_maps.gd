extends TestCase
## Playtest 03, item 7: the map button works in every walkable scene. Streets
## and shops in a neighborhood table draw it; the rest name the place, with no
## streets and no Whitestone marker.

## Scenes that are never walked in play: cutscenes, the boss fight (only the
## developer lab loads it), the test street and art layers.
const NOT_WALKED: PackedStringArray = ["travel_home.tscn", "gantry_finale.tscn", "test_street.tscn",
	"freddys_corner.tscn", "street_art.tscn", "150th_street_life.tscn"]
const VENUE_DIR: String = "res://src/levels/queens/"
const STREET: String = "res://src/levels/whitestone/14th_ave_west.tscn"

var _old_path: String


func before_each() -> void:
	_old_path = SaveGame.path
	SaveGame.path = "user://test_playtest_03_maps.json"
	SaveGame.delete()
	GameState.reset()


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	SaveGame.delete()
	SaveGame.path = _old_path
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _await_scene(path: String) -> Level:
	for i: int in 180:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _go(path: String, stage: String = "", spawn: StringName = &"") -> Level:
	GameState.set_flag(PrologueScene.STAGE_FLAG, stage)
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	return await _await_scene(path)


func _tap(event: InputEvent) -> void:
	for pressed: bool in [true, false]:
		var copy: InputEvent = event.duplicate()
		copy.set(&"pressed", pressed)
		Input.parse_input_event(copy)
		Input.flush_buffered_events()
		await physics_frames(3)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return event


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	return event


func _scenes(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".tscn") and not file.ends_with("_art.tscn") and not file in NOT_WALKED:
			out.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(_scenes(dir.path_join(sub)))
	return out


func test_every_walkable_scene_has_exactly_one_kind_of_map() -> void:
	var scenes: PackedStringArray = _scenes("res://src/levels")
	assert_eq(scenes.size(), 36, "inventory: %s" % [scenes])
	for path: String in scenes:
		var in_table: bool = Neighborhood.for_level(path) != null
		assert_true(in_table != MapAreas.has(path), path)
	for path: String in MapAreas.AREAS:
		assert_true(ResourceLoader.exists(path), path)


func test_places_outside_whitestone_open_a_named_page_with_keyboard_and_pad() -> void:
	for path: String in MapAreas.AREAS:
		var stage: String = "kitchen" if path.ends_with("morales_house.tscn") else ""
		if path.ends_with("malba_house.tscn"):
			stage = "2002"
		GameState.reset()
		var level: Level = await _go(path, stage)
		assert_true(level.neighborhood_map == null, "%s: no Whitestone marker" % path)
		var map: AreaMap = level.area_map
		assert_true(map != null, path)
		assert_eq(map.tag_text(), "", "%s: no corner tag" % path)
		level.player.unlock_controls(&"story")
		assert_true(level.dialogue_box == null or not level.dialogue_box.is_open(), "%s: nothing talking" % path)
		for pair: Array in [[_key(KEY_M), _key(KEY_ESCAPE)], [_pad(JOY_BUTTON_Y), _pad(JOY_BUTTON_B)]]:
			await _tap(pair[0])
			assert_true(map.is_open(), "%s: opens" % path)
			await _tap(pair[1])
			assert_true(not map.is_open() and level.player.controls_enabled, "%s: closes" % path)
		var words: PackedStringArray = (map.get_node(^"Page") as AreaMapPage).lines()
		assert_eq(words[0], MapAreas.area_of(path))
		assert_true("Whitestone" not in words, path)
		assert_true(not GameState.is_flag_set(NeighborhoodMap.OPENED_FLAG), "the Whitestone hint still waits")
	GameState.set_flag(PrologueScene.STAGE_FLAG, "2002")
	assert_eq(MapAreas.area_of("res://src/levels/prologue/malba_house.tscn"), "Malba, 2002")


## By car out of Whitestone and back, then saved and continued in a venue.
func test_the_car_leaves_no_stale_marker_and_continue_keeps_the_page() -> void:
	var street: Level = await _go(STREET)
	assert_true(street.neighborhood_map != null and street.area_map == null)
	for venue: StringName in WhitestoneStreet.VENUES:
		var room: Level = await _go(VENUE_DIR + venue + ".tscn")
		assert_true(room.neighborhood_map == null and room.area_map != null, venue)
	var path: String = VENUE_DIR + "astoria_gym.tscn"
	var gym: Level = await _go(path)
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, gym.player.global_position, Vector2.LEFT)))
	GameState.reset()
	tree.change_scene_to_file(GameState.TITLE_SCENE)
	await tree.process_frame
	await physics_frames(3)
	(tree.current_scene as TitleScreen).choose(0)
	gym = await _await_scene(path)
	assert_eq(gym.area_map.area(), "Astoria")
	street = await _go(STREET, "", &"car_west")
	assert_true(street.neighborhood_map != null and street.area_map == null, "Whitestone's map again")
	assert_vec_almost_eq(street.neighborhood_map.player_spot(),
			street.neighborhood_map.hood.to_shared("14th_west", street.player.global_position), 0.01)
