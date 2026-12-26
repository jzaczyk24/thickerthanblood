extends TestCase
## Alex's Phonebook says one thing about each contact (friends-and-family
## playtest: "Ready. Needs 3 Influence (2 now)."), and an unavailable one
## can't be spent.

const SERGIO: String = "res://data/characters/player.tres"
const ALEX: String = "res://data/characters/alex.tres"


func _member(path: String) -> CharacterState:
	var data: CharacterData = (load(path) as CharacterData).duplicate() as CharacterData
	data.kit = data.kit.duplicate() as KitData
	return CharacterState.new(data)


func _battle() -> Battle:
	var foe: CharacterData = (load("res://data/enemies/placeholder_enemy.tres") as CharacterData).duplicate() as CharacterData
	foe.base_stats = StatBlock.make(5000, 10, 1, 4, 1, 1, 1)
	var allies: Array[CharacterState] = [_member(SERGIO)]
	var foes: Array[CharacterState] = [CharacterState.new(foe)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var battle := Battle.new(_member(ALEX), foes, Inventory.new(), rng, allies)
	battle.start()
	return battle


func _turn_of(battle: Battle, who: Combatant) -> bool:
	for i: int in 40:
		if battle.is_over():
			return false
		if battle.get_current_actor() == who:
			return true
		if battle.is_enemy_turn():
			battle.run_enemy_turn()
		else:
			battle.guard()
	return false


func _option(battle: Battle, influence: int, cooling: int) -> KitOption:
	var kit: AlexKit = battle.party[0].kit as AlexKit
	var contact: ContactData = kit.kit().get_equipped()[0]
	kit.influence = influence
	kit.cooldowns[contact.id] = cooling
	return battle.get_signature_options()[0]


func test_each_condition_reads_as_itself() -> void:
	var battle: Battle = _battle()
	assert_true(_turn_of(battle, battle.party[0]))
	var cost: int = (battle.party[0].kit as AlexKit).kit().get_equipped()[0].influence_cost
	var option: KitOption = _option(battle, cost, 0)
	assert_true(option.enabled and option.detail.ends_with(" Ready.") and option.why == "", option.detail + option.why)
	option = _option(battle, cost - 1, 0)
	assert_eq(option.why, "Requires %d Influence. Available %d." % [cost, cost - 1])
	option = _option(battle, cost, 2)
	assert_eq(option.why, "Available in 2 Alex turns.")
	option = _option(battle, cost - 1, 1)
	assert_eq(option.why, "Requires %d Influence. Available %d. Available in 1 Alex turn." % [cost, cost - 1])
	for blocked: Array in [[cost - 1, 0], [cost, 2], [cost - 1, 2]]:
		option = _option(battle, blocked[0], blocked[1])
		assert_true(not option.enabled and not (option.detail + option.why).contains("Ready"), option.detail + option.why)


func test_an_unavailable_contact_spends_nothing() -> void:
	var battle: Battle = _battle()
	var alex: Combatant = battle.party[0]
	assert_true(_turn_of(battle, alex))
	var kit: AlexKit = alex.kit as AlexKit
	for blocked: Array in [[0, 0], [6, 2]]:
		_option(battle, blocked[0], blocked[1])
		assert_true(battle.use_signature(0, battle.enemies[0]) == null)
		assert_eq(kit.influence, blocked[0])
		assert_true(battle.get_current_actor() == alex, "still his turn")


func test_cooldowns_count_alex_turns_only() -> void:
	var battle: Battle = _battle()
	var alex: Combatant = battle.party[0]
	var kit: AlexKit = alex.kit as AlexKit
	assert_true(_turn_of(battle, alex))
	var contact: ContactData = kit.kit().get_equipped()[0]
	kit.cooldowns[contact.id] = 3
	battle.guard()
	assert_true(_turn_of(battle, battle.party[1]))
	assert_eq(kit.get_cooldown(contact), 3, "not on his brother's turn")
	battle.guard()
	assert_true(_turn_of(battle, alex))
	assert_eq(kit.get_cooldown(contact), 2)


func test_sound_check_reaches_both_brothers() -> void:
	var battle: Battle = _battle()
	var alex: Combatant = battle.party[0]
	var kit: AlexKit = alex.kit as AlexKit
	assert_true(_turn_of(battle, alex))
	var at: int = kit.kit().get_equipped().map(func(c: ContactData) -> StringName: return c.id).find(&"sound_check")
	assert_true(at >= 0, "in the starting phonebook")
	kit.influence = 6
	var call: BattleAction = battle.use_signature(at)
	for i: int in 30:
		if call == null or call.kind != BattleAction.Kind.CHARGE or battle.party[1].has_status(&"sound_check"):
			break
		if battle.is_enemy_turn():
			battle.run_enemy_turn()
		else:
			battle.guard()
	assert_true(battle.party[0].has_status(&"sound_check"), "Alex")
	assert_true(battle.party[1].has_status(&"sound_check"), "Sergio")
