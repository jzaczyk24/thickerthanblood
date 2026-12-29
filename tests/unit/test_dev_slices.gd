extends TestCase
## The development slices (brief FL01 section 2): each opens on its own,
## keeps to its own save, and a production build gets none of it.

const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const PRODUCTION: String = "user://test_dev_slices_production.json"

var _real_save: String
var _available: Callable


func before_each() -> void:
	_real_save = SaveGame.path
	_available = DevBuild.available
	DevBuild.leave()
	GameState.reset()
	SaveGame.path = PRODUCTION
	SaveGame.delete()


func after_each() -> void:
	for action: StringName in InputMap.get_actions():
		Input.action_release(action)
	tree.paused = false
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	for entry: Dictionary in Slices.SLICES:
		var path: String = Slices.save_path(entry["id"])
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	DevBuild.leave()
	DevBuild.available = _available
	SaveGame.path = PRODUCTION
	SaveGame.delete()
	SaveGame.path = _real_save
	MusicManager.stop(0.0)
	GameState.reset()


func _open(path: String) -> Node:
	tree.change_scene_to_file(path)
	for i: int in 240:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(3)
			return tree.current_scene
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func _save_here() -> void:
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))


func test_every_slice_opens_on_its_own() -> void:
	for entry: Dictionary in Slices.SLICES:
		var id: StringName = entry["id"]
		var path: String = Slices.start(id)
		assert_true(ResourceLoader.exists(path), "%s: %s" % [id, path])
		assert_eq(DevBuild.slice, id)
		assert_eq(SaveGame.path, Slices.save_path(id), String(id))
		assert_true(entry["status"] in [Slices.BLOCKOUT, Slices.IN_DEVELOPMENT, Slices.PLAYABLE], String(id))
		var scene: Node = await _open(path)
		assert_true(scene != null, String(id))


func test_flushing_starts_ready_to_test() -> void:
	var path: String = Slices.start(&"flushing")
	var level: Level = await _open(path) as Level
	assert_eq(path, "res://src/levels/queens/streets/flushing.tscn")
	assert_true(GameState.party.get_member(&"alex") != null)
	assert_eq(GameState.money, Slices.START_MONEY)
	for member: CharacterState in GameState.party.members:
		assert_eq(member.health, member.get_max_health())
		assert_eq(member.stamina, member.get_max_stamina())
	assert_true(not GameState.inventory.is_empty(), "restoratives in the bag")
	assert_true(level.find_spawn(&"q14") != null)
	assert_true(level.player.global_position.distance_to(level.find_spawn(&"q14").global_position) < 1.0,
			"arrives where the bus lets off")
	assert_true(level.get_node_or_null(^"World/Alex") != null)
	assert_eq(MusicManager.get_current_key(), &"cash_only")


func test_slices_never_touch_the_players_save_or_each_other() -> void:
	GameState.money = 777
	GameState.set_location(GameState.FIRST_LEVEL, &"start")
	_save_here()
	var mine: String = FileAccess.get_file_as_string(PRODUCTION)
	for round_: int in 3:
		for id: StringName in [&"flushing", &"astoria", &"whitestone"]:
			Slices.start(id)
			assert_eq(GameState.money != 777, true, "nothing leaks in")
			assert_true(not GameState.is_flag_set(&"round_mark"), "no flag from the last slice")
			GameState.set_flag(&"round_mark")
			GameState.money = 1000 + round_
			_save_here()
			DevBuild.leave()
			assert_eq(SaveGame.path, PRODUCTION)
	assert_eq(FileAccess.get_file_as_string(PRODUCTION), mine)


func test_continue_keeps_a_slices_progress_and_restart_forgets_it() -> void:
	Slices.start(&"flushing")
	GameState.money = 4321
	_save_here()
	Slices.start(&"astoria")
	assert_true(Slices.has_save(&"flushing"))
	assert_eq(Slices.resume(&"flushing"), "res://src/levels/queens/streets/flushing.tscn")
	assert_eq(GameState.money, 4321)
	assert_eq(String(GameState.get_flag(Slices.FLAG)), "flushing")
	assert_eq(DevBuild.slice, &"flushing")
	Slices.start(&"flushing")
	assert_eq(GameState.money, Slices.START_MONEY)
	assert_true(not Slices.has_save(&"flushing"))


func test_a_production_build_has_no_development_menus() -> void:
	DevBuild.available = func() -> bool: return false
	var title: Node = await _open(GameState.TITLE_SCENE)
	var options: String = " ".join(title.get("_options") as PackedStringArray)
	assert_true(options.contains("NEW GAME") and not options.contains("DEVELOPMENT"), options)
	var exports: String = FileAccess.get_file_as_string("res://tools/macos/export_presets.macos.cfg")
	assert_true(exports.contains("src/dev/*") and exports.contains("data/dev/*"),
			"production presets leave the development folders out")


func test_the_development_pause_page_opens_only_in_a_slice() -> void:
	var path: String = Slices.start(&"flushing")
	var level: Level = await _open(path) as Level
	assert_true(DevBuild.enabled() and DevBuild.in_session())
	var rows: Array = level.item_menu.pause_menu.rows()
	assert_true(rows.any(func(row: Variant) -> bool: return str(row).contains("Development")), str(rows))
	DevBuild.leave()
	assert_true(not level.item_menu.pause_menu.rows().any(func(row: Variant) -> bool: return str(row).contains("Development")))


func test_dev_fights_load_and_name_enemies() -> void:
	for id: String in ["two", "three", "four"]:
		var fight: EncounterData = load("res://data/dev/flushing/%s.tres" % id) as EncounterData
		assert_true(fight != null, id)
		assert_eq(fight.enemies.size(), {"two": 2, "three": 3, "four": 4}[id], id)


func test_flushing_repeats_with_the_same_seed_and_guides_stay_in_development() -> void:
	Slices.start(&"flushing")
	assert_eq(TrafficDirector.qa_seed, 2002)
	DevBuild.leave()
	assert_eq(TrafficDirector.qa_seed, 0)
