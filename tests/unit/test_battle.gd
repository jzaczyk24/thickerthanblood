extends TestCase
## Task 15: combat rules, as scripted battles with a fixed seed.

const SLICE: ItemData = preload("res://data/items/pizza_slice.tres")
const PLAYER_DATA: CharacterData = preload("res://data/characters/player.tres")
const ENEMY_DATA: CharacterData = preload("res://data/enemies/placeholder_enemy.tres")

var inventory: Inventory
var rng: RandomNumberGenerator


func before_each() -> void:
	inventory = Inventory.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 2002


func _character(health: int, stamina: int, attack: int, defense: int, speed: int,
		special: AbilityData = null, special_chance: float = 0.0) -> CharacterState:
	var stats := StatBlock.new()
	stats.max_health = health
	stats.max_stamina = stamina
	stats.attack = attack
	stats.defense = defense
	stats.speed = speed
	var data := CharacterData.new()
	data.display_name = "test"
	data.base_stats = stats
	data.special = special
	data.special_chance = special_chance
	return CharacterState.new(data)


func _special(cost: int, power: int) -> AbilityData:
	var ability := AbilityData.new()
	ability.stamina_cost = cost
	ability.power_percent = power
	return ability


func _battle(player: CharacterState, enemies: Array[CharacterState]) -> Battle:
	var battle := Battle.new(player, enemies, inventory, rng)
	battle.start()
	return battle


## Player attacks the first enemy standing; enemies act. Returns turns taken.
func _fight(battle: Battle, max_turns: int = 200) -> int:
	var turns: int = 0
	while not battle.is_over() and turns < max_turns:
		if battle.is_player_turn():
			battle.attack(battle.get_living_enemies()[0])
		else:
			battle.run_enemy_turn()
		turns += 1
	return turns


func test_turn_order_by_speed() -> void:
	var slow := _character(50, 0, 5, 0, 3)
	var fast := _character(50, 0, 5, 0, 12)
	var player := _character(50, 0, 5, 0, 8)
	var battle := _battle(player, [slow, fast] as Array[CharacterState])
	var order: Array[Combatant] = battle.get_turn_order()
	assert_eq(order.size(), 8, "eight upcoming actions")
	assert_eq(order[0].state, fast)
	assert_eq(order[1].state, player)
	assert_eq(order[2].state, fast, "the fast one comes round again before the slow one")
	assert_true(order.slice(0, 3).all(func(c: Combatant) -> bool: return c.state != slow))
	assert_eq(battle.get_current_actor().state, fast, "fastest acts first")
	assert_true(not battle.is_player_turn())


func test_speed_tie_goes_to_player() -> void:
	var player := _character(50, 0, 5, 0, 8)
	var battle := _battle(player, [_character(50, 0, 5, 0, 8)] as Array[CharacterState])
	assert_true(battle.is_player_turn())


func test_basic_attack_damage() -> void:
	var player := _character(50, 0, 20, 0, 10)
	var enemy := _character(100, 0, 5, 10, 1)
	var battle := _battle(player, [enemy] as Array[CharacterState])
	assert_eq(Battle.base_damage(battle.player, battle.enemies[0], null), 15, "20 - 10/2")
	var action: BattleAction = battle.attack(battle.enemies[0])
	assert_eq(action.kind, BattleAction.Kind.ATTACK)
	assert_true(action.amount >= 14 and action.amount <= 16, "within 10%%: %d" % action.amount)
	assert_eq(enemy.health, 100 - action.amount)


func test_damage_is_at_least_one() -> void:
	var player := _character(50, 0, 1, 0, 10)
	var enemy := _character(100, 0, 5, 50, 1)
	var battle := _battle(player, [enemy] as Array[CharacterState])
	assert_eq(battle.attack(battle.enemies[0]).amount, 1)


func test_turn_passes_after_action() -> void:
	var player := _character(50, 0, 5, 0, 10)
	var battle := _battle(player, [_character(50, 0, 5, 0, 10)] as Array[CharacterState])
	battle.attack(battle.enemies[0])
	assert_true(not battle.is_player_turn(), "enemy's turn now")
	assert_eq(battle.attack(battle.enemies[0]), null, "can't act out of turn")
	assert_true(battle.run_enemy_turn() != null)
	assert_true(battle.is_player_turn())
	assert_eq(battle.turn_count, 3)


func test_much_faster_side_acts_several_times_in_a_row() -> void:
	var player := _character(500, 0, 1, 0, 30)
	var battle := _battle(player, [_character(500, 0, 1, 0, 9)] as Array[CharacterState])
	var streak: int = 0
	while battle.is_player_turn():
		battle.attack(battle.enemies[0])
		streak += 1
	# Bare hands recover quickly (70 work): four.
	assert_eq(streak, 4, "SPD 30 against 9, quick bare-hand basics: four actions before the enemy's first")


func test_party_of_four_takes_turns_and_loses_only_when_all_down() -> void:
	var allies: Array[CharacterState] = [_character(1, 0, 5, 0, 9), _character(1, 0, 5, 0, 8), _character(1, 0, 5, 0, 7)]
	var lead := _character(1, 0, 5, 0, 10)
	var battle := Battle.new(lead, [_character(5000, 0, 50, 0, 1)] as Array[CharacterState], inventory, rng, allies)
	battle.start()
	assert_eq(battle.party.size(), 4)
	var acted: Array[CharacterState] = []
	for i: int in 4:
		assert_true(battle.is_player_turn())
		acted.append(battle.get_current_actor().state)
		battle.attack(battle.enemies[0])
	assert_eq(acted, [lead, allies[0], allies[1], allies[2]] as Array[CharacterState], "fastest first")
	var downs: int = 0
	while not battle.is_over():
		if battle.is_player_turn():
			battle.attack(battle.enemies[0])
		else:
			battle.run_enemy_turn()
			downs += 1
			if not battle.is_over():
				assert_eq(battle.get_living_party().size(), 4 - downs, "one down per hit")
				for member: Combatant in battle.party:
					if member.is_out():
						assert_true(not battle.get_turn_order().has(member), "the fallen leave the queue")
	assert_eq(battle.outcome, Battle.Outcome.DEFEAT)
	assert_eq(downs, 4)


func test_special_spends_stamina_and_hits_harder() -> void:
	var player := _character(50, 20, 20, 0, 10, _special(8, 200))
	var enemy := _character(200, 0, 5, 0, 1)
	var battle := _battle(player, [enemy] as Array[CharacterState])
	var action: BattleAction = battle.use_special(battle.enemies[0])
	assert_eq(action.kind, BattleAction.Kind.SPECIAL)
	assert_eq(player.stamina, 12)
	assert_true(action.amount >= 36 and action.amount <= 44, "twice a 20 attack: %d" % action.amount)


func test_special_refused_without_stamina() -> void:
	var player := _character(50, 5, 20, 0, 10, _special(8, 200))
	var battle := _battle(player, [_character(200, 0, 5, 0, 1)] as Array[CharacterState])
	assert_eq(battle.use_special(battle.enemies[0]), null)
	assert_eq(player.stamina, 5, "nothing spent")
	assert_true(battle.is_player_turn(), "turn not used up")


func test_special_refused_without_ability() -> void:
	var player := _character(50, 30, 20, 0, 10)
	var battle := _battle(player, [_character(200, 0, 5, 0, 1)] as Array[CharacterState])
	assert_eq(battle.use_special(battle.enemies[0]), null)


func test_item_heals_and_uses_turn() -> void:
	var player := _character(100, 30, 5, 0, 10)
	player.take_damage(50)
	player.spend_stamina(10)
	inventory.add(SLICE)
	var battle := _battle(player, [_character(50, 0, 5, 0, 10)] as Array[CharacterState])
	var action: BattleAction = battle.use_item(SLICE)
	assert_eq(action.kind, BattleAction.Kind.ITEM)
	assert_eq(action.amount, 30)
	assert_eq(action.stamina_amount, 0, "food is for HP")
	assert_eq(player.health, 80)
	assert_true(not inventory.has(SLICE), "eaten")
	assert_true(not battle.is_player_turn())


func test_item_refused_when_useless_or_missing() -> void:
	var player := _character(100, 30, 5, 0, 10)
	var battle := _battle(player, [_character(50, 0, 5, 0, 1)] as Array[CharacterState])
	assert_eq(battle.use_item(SLICE), null, "none carried")
	inventory.add(SLICE)
	assert_eq(battle.use_item(SLICE), null, "full health and stamina")
	assert_eq(inventory.get_count(SLICE), 1, "not wasted")
	assert_true(battle.is_player_turn())


func test_item_refused_if_not_for_combat() -> void:
	var player := _character(100, 30, 5, 0, 10)
	player.take_damage(50)
	var snack: ItemData = SLICE.duplicate()
	snack.usable_in_combat = false
	inventory.add(snack)
	var battle := _battle(player, [_character(50, 0, 5, 0, 1)] as Array[CharacterState])
	assert_eq(battle.use_item(snack), null)


func test_enemy_uses_special_when_it_can() -> void:
	var player := _character(100, 0, 5, 0, 1)
	var enemy := _character(50, 10, 10, 0, 10, _special(4, 200), 1.0)
	var battle := _battle(player, [enemy] as Array[CharacterState])
	var first: BattleAction = battle.run_enemy_turn()
	assert_eq(first.kind, BattleAction.Kind.SPECIAL)
	assert_eq(first.target, battle.player)
	assert_eq(enemy.stamina, 6)
	battle.attack(battle.enemies[0])
	battle.run_enemy_turn()
	assert_eq(enemy.stamina, 2)
	battle.attack(battle.enemies[0])
	assert_eq(battle.run_enemy_turn().kind, BattleAction.Kind.ATTACK, "out of stamina")


func test_enemy_never_uses_special_at_zero_chance() -> void:
	var player := _character(500, 0, 1, 0, 1)
	var enemy := _character(500, 50, 5, 0, 10, _special(1, 200), 0.0)
	var battle := _battle(player, [enemy] as Array[CharacterState])
	for i: int in 10:
		assert_eq(battle.run_enemy_turn().kind, BattleAction.Kind.ATTACK)
		battle.attack(battle.enemies[0])


func test_scripted_victory() -> void:
	var player := _character(100, 0, 20, 5, 10)
	var enemies: Array[CharacterState] = [_character(30, 0, 5, 0, 5), _character(30, 0, 5, 0, 4)]
	var battle := _battle(player, enemies)
	var outcomes: Array[Battle.Outcome] = []
	battle.ended.connect(func(result: Battle.Outcome) -> void: outcomes.append(result))
	_fight(battle)
	assert_eq(battle.outcome, Battle.Outcome.VICTORY)
	assert_eq(outcomes, [Battle.Outcome.VICTORY] as Array[Battle.Outcome], "ended once")
	assert_true(not player.is_defeated())
	assert_eq(battle.get_current_actor(), null)
	assert_eq(battle.attack(battle.enemies[0]), null, "nothing after the end")


func test_scripted_defeat() -> void:
	var player := _character(30, 0, 1, 0, 1)
	var battle := _battle(player, [_character(500, 0, 15, 0, 10)] as Array[CharacterState])
	_fight(battle)
	assert_eq(battle.outcome, Battle.Outcome.DEFEAT)
	assert_true(player.is_defeated())
	assert_eq(battle.run_enemy_turn(), null, "nothing after the end")


func test_defeated_enemy_loses_its_turn() -> void:
	var player := _character(100, 0, 100, 0, 10)
	var enemies: Array[CharacterState] = [_character(10, 0, 5, 0, 10), _character(500, 0, 5, 0, 10)]
	var battle := _battle(player, enemies)
	battle.attack(battle.enemies[0])
	assert_eq(battle.get_current_actor(), battle.enemies[1], "the fallen one is skipped")
	assert_eq(battle.attack(battle.enemies[0]), null, "can't hit the fallen")


func test_same_seed_same_fight() -> void:
	var results: Array[int] = []
	for i: int in 2:
		rng.seed = 77
		var player := CharacterState.new(PLAYER_DATA)
		var battle := _battle(player, [CharacterState.new(ENEMY_DATA)] as Array[CharacterState])
		var turns: int = _fight(battle)
		results.append(turns * 1000 + player.health)
	assert_eq(results[0], results[1])


func test_slice_data_fight_is_winnable() -> void:
	# Starting at 60 HP like a new game, attacking every turn wins against
	# the placeholder enemy for most seeds; eating a slice makes it safer.
	var wins: int = 0
	for s: int in 20:
		rng.seed = s
		var player := CharacterState.new(PLAYER_DATA)
		player.take_damage(40)
		var battle := _battle(player, [CharacterState.new(ENEMY_DATA)] as Array[CharacterState])
		_fight(battle)
		if battle.outcome == Battle.Outcome.VICTORY:
			wins += 1
	assert_true(wins >= 10, "won %d of 20" % wins)
