extends TestCase
## The exploration framework (ADR 0031): neighborhood rules, the world
## checker, story access, side-story prerequisites and inventory steps, and
## people who stay where they walked to.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const ROAD: String = "res://src/levels/whitestone/12th_ave_west.tscn"
const PIZZERIA: String = "res://src/levels/pizzeria/pizzeria.tscn"
const FIXTURE: String = "user://test_world_fixture.tscn"
const QUEST: StringName = &"lawn_chair_summit"
const OTHER: StringName = &"communion_money"

var _required_flags: Array[StringName]
var _required_quests: Array[StringName]


func before_each() -> void:
	GameState.reset()
	_required_flags = Quests.find(QUEST).requires_flags.duplicate()
	_required_quests = Quests.find(QUEST).requires_quests.duplicate()


func after_each() -> void:
	Quests.find(QUEST).requires_flags = _required_flags
	Quests.find(QUEST).requires_quests = _required_quests
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	if FileAccess.file_exists(FIXTURE):
		DirAccess.remove_absolute(FIXTURE)
	MusicManager.stop(0.0)
	GameState.reset()


func _go(path: String, spawn: StringName = &"") -> Level:
	GameState.set_location(path, spawn)
	tree.change_scene_to_file(path)
	for i: int in 180:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _whitestone() -> Neighborhood:
	return Neighborhood.for_level(STREET)


# --- Neighborhood rules ---

func test_the_arrival_point_is_named_and_is_where_a_new_street_visit_starts() -> void:
	var hood: Neighborhood = _whitestone()
	var arrival: Dictionary = hood.arrival()
	assert_eq(arrival.get("map"), "150th")
	var level: Level = await _go(STREET, StringName(String(arrival["spawn"])))
	# The corner of 150th Street and 12th Road (James, 2026-12-23).
	assert_vec_almost_eq(level.player.global_position, Vector2(880, 432), 1.0)


func test_walking_in_a_neighborhood_discovers_it() -> void:
	assert_true(not GameState.is_flag_set(_whitestone().found_flag()))
	await _go(PIZZERIA, &"entrance")
	assert_true(GameState.is_flag_set(_whitestone().found_flag()))


func test_a_street_without_its_own_cue_takes_the_neighborhoods() -> void:
	var level: Level = (load(STREET) as PackedScene).instantiate() as Level
	level.music_cue = &""
	scratch.add_child(level)
	await physics_frames(2)
	assert_eq(MusicManager.get_current_key(), &"150th_street")


func test_a_table_entry_is_closed_only_while_its_flag_is_unset() -> void:
	var entry: Dictionary = {"requires": "test_door_key"}
	assert_true(not Neighborhood.is_open(entry, GameState.get_flag))
	GameState.set_flag(&"test_door_key")
	assert_true(Neighborhood.is_open(entry, GameState.get_flag))
	assert_true(Neighborhood.is_open({}, GameState.get_flag))


func test_a_closed_door_refuses_and_says_so() -> void:
	var level: Level = await _go(STREET, &"pizzeria_front")
	var door: Door = level.get_node(^"World/PizzeriaDoor") as Door
	door.requires_flag = &"test_door_key"
	var refusals: Array[int] = []
	door.refused.connect(func() -> void: refusals.append(1))
	door.use()
	await physics_frames(3)
	assert_eq(refusals.size(), 1)
	assert_eq(tree.current_scene, level as Node, "still on the street")
	assert_true(level.dialogue_box.is_open(), "the player is told")


func test_shop_doors_offer_a_named_prompt_and_the_button_goes_in() -> void:
	var level: Level = await _go(STREET, &"pizzeria_front")
	var door: Door = level.get_node(^"World/PizzeriaDoor") as Door
	var prompt: Interactable = door.get_node(^"Prompt") as Interactable
	assert_eq(prompt.get_prompt_verb(), "Enter Jimmy's Pizza")
	var used: Array[String] = []
	door.used.connect(func(target: String, _spawn: StringName) -> void: used.append(target))
	prompt.interact(level.player)
	assert_eq(used, [PIZZERIA] as Array[String])
	await physics_frames(3)


# --- The world checker ---

func test_whitestone_passes_every_world_check() -> void:
	var problems: PackedStringArray = await WorldValidator.new(tree).validate(_whitestone())
	assert_eq(problems.size(), 0, "\n".join(problems))


func test_the_checker_catches_broken_exits_spawns_and_walls() -> void:
	var root := Node2D.new()
	root.name = "Fixture"
	# A spawn sealed inside four walls, inside its own exit, which leads to a
	# spawn that isn't there.
	var walls := StaticBody2D.new()
	_own(root, root, walls)
	for offset: Vector2 in [Vector2(-48, 0), Vector2(48, 0), Vector2(0, -48), Vector2(0, 48)]:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(32, 128) if offset.x != 0.0 else Vector2(128, 32)
		shape.shape = box
		shape.position = offset
		_own(root, walls, shape)
	var spawn := SpawnPoint.new()
	spawn.id = &"start"
	spawn.position = Vector2(0, 8)
	_own(root, root, spawn)
	_own(root, root, _door("Loop", Vector2(0, 0), PIZZERIA, &"nowhere"))
	_own(root, root, _door("Outside", Vector2(400, 0), PIZZERIA, &"entrance"))
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, FIXTURE)
	root.free()
	var checker := WorldValidator.new(tree)
	await checker.check_scene(FIXTURE)
	var text: String = "\n".join(checker.problems)
	assert_true("transition loop" in text, text)
	assert_true("wants spawn nowhere" in text, text)
	assert_true("exit Outside can't be walked to" in text, text)


func _door(door_name: String, at: Vector2, level: String, spawn: StringName) -> Door:
	var door := Door.new()
	door.name = door_name
	door.position = at
	door.target_level = level
	door.target_spawn = spawn
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = Vector2(16, 16)
	shape.shape = box
	door.add_child(shape)
	return door


func _own(root: Node, parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = root
	for grandchild: Node in child.get_children():
		grandchild.owner = root


# --- Side stories ---

func test_side_story_data_is_sound() -> void:
	var problems: PackedStringArray = Quests.data_problems()
	assert_eq(problems.size(), 0, "\n".join(problems))


func test_every_script_moves_side_stories_within_their_stages() -> void:
	var move := RegEx.create_from_string("~ set quest_([a-z0-9_]+) = (\\d+)")
	var done := RegEx.create_from_string("~ do (?:quest_done_|check_quest_)([a-z0-9_]+)")
	for file: String in DirAccess.get_files_at("res://data/dialogue/"):
		if not file.ends_with(".txt"):
			continue
		var text: String = FileAccess.get_file_as_string("res://data/dialogue/" + file)
		for found: RegExMatch in move.search_all(text):
			var quest: QuestData = Quests.find(StringName(found.get_string(1)))
			assert_true(quest != null, "%s moves unknown story %s" % [file, found.get_string(1)])
			if quest != null:
				assert_true(int(found.get_string(2)) <= quest.objectives.size(),
						"%s sets %s past its last objective" % [file, quest.id])
		for found: RegExMatch in done.search_all(text):
			assert_true(Quests.find(StringName(found.get_string(1))) != null,
					"%s names unknown story %s" % [file, found.get_string(1)])


func test_prerequisites_hold_a_story_back_until_met() -> void:
	var quest: QuestData = Quests.find(QUEST)
	quest.requires_flags = [&"test_heard_about_it"]
	quest.requires_quests = [OTHER]
	Quests.advance(QUEST, 1)
	assert_eq(Quests.stage(QUEST), 0, "can't start")
	WorldEvents.handle(&"check_quest_lawn_chair_summit")
	assert_true(not GameState.is_flag_set(&"quest_lawn_chair_summit_open"))
	GameState.set_flag(&"test_heard_about_it")
	assert_true(not Quests.is_available(QUEST), "still needs the other story")
	Quests.complete(OTHER)
	WorldEvents.handle(&"check_quest_lawn_chair_summit")
	assert_true(GameState.is_flag_set(&"quest_lawn_chair_summit_open"))
	Quests.advance(QUEST, 1)
	assert_eq(Quests.stage(QUEST), 1)


func test_a_locked_story_has_no_marker() -> void:
	Quests.find(QUEST).requires_flags = [&"test_heard_about_it"]
	var marker := QuestMarker.new()
	marker.quest_id = QUEST
	scratch.add_child(marker)
	assert_true(not marker.visible)
	GameState.set_flag(&"test_heard_about_it")
	assert_true(marker.visible)


func test_a_story_that_requires_itself_is_reported() -> void:
	Quests.find(QUEST).requires_quests = [QUEST]
	assert_true("requires itself" in "\n".join(Quests.data_problems()))


func test_generic_item_steps_give_once_check_and_take() -> void:
	var tuna: ItemData = ItemCatalog.find(&"can_of_tuna")
	assert_eq(WorldEvents.handle(&"give_item_can_of_tuna").size(), 1)
	assert_eq(WorldEvents.handle(&"give_item_can_of_tuna").size(), 0, "only once ever")
	WorldEvents.handle(&"check_item_can_of_tuna")
	assert_true(GameState.is_flag_set(&"has_item_can_of_tuna"))
	assert_eq(WorldEvents.handle(&"take_item_can_of_tuna").size(), 1)
	assert_true(not GameState.inventory.has(tuna))
	assert_true(not GameState.is_flag_set(&"has_item_can_of_tuna"))
	assert_true(WorldEvents.is_code_flag(&"has_item_can_of_tuna"))


# --- People ---

func test_the_old_man_is_still_where_he_walked_to_after_leaving_and_loading() -> void:
	GameState.set_flag(&"quest_substory_01_pinche_gato", 3)
	var level: Level = await _go(ROAD, &"")
	var old_man: Npc = level.find_child("OldMan", true, false) as Npc
	var walk: WalkOnEvent = old_man.find_children("*", "WalkOnEvent", false, false)[0] as WalkOnEvent
	var home: Vector2 = old_man.global_position
	level.dialogue_box.event_raised.emit(walk.event)
	assert_true(GameState.is_flag_set(walk.moved_flag()))
	var data: Dictionary = SaveGame.snapshot(GameState, level.player.global_position, Vector2.DOWN)
	level = await _go(PIZZERIA, &"entrance")
	assert_true(SaveGame.restore(GameState, JSON.parse_string(JSON.stringify(data)) as Dictionary))
	level = await _go(ROAD, &"")
	old_man = level.find_child("OldMan", true, false) as Npc
	walk = old_man.find_children("*", "WalkOnEvent", false, false)[0] as WalkOnEvent
	assert_vec_almost_eq(old_man.global_position, walk.to, 1.0)
	assert_true(home.distance_to(walk.to) > 8.0)


func test_a_patroller_walks_its_points_and_waits_for_the_player() -> void:
	var level: Level = await _go(STREET, &"arrival")
	var npc: Npc = (load("res://src/actors/npc/npc.tscn") as PackedScene).instantiate() as Npc
	var patrol := Patrol.new()
	var home: Vector2 = level.player.global_position + Vector2(-300, 0)
	patrol.points = PackedVector2Array([home, home + Vector2(0, 40)])
	patrol.speed = 120.0
	patrol.pause_seconds = 0.0
	npc.add_child(patrol)
	level.get_node(^"World").add_child(npc)
	await physics_frames(12)
	assert_true(npc.global_position.y > home.y + 10.0, "walking")
	level.player.global_position = npc.global_position + Vector2(0, 30)
	var held: Vector2 = npc.global_position
	await physics_frames(12)
	assert_vec_almost_eq(npc.global_position, held, 0.1, "waits for the player")
	assert_eq(npc.collision_layer, 4, "and stays solid")


# --- Development tools ---

func test_the_world_inspector_reports_place_story_and_flags() -> void:
	var level: Level = await _go(STREET, &"arrival")
	GameState.set_flag(&"test_marker_flag")
	var inspector: WorldInspector = level.get_node(^"WorldInspector") as WorldInspector
	var text: String = inspector.report()
	for wanted: String in ["Whitestone", "150th St", "substory_01_pinche_gato: stage 0", "test_marker_flag"]:
		assert_true(wanted in text, "%s missing from:\n%s" % [wanted, text])
