extends TestCase
## Playtest 06: the roaming-group prototype is off unless a developer turns it
## on, counts only active outdoor walking and logs what happens.

const Roaming: GDScript = preload("res://src/debug/roaming_prototype.gd")
const Menu: GDScript = preload("res://src/debug/dev_menu.gd")
const ROAD: String = "res://src/levels/whitestone/12th_ave_west.tscn"
const NORTH: String = "res://src/levels/whitestone/150th_north.tscn"
const DELI: String = "res://src/levels/whitestone/deli.tscn"
const LOG: String = "user://test_roaming.csv"


## Keeps the test in the level: combat is not entered.
class Probe extends "res://src/debug/roaming_prototype.gd":
	var fights: Array[EncounterData] = []

	func _start_fight(fight: EncounterData, _player: Player) -> void:
		fights.append(fight)
		GameState.start_encounter(fight, Vector2.ZERO, Vector2.DOWN)


var _probe: Probe
var _old_path: String


func before_each() -> void:
	GameState.reset()
	_old_path = SaveGame.path
	SaveGame.path = "user://test_roaming_save.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LOG))
	_probe = Probe.new()
	_probe.log_path = LOG
	_probe.rng.seed = 7
	_probe.schedule()
	_probe.set_physics_process(false)
	scratch.add_child(_probe)


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	var live: Node = tree.root.get_node_or_null(Roaming.NODE_NAME)
	if live != null:
		live.free()
	SaveGame.path = _old_path
	MusicManager.stop(0.0)
	GameState.reset()


func _go(path: String) -> Level:
	GameState.set_location(path, &"")
	tree.change_scene_to_file(path)
	for i: int in 180:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(2)
			var level: Level = tree.current_scene as Level
			level.player.set_physics_process(false)
			level.player.velocity = Vector2(70, 0)
			return level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func test_off_by_default_and_toggled_from_the_dev_menu() -> void:
	assert_true(tree.root.get_node_or_null(Roaming.NODE_NAME) == null, "nothing runs")
	var menu: CanvasLayer = Menu.new()
	scratch.add_child(menu)
	assert_true(tree.root.get_node_or_null(Roaming.NODE_NAME) == null, "still nothing")
	menu.toggle_roaming()
	assert_true(tree.root.get_node_or_null(Roaming.NODE_NAME) != null, "on")
	menu.toggle_roaming()
	assert_true(tree.root.get_node_or_null(Roaming.NODE_NAME) == null, "off again")


func test_interval_is_four_to_six_minutes() -> void:
	for i: int in 200:
		_probe.schedule()
		assert_true(_probe.next_at >= 240.0 and _probe.next_at <= 360.0, str(_probe.next_at))


func test_only_active_outdoor_walking_counts() -> void:
	var level: Level = await _go(NORTH)
	assert_true(_probe.is_active(level))
	level.player.velocity = Vector2.ZERO
	assert_true(not _probe.is_active(level), "standing")
	level.player.velocity = Vector2(70, 0)
	level.player.lock_controls(&"dialogue")
	assert_true(not _probe.is_active(level), "dialogue, menus and forced scenes lock him")
	level.player.unlock_controls(&"dialogue")
	level.player.scripted_moving = true
	assert_true(not _probe.is_active(level), "staged walk")
	level.free()
	tree.current_scene = null
	level = await _go(DELI)
	assert_true(not _probe.is_active(level), "interior")
	level.free()
	tree.current_scene = null
	level = await _go(ROAD)
	assert_true(_probe.is_active(level))
	GameState.set_flag(Quests.stage_flag(&"substory_01_pinche_gato"), 2)
	assert_true(not _probe.is_active(level), "the driveway sequence")


func test_opportunity_avoided_contact_and_xp_are_logged() -> void:
	var level: Level = await _go(NORTH)
	_probe.tick(_probe.next_at - 1.0, level)
	assert_true(_probe.group == null, "not yet")
	_probe.tick(2.0, level)
	assert_true(_probe.group != null, "a group on the street")
	assert_true(_probe.group.global_position.distance_to(level.player.global_position) >= 200.0, "seen from afar")
	assert_eq(_probe.count("opportunity"), 1)
	_probe.group.global_position = level.player.global_position + Vector2(600, 0)
	_probe.tick(0.016, level)
	assert_eq([_probe.count("avoided"), _probe.count("contact"), _probe.total_xp()], [1, 0, 0])
	assert_true(_probe.group == null)
	assert_true(_probe.spawn(level))
	_probe.group.global_position = level.player.global_position
	_probe.tick(0.016, level)
	assert_eq(_probe.count("contact"), 1)
	var fight: EncounterData = _probe.fights[0]
	assert_eq([fight.reward_money, fight.reward_items.size(), fight.xp_reward], [0, 0, 40])
	var money: int = GameState.money
	GameState.finish_encounter(true)
	_probe.tick(0.016, level)
	assert_eq([_probe.count("won"), _probe.total_xp(), GameState.money], [1, 40, money])
	assert_eq((load("res://data/encounters/pizzeria_street.tres") as EncounterData).reward_money, 500, "the story fight is untouched")
	var text: String = FileAccess.get_file_as_string(LOG)
	assert_true(text.begins_with("route,active_seconds,event,map,xp") and text.contains(",won,150th_north,40"), text)
	assert_true(_probe.spawn(level))
	level.free()
	tree.current_scene = null
	level = await _go(ROAD)
	_probe.tick(0.016, level)
	assert_eq(_probe.count("avoided"), 2, "walking off the map avoids them")
	_probe.start_route()
	assert_eq([_probe.route, _probe.active_seconds], [2, 0.0])
