extends TestCase
## Task 5: GameState, the money, story flags and location store.

var state: GameStateNode
var money_events: Array[int] = []
var flag_events: Array = []
var location_events: Array = []


func before_each() -> void:
	state = GameStateNode.new()
	scratch.add_child(state)
	money_events.clear()
	flag_events.clear()
	location_events.clear()
	state.money_changed.connect(func(cents: int) -> void: money_events.append(cents))
	state.flag_changed.connect(func(flag: StringName, value: Variant) -> void: flag_events.append([flag, value]))
	state.location_changed.connect(func(path: String, spawn: StringName) -> void: location_events.append([path, spawn]))


func test_autoload_is_registered() -> void:
	var node: Node = tree.root.get_node_or_null("GameState")
	assert_true(node is GameStateNode, "GameState autoload")


func test_starts_with_starting_money_and_nothing_else() -> void:
	assert_eq(state.money, GameStateNode.STARTING_MONEY)
	assert_eq(state.get_flags().size(), 0, "no flags")
	assert_eq(state.level_path, "")
	assert_eq(state.spawn, &"")


func test_add_money() -> void:
	state.add_money(150)
	assert_eq(state.money, GameStateNode.STARTING_MONEY + 150)
	assert_eq(money_events, [GameStateNode.STARTING_MONEY + 150] as Array[int])


func test_spend_money_when_affordable() -> void:
	assert_true(state.spend_money(250), "spent")
	assert_eq(state.money, GameStateNode.STARTING_MONEY - 250)
	assert_eq(money_events.size(), 1, "one signal")


func test_spend_exact_balance() -> void:
	assert_true(state.spend_money(state.money), "spent everything")
	assert_eq(state.money, 0)


func test_cannot_spend_more_than_balance() -> void:
	assert_true(not state.can_afford(GameStateNode.STARTING_MONEY + 1), "can't afford")
	assert_true(not state.spend_money(GameStateNode.STARTING_MONEY + 1), "refused")
	assert_eq(state.money, GameStateNode.STARTING_MONEY, "unchanged")
	assert_eq(money_events.size(), 0, "no signal")


func test_unset_flag_reads_default() -> void:
	assert_eq(state.get_flag(&"sub_test_started"), false)
	assert_eq(state.get_flag(&"sub_test_count", 0), 0)
	assert_true(not state.is_flag_set(&"sub_test_started"))


func test_set_and_read_flags() -> void:
	state.set_flag(&"sub_test_started")
	state.set_flag(&"sub_test_count", 3)
	assert_eq(state.get_flag(&"sub_test_started"), true)
	assert_eq(state.get_flag(&"sub_test_count"), 3)
	assert_true(state.is_flag_set(&"sub_test_started"))
	assert_eq(flag_events, [[&"sub_test_started", true], [&"sub_test_count", 3]])


func test_setting_same_value_does_not_signal() -> void:
	state.set_flag(&"sub_test_started")
	state.set_flag(&"sub_test_started")
	assert_eq(flag_events.size(), 1)


func test_false_and_zero_flags_are_not_set() -> void:
	state.set_flag(&"a", false)
	state.set_flag(&"b", 0)
	assert_true(not state.is_flag_set(&"a"))
	assert_true(not state.is_flag_set(&"b"))


func test_clear_flag() -> void:
	state.set_flag(&"sub_test_started")
	state.clear_flag(&"sub_test_started")
	state.clear_flag(&"never_set")
	assert_eq(state.get_flag(&"sub_test_started"), false)
	assert_eq(flag_events, [[&"sub_test_started", true], [&"sub_test_started", null]], "one clear signal")


func test_get_flags_is_a_copy() -> void:
	state.set_flag(&"a")
	var copy: Dictionary[StringName, Variant] = state.get_flags()
	copy[&"b"] = true
	assert_true(not state.is_flag_set(&"b"), "store unchanged")


func test_set_location() -> void:
	state.set_location("res://src/levels/x.tscn", &"front_door")
	assert_eq(state.level_path, "res://src/levels/x.tscn")
	assert_eq(state.spawn, &"front_door")
	assert_eq(location_events, [["res://src/levels/x.tscn", &"front_door"]])


func test_reset() -> void:
	state.spend_money(100)
	state.set_flag(&"a")
	state.set_location("res://x.tscn", &"s")
	state.reset()
	assert_eq(state.money, GameStateNode.STARTING_MONEY)
	assert_eq(state.get_flags().size(), 0)
	assert_eq(state.level_path, "")
	assert_eq(state.spawn, &"")


func test_a_flag_holding_a_word_counts_as_set() -> void:
	var state: GameStateNode = GameStateNode.new()
	state.set_flag(&"choice", "follow")
	assert_true(state.is_flag_set(&"choice"), "a string")
	state.clear_flag(&"choice")
	state.set_flag(&"choice", 0)
	assert_true(not state.is_flag_set(&"choice"), "zero")
	state.set_flag(&"choice", 2)
	assert_true(state.is_flag_set(&"choice"), "a number")
	state.free()
