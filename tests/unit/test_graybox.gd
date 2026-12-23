extends TestCase
## The graybox neighborhoods (ADR 0032): the approved areas each have one,
## it says what it is, nothing leads there from the game, and the developer
## picker walks in and out, and their streets can all be walked.

const AREAS: Array[String] = ["astoria", "flushing", "jackson_heights", "jamaica",
		"long_island_city", "malba"]


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _grayboxes() -> Array[Neighborhood]:
	var out: Array[Neighborhood] = []
	for hood: Neighborhood in Neighborhood.get_all():
		if hood.graybox:
			out.append(hood)
	return out


func _wait_for(path: String) -> Node:
	for i: int in 180:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return tree.current_scene
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func test_every_approved_area_has_a_graybox_with_nothing_invented_in_it() -> void:
	var ids: Array[String] = []
	for hood: Neighborhood in _grayboxes():
		ids.append(String(hood.id))
		assert_true(hood.places.is_empty() and hood.stories.is_empty() and hood.bus_stops.is_empty(),
				"%s is streets only" % hood.id)
		assert_eq(hood.maps.size(), 1)
	ids.sort()
	assert_eq(ids, AREAS)


func test_the_streets_keep_the_order_in_the_story_bible() -> void:
	var expected: Dictionary[String, Array] = {
		"astoria": ["29th St", "Steinway St", "30th Ave", "Broadway"],
		"flushing": ["College Point Blvd", "Union St", "Northern Blvd", "41st Ave"],
		"jackson_heights": ["74th St", "82nd St", "37th Ave", "Roosevelt Ave"],
		"jamaica": ["Van Wyck Expy", "Merrick Blvd", "Hillside Ave", "Archer Ave"],
	}
	for hood: Neighborhood in _grayboxes():
		var edges: Array = expected.get(String(hood.id), [])
		if edges.is_empty():
			continue
		var west: Dictionary = hood.find_street(String(edges[0]).to_snake_case())
		var east: Dictionary = hood.find_street(String(edges[1]).to_snake_case())
		var north: Dictionary = hood.find_street(String(edges[2]).to_snake_case())
		var south: Dictionary = hood.find_street(String(edges[3]).to_snake_case())
		for street: Dictionary in hood.streets:
			var points: PackedVector2Array = street["points"]
			if Neighborhood.runs_north_south(street):
				assert_true(points[0].x >= west["points"][0].x and points[0].x <= east["points"][0].x, "%s %s" % [hood.id, street["name"]])
			else:
				assert_true(points[0].y >= north["points"][0].y and points[0].y <= south["points"][0].y, "%s %s" % [hood.id, street["name"]])


func test_nothing_in_the_game_leads_to_a_graybox() -> void:
	var scenes: PackedStringArray = []
	for hood: Neighborhood in _grayboxes():
		scenes.append(hood.maps[hood.arrival()["map"]]["scene"])
	for hood: Neighborhood in Neighborhood.get_all():
		if hood.graybox:
			continue
		for map_id: String in hood.maps:
			var text: String = FileAccess.get_file_as_string(hood.maps[map_id]["scene"])
			assert_true(not text.contains("levels/graybox/"), "%s does not link to a graybox" % map_id)


func test_the_picker_walks_into_a_graybox_and_cancel_comes_back() -> void:
	tree.change_scene_to_file(GrayboxLevel.PICKER)
	var picker: GrayboxPicker = await _wait_for(GrayboxLevel.PICKER) as GrayboxPicker
	assert_eq(picker.buttons.size(), AREAS.size())
	assert_true(picker.buttons[0].has_focus(), "a pad can choose without a mouse")
	var hood: Neighborhood = _grayboxes()[0]
	var scene: String = hood.maps[hood.arrival()["map"]]["scene"]
	picker.enter(hood)
	var level: GrayboxLevel = await _wait_for(scene) as GrayboxLevel
	assert_true(level.neighborhood_map != null, "the neighborhood map works here")
	var cancel := InputEventAction.new()
	cancel.action = &"cancel"
	cancel.pressed = true
	Input.parse_input_event(cancel)
	await _wait_for(GrayboxLevel.PICKER)


func test_every_graybox_passes_the_world_checker() -> void:
	for hood: Neighborhood in _grayboxes():
		var problems: PackedStringArray = await WorldValidator.new(tree).validate(hood)
		assert_eq(problems, PackedStringArray(), String(hood.id))


func test_the_map_button_on_the_title_opens_the_picker() -> void:
	tree.change_scene_to_file("res://src/ui/title_screen.tscn")
	await _wait_for("res://src/ui/title_screen.tscn")
	var press := InputEventAction.new()
	press.action = &"map_open"
	press.pressed = true
	Input.parse_input_event(press)
	await _wait_for(GrayboxLevel.PICKER)
