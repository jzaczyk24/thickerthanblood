extends TestCase
## Task 10: stats, CharacterData and CharacterState.

var state: CharacterState
var health_events: Array[int] = []
var stamina_events: Array[int] = []
var defeats: int = 0


func before_each() -> void:
	var stats := StatBlock.new()
	stats.max_health = 50
	stats.max_stamina = 20
	var data := CharacterData.new()
	data.base_stats = stats
	state = CharacterState.new(data)
	health_events.clear()
	stamina_events.clear()
	defeats = 0
	state.health_changed.connect(func(current: int, _max: int) -> void: health_events.append(current))
	state.stamina_changed.connect(func(current: int, _max: int) -> void: stamina_events.append(current))
	state.defeated.connect(func() -> void: defeats += 1)


func test_starts_full() -> void:
	assert_eq(state.health, 50)
	assert_eq(state.stamina, 20)
	assert_true(state.is_full_health() and state.is_full_stamina())


func test_damage() -> void:
	assert_eq(state.take_damage(15), 15)
	assert_eq(state.health, 35)
	assert_eq(health_events, [35] as Array[int])


func test_damage_stops_at_zero_and_defeats_once() -> void:
	assert_eq(state.take_damage(80), 50, "only what was left")
	assert_eq(state.health, 0)
	assert_true(state.is_defeated())
	state.take_damage(5)
	assert_eq(defeats, 1, "defeated once")


func test_heal_clamps_to_max() -> void:
	state.take_damage(10)
	assert_eq(state.heal(25), 10, "restored only what was missing")
	assert_eq(state.health, 50)


func test_heal_at_full_does_nothing() -> void:
	assert_eq(state.heal(10), 0)
	assert_eq(health_events.size(), 0, "no signal")


func test_cannot_heal_when_defeated() -> void:
	state.take_damage(50)
	assert_eq(state.heal(10), 0)
	assert_eq(state.health, 0)


func test_spend_stamina() -> void:
	assert_true(state.spend_stamina(8))
	assert_eq(state.stamina, 12)
	assert_eq(stamina_events, [12] as Array[int])


func test_cannot_overspend_stamina() -> void:
	assert_true(not state.spend_stamina(21), "refused")
	assert_eq(state.stamina, 20, "unchanged")
	assert_eq(stamina_events.size(), 0)


func test_restore_stamina_clamps() -> void:
	state.spend_stamina(5)
	assert_eq(state.restore_stamina(10), 5)
	assert_eq(state.stamina, 20)


func test_stat_block_sum() -> void:
	var a := StatBlock.new()
	a.attack = 3
	a.max_health = 10
	var b := StatBlock.new()
	b.attack = 2
	b.speed = 4
	var total: StatBlock = StatBlock.sum(a, b)
	assert_eq([total.max_health, total.attack, total.speed], [10, 5, 4])


func test_player_data_loads() -> void:
	var data: CharacterData = load("res://data/characters/player.tres")
	assert_true(data.base_stats.max_health > 0 and data.base_stats.max_stamina > 0, "placeholder stats set")


func test_game_state_player_starts_hurt_and_resets() -> void:
	var game := GameStateNode.new()
	scratch.add_child(game)
	assert_eq(game.player.health, GameStateNode.STARTING_HEALTH, "starts below full")
	assert_true(not game.player.is_full_health())
	game.player.heal(100)
	game.reset()
	assert_eq(game.player.health, GameStateNode.STARTING_HEALTH, "reset restores starting state")
