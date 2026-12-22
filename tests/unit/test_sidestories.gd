extends TestCase
## The Whitestone side stories' progression rules (playtest 02, phase 4):
## active, declined, interrupted, completed and reloaded. No lines are
## checked beyond their being there: James writes them.

const EAST: String = "res://src/levels/whitestone/14th_ave_east.tscn"
const DELI: String = "res://src/levels/whitestone/deli.tscn"
const BARBER: String = "res://src/levels/whitestone/barber_shop.tscn"
const APARTMENT: String = "res://src/levels/whitestone/morales_apartment.tscn"
const D: String = "res://data/dialogue/"
const COFFEE: ItemData = preload("res://data/items/blue_paper_coffee.tres")
const PACKAGE: ItemData = preload("res://data/items/quest/missing_delivery.tres")
const SUMMIT: StringName = &"lawn_chair_summit"
const COMMUNION: StringName = &"communion_money"
const BARBERS: StringName = &"barbers_story"
const PERSONAL: StringName = &"sergio_personal_story"


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	GameState.reset()


func _go(path: String, spawn: StringName = &"") -> Level:
	GameState.set_location(path, spawn)
	return await _load(path)


func _load(path: String) -> Level:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	tree.change_scene_to_file(path)
	for i: int in 180:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path and tree.current_scene.is_node_ready():
			await physics_frames(2)
			return tree.current_scene as Level
		await tree.process_frame
	fail("never reached %s" % path)
	return null


## Plays a file to its end; [param choices] pick menu options in order.
## Returns the menus offered, each as one "a|b|c" string.
func _talk(file: String, choices: Array[int] = []) -> PackedStringArray:
	var dialogue: DialogueScript = DialogueScript.load_file(D + file)
	var runner := DialogueRunner.new(dialogue, GameState)
	var menus := PackedStringArray()
	var pending: Array[int] = choices.duplicate()
	runner.choices_shown.connect(func(options: PackedStringArray) -> void: menus.append("|".join(options)))
	runner.event_raised.connect(func(event_name: StringName) -> void:
		if event_name != &"open_shop":
			WorldEvents.handle(event_name))
	runner.start()
	for i: int in 50:
		if not runner.is_running():
			break
		if runner.is_waiting_for_choice():
			runner.choose(pending.pop_front() if not pending.is_empty() else 0)
		else:
			runner.advance()
	return menus


## Saves, wipes the game and loads it back, as Continue does.
func _reload(level: String) -> void:
	GameState.set_location(level, &"")
	var data: Dictionary = SaveGame.snapshot(GameState, Vector2(128, 200), Vector2.DOWN)
	var text: String = JSON.stringify(data)
	GameState.reset()
	assert_true(SaveGame.restore(GameState, JSON.parse_string(text)), "save restores")


# ---- the lawn chair summit --------------------------------------------------------

func test_any_of_the_three_men_leads_into_the_group_conversation() -> void:
	var east: Level = await _go(EAST)
	var one: Npc = east.get_node(^"World/SummitGuy1")
	var two: Npc = east.get_node(^"World/SummitGuy2")
	var three: Npc = east.get_node(^"World/SummitGuy3")
	for guy: Npc in [two, three]:
		assert_eq(guy.current_dialogue_path(), guy.dialogue_path, "alone before it starts")
	GameState.set_flag(Quests.stage_flag(SUMMIT), 1)
	for guy: Npc in [two, three]:
		assert_eq(guy.current_dialogue_path(), one.dialogue_path, "%s joins in" % guy.name)
	two.talk_to(east.player)
	assert_true(east.dialogue_box.is_open())
	for i: int in 20:
		east.dialogue_box._confirm()
	assert_eq(Quests.stage(SUMMIT), 2, "the second man advances the story")
	Quests.complete(SUMMIT)
	assert_eq(two.current_dialogue_path(), two.dialogue_path, "his own line again afterwards")


func test_two_cups_are_not_enough_and_three_are_taken_once() -> void:
	GameState.set_flag(Quests.stage_flag(SUMMIT), 2)
	GameState.inventory.add(COFFEE, 2)
	_talk("whitestone_summit.txt")
	assert_eq(Quests.stage(SUMMIT), 2)
	assert_eq(GameState.inventory.get_count(COFFEE), 2, "two cups are kept")
	GameState.inventory.add(COFFEE, 3)
	_talk("whitestone_summit.txt")
	assert_eq(Quests.stage(SUMMIT), 3)
	assert_eq(GameState.inventory.get_count(COFFEE), 2, "exactly three")
	_talk("whitestone_summit.txt")
	_talk("whitestone_summit.txt")
	assert_eq(GameState.inventory.get_count(COFFEE), 2, "never again")
	assert_eq(GameState.inventory.get_count(PACKAGE), 1)


func test_cups_already_owned_count() -> void:
	GameState.inventory.add(COFFEE, 3)
	_talk("whitestone_neighbor.txt")
	_talk("whitestone_summit.txt")
	_talk("whitestone_summit.txt")
	assert_eq(Quests.stage(SUMMIT), 3, "no trip to the deli needed")


func test_the_deli_coffee_option_opens_the_shop_with_money_enough() -> void:
	GameState.set_flag(Quests.stage_flag(SUMMIT), 2)
	assert_true(GameState.money >= COFFEE.price * WorldEvents.SUMMIT_ROUND, "three cups are affordable")
	var deli: Level = await _go(DELI)
	var counter: Npc = deli.get_node(^"World/Counter")
	counter.talk_to(deli.player)
	var box: DialogueBox = deli.dialogue_box
	for i: int in 20:
		if box.is_choosing():
			break
		box._confirm()
	assert_eq(box._options.size(), 3, "the coffee run is offered")
	box._select(1)
	for i: int in 5:
		box._confirm()
	assert_true(deli.shop_menu.is_open(), "the ordinary shop")


func test_the_summit_survives_a_reload_and_the_package_stays() -> void:
	_talk("whitestone_neighbor.txt")
	_talk("whitestone_summit.txt")
	_reload(EAST)
	assert_eq(Quests.stage(SUMMIT), 2, "picked up where it was left")
	GameState.inventory.add(COFFEE, 3)
	_talk("whitestone_summit.txt")
	_reload(EAST)
	assert_true(GameState.inventory.has(PACKAGE))
	_talk("whitestone_neighbor.txt")
	_reload(EAST)
	assert_true(Quests.is_done(SUMMIT))
	assert_true(not GameState.inventory.has(PACKAGE))
	var east: Level = await _load(EAST)
	await tree.process_frame
	assert_true((east.get_node(^"%PackageOnPorch") as CanvasItem).visible)


# ---- the communion money ------------------------------------------------------------

func test_mom_and_the_clerk_before_the_kid_change_nothing() -> void:
	_talk("whitestone_communion_mother.txt")
	var menus: PackedStringArray = _talk("whitestone_electronics_clerk.txt", [2])
	assert_eq(menus[0].split("|").size(), 2, "shop or leave, no quote yet")
	assert_eq(Quests.stage(COMMUNION), 0)
	_talk("whitestone_communion_kid.txt")
	assert_eq(Quests.stage(COMMUNION), 1, "the order still works afterwards")


func test_communion_quote_can_be_declined_and_resumes_after_a_reload() -> void:
	var money: int = GameState.money
	_talk("whitestone_communion_kid.txt")
	_talk("whitestone_communion_mother.txt")
	_talk("whitestone_electronics_clerk.txt", [2])
	assert_eq(Quests.stage(COMMUNION), 2, "walking away keeps the step")
	_reload(EAST)
	_talk("whitestone_electronics_clerk.txt", [1])
	_reload(EAST)
	assert_eq(Quests.stage(COMMUNION), 3)
	_talk("whitestone_communion_kid.txt")
	_talk("whitestone_communion_kid.txt")
	_reload(EAST)
	assert_true(Quests.is_done(COMMUNION))
	assert_eq(GameState.money, money)


# ---- the barber ----------------------------------------------------------------------

func test_continue_inside_the_barber_shop_is_the_same_visit() -> void:
	await _go(BARBER)
	_talk("whitestone_barber.txt")
	assert_eq(Quests.stage(BARBERS), 1)
	_reload(BARBER)
	await _load(BARBER)
	_talk("whitestone_barber.txt")
	assert_eq(Quests.stage(BARBERS), 1, "loading a save is not a new visit")
	await _go(BARBER, &"entrance")
	_talk("whitestone_barber.txt")
	assert_eq(Quests.stage(BARBERS), 2, "walking back in is")


func test_the_razor_is_given_once() -> void:
	for visit: int in 3:
		GameState.clear_flag(&"barber_heard_this_visit")
		_talk("whitestone_barber.txt")
	var razor: EquipmentData = load("res://data/equipment/weapons/grails/sunday_best.tres")
	assert_true(Quests.is_done(BARBERS) and GameState.party.owns(razor))
	_reload(BARBER)
	var held: int = GameState.inventory.get_count(razor)
	_talk("whitestone_barber.txt")
	GameState.clear_flag(&"barber_heard_this_visit")
	_talk("whitestone_barber.txt")
	assert_eq(GameState.inventory.get_count(razor), held)


# ---- Sergio's personal story -----------------------------------------------------------

func _train_everything() -> void:
	for tree_data: TrainingData in Progression.get_training():
		for step: int in tree_data.steps:
			GameState.progression_event(StringName("lesson_" + String(tree_data.id)))
	assert_eq(GameState.progression.neighborhoods_completed(), Progression.get_training().size())


func test_story_declined_then_finished_before_the_disciplines() -> void:
	_talk("whitestone_sergio_story.txt", [1])
	assert_true(not Quests.is_started(PERSONAL), "not now")
	_talk("whitestone_sergio_story.txt", [0])
	_reload(APARTMENT)
	assert_true(Quests.is_done(PERSONAL))
	assert_true(GameState.is_flag_set(FathersHandsMemory.STORY_FLAG), "saved")
	assert_true(not FathersHandsMemory.is_available(), "disciplines still to do")
	_train_everything()
	assert_true(FathersHandsMemory.is_available())


func test_disciplines_first_then_the_story_opens_the_kitchen_at_once() -> void:
	_train_everything()
	assert_true(not FathersHandsMemory.is_available())
	var home: Level = await _go(APARTMENT, &"from_memory")
	var spot: StoryZone = home.get_node(^"%FatherSpot")
	assert_true(not spot.enabled)
	_talk("whitestone_sergio_story.txt", [0])
	await tree.process_frame
	assert_true(spot.enabled, "without leaving the apartment")
	_reload(APARTMENT)
	assert_true(FathersHandsMemory.is_available())
