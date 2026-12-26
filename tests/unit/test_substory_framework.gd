extends TestCase
## The reusable side-story pieces (ADR 0043), driven by the development-only
## test stories in data/dev/substories/.

const ERRAND: StringName = &"dev_errand"
const SCRAP: StringName = &"dev_scrap"


func before_each() -> void:
	GameState.reset()
	Quests.include_dir(Quests.DEV_DIR)
	WorldEvents.requested_fight = null


func after_each() -> void:
	Quests.exclude_extra_dirs()
	WorldEvents.requested_fight = null
	GameState.reset()


## Plays a dev story's script, taking [param picks] at its choices, and runs
## its events. Returns the lines said.
func _talk(story: StringName, picks: Array[int] = []) -> PackedStringArray:
	var script: DialogueScript = DialogueScript.load_file("res://data/dialogue/dev/%s.txt" % story)
	assert_eq(Array(script.errors), [])
	var runner := DialogueRunner.new(script, GameState)
	var said := PackedStringArray()
	runner.event_raised.connect(func(event: StringName) -> void: WorldEvents.handle(event))
	runner.line_shown.connect(func(_speaker: String, text: String) -> void: said.append(text))
	var choices: Array[int] = picks.duplicate()
	runner.start()
	for i: int in 40:
		if not runner.is_running():
			break
		if runner.is_waiting_for_choice():
			runner.choose(choices.pop_front() if not choices.is_empty() else 0)
		else:
			runner.advance()
	return said


func test_dev_stories_are_not_part_of_the_game() -> void:
	Quests.exclude_extra_dirs()
	assert_eq(Quests.find(ERRAND), null)
	assert_eq(Quests.find(SCRAP), null)


func test_dev_story_data_is_sound() -> void:
	assert_eq(Array(Quests.data_problems()), [])


func test_an_errand_runs_stage_by_stage_with_its_item_bonus_and_meal() -> void:
	var money: int = GameState.money
	GameState.set_flag(&"dev_errand_blocked")
	_talk(ERRAND)
	assert_eq(Quests.stage(ERRAND), 0, "a prerequisite holds it back")
	GameState.clear_flag(&"dev_errand_blocked")
	_talk(ERRAND, [0])
	assert_eq(Quests.stage(ERRAND), 1)
	var coffee: ItemData = ItemCatalog.find(&"blue_paper_coffee")
	assert_true(GameState.inventory.has(coffee))
	assert_eq(Array(Quests.optional_lines(ERRAND)), ["Optional (done): Chat first."])
	# Discovery: only at its stage, and only once.
	var zone := StageZone.new()
	zone.quest_id = ERRAND
	zone.at_stage = 1
	zone.once_flag = &"dev_errand_found"
	zone.advance_to = 2
	assert_true(zone.reach())
	assert_true(not zone.reach())
	zone.free()
	assert_eq(Quests.stage(ERRAND), 2)
	GameState.player.health = 1
	_talk(ERRAND)
	assert_true(Quests.is_done(ERRAND))
	assert_true(not GameState.inventory.has(coffee), "the key item is used up")
	assert_eq(GameState.player.health, GameState.player.get_max_health(), "the meal restores")
	assert_eq(GameState.money, money + 600, "the reward and the bonus, once")
	_talk(ERRAND)
	assert_eq(GameState.money, money + 600)


func test_a_fight_story_needs_its_party_and_story_and_survives_a_save() -> void:
	_talk(SCRAP)
	assert_eq(Quests.stage(SCRAP), 0)
	GameState.join_party(&"alex")
	Quests.complete(ERRAND)
	_talk(SCRAP)
	assert_eq(Quests.stage(SCRAP), 1)
	assert_true(WorldEvents.requested_fight != null)
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)))
	data["location"]["level"] = "res://src/levels/pizzeria/pizzeria.tscn"
	GameState.reset()
	assert_true(SaveGame.restore(GameState, data))
	assert_eq(Quests.stage(SCRAP), 1, "a story half done comes back half done")
	GameState.start_encounter(WorldEvents.requested_fight, Vector2.ZERO, Vector2.DOWN)
	GameState.finish_encounter(true)
	_talk(SCRAP)
	assert_true(Quests.is_done(SCRAP))
