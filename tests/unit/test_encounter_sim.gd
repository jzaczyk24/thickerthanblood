extends TestCase
## The headless encounter laboratory (tools/sim): scenarios load, runs are
## repeatable and the records add up.

const SIM: GDScript = preload("res://tools/sim/encounter_sim.gd")
const DIR: String = "res://tools/sim/scenarios/"


func _scenario(name: String) -> Dictionary:
	return SIM.new().load_scenario(DIR + name + ".json")


func test_every_scenario_file_loads_and_plays() -> void:
	var files: PackedStringArray = DirAccess.get_files_at(DIR)
	assert_true(files.size() >= 8)
	for file: String in files:
		var scenario: Dictionary = SIM.new().load_scenario(DIR + file)
		assert_eq(scenario.get("error", ""), "", file)
		assert_eq(scenario.get("id", ""), file.trim_suffix(".json"), "id is the file name")
		for result: Dictionary in SIM.new().run(scenario, 1):
			# A script error would return an empty record.
			assert_true(result.get("outcome", "") in ["victory", "defeat"], "%s finishes: %s" % [file, result])


func test_same_seed_same_result() -> void:
	var scenario: Dictionary = _scenario("ai_tier_3")
	var first: Array[Dictionary] = SIM.new().run(scenario, 3)
	assert_true(int(first[0].get("turns", 0)) > 0, "the fight ran")
	var again: Array[Dictionary] = SIM.new().run(scenario, 3)
	assert_eq(JSON.stringify(first), JSON.stringify(again), "same seed, same fight")
	scenario["seed"] = 5000
	assert_true(JSON.stringify(SIM.new().run(scenario, 3)) != JSON.stringify(first), "another seed differs")


func test_records_add_up_and_files_are_written() -> void:
	var sim: RefCounted = SIM.new()
	var scenario: Dictionary = _scenario("pinche_gato_tough_guys_worn")
	var results: Array[Dictionary] = sim.run(scenario, 2)
	assert_eq(results.size(), 4, "two policies, two runs")
	assert_true(results.all(func(r: Dictionary) -> bool: return r.has("members")), "the fights ran")
	for result: Dictionary in results:
		var dealt: int = 0
		var needed: int = 0
		for id_: String in result["members"]:
			dealt += int(result["members"][id_]["damage_dealt"])
			needed += int(result["members"][id_]["healing_needed"])
			assert_true(int(result["members"][id_]["healing_received"]) >= 0, "all damage is accounted for")
		assert_eq(dealt, int(result["damage_dealt"]))
		assert_eq(needed, int(result["healing_needed"]))
		assert_true(float(result["clock"]) > 0.0 and int(result["turns"]) > 0 and dealt > 0)
	var out: String = "user://encounter_sim_test"
	assert_eq(sim.write(scenario, results, out), OK)
	assert_eq(FileAccess.get_file_as_string(out + "/runs.csv").strip_edges().split("\n").size(), 5)
	assert_true(FileAccess.get_file_as_string(out + "/summary.md").contains("victory"))


func test_starting_conditions_and_escape() -> void:
	var sim: RefCounted = SIM.new()
	var scenario: Dictionary = _scenario("pizzeria_street")
	scenario["allow_escape"] = true
	scenario["escape_below_percent"] = 101
	scenario["atb"] = {"mode": "wait", "starting_work": {"party": [0, 0], "enemies": [160]}}
	var result: Dictionary = sim.play(scenario, "skills", 1)
	assert_eq(result["outcome"], "escaped")
	assert_eq(int(result["enemy_turns"]), 0, "the party starts with full gauges")
	assert_almost_eq(float(result["clock"]), 0.0)


func test_bad_scenarios_are_refused() -> void:
	var sim: RefCounted = SIM.new()
	var scenario: Dictionary = _scenario("pizzeria_street")
	scenario["atb"] = {"mode": "active"}
	assert_true(sim.check(scenario).contains("wait"))
	scenario.erase("atb")
	scenario["bag"] = {"no_such_item": 1}
	assert_true(sim.check(scenario).contains("no_such_item"))
