extends TestCase

const COUNTER: ShopData = preload("res://data/shops/marlowes_accessories.tres")
const SWING: ItemData = preload("res://data/items/swing_for_men.tres")


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	GameState.reset()


func test_returns_reveal_pairs_and_enforce_the_display_price_and_level() -> void:
	GameState.money = 5000000
	var ring: EquipmentData = EquipmentCatalog.find(&"black_diamond_ring")
	assert_true(not COUNTER.buy(ring, GameState))
	assert_true(not COUNTER.get_stock([ring], 39).has(ring))
	assert_eq(GameState.money, 5000000)
	var count: int = 13
	for level: int in [1, 8, 18, 30, 40]:
		assert_eq(COUNTER.get_stock([], level).size(), count)
		if level > 1:
			assert_eq(COUNTER.next_stock_level(level - 1), level)
		count += 2
	assert_eq(COUNTER.next_stock_level(40), 0)
	GameState.player.xp = GameState.player.curve.get_xp_for(40)
	assert_true(COUNTER.buy(ring, GameState))
	assert_eq(GameState.money, 5000000 - COUNTER.price_of(ring))
	assert_eq(GameState.inventory.get_count(ring), 1)


func test_swing_stacks_with_the_wearers_phone_only() -> void:
	var wearer: CharacterState = GameState.join_party(&"darius")
	var luck: int = wearer.get_stats().luck
	wearer.equip(EquipmentCatalog.find(&"spring_110"))
	assert_eq(wearer.get_stats().luck, luck + roundi(luck * 0.1))
	GameState.inventory.add(SWING, 2)
	assert_true(GameState.inventory.use(SWING, wearer))
	assert_true(not GameState.inventory.use(SWING, wearer))
	assert_eq(GameState.inventory.get_count(SWING), 1)
	var fight := Battle.new(wearer, [CharacterState.new(GameState.player.data)], Inventory.new(), RandomNumberGenerator.new(), [GameState.player])
	fight.start()
	var move := AbilityData.new()
	assert_eq(fight.player.gear.damage_percent(move, true), 0)
	assert_eq(fight.player.gear.support_percent(move), 30)
	move.tags.assign([&"call"])
	assert_eq(fight.player.gear.damage_percent(move, true), 30)
	move.restore_stamina = 10
	var ally: Combatant = fight.party[1]
	for actor: Combatant in fight.party:
		ally.state.stamina = 0
		var action := BattleAction.new(BattleAction.Kind.CALL, actor, ally)
		fight._support(action, actor, ally, move)
		assert_eq(ally.state.stamina, 13 if actor == fight.player else 10)


func test_scent_survives_save_and_waits_for_wearers_fight() -> void:
	GameState.set_location("res://src/levels/queens/shops/marlowes.tscn", &"entrance")
	var darius: CharacterState = GameState.join_party(&"darius")
	GameState.inventory.add(SWING, 2)
	assert_true(GameState.inventory.use(SWING, darius))
	assert_true(GameState.inventory.use(SWING, GameState.player))
	var snap := SaveGame.snapshot(GameState, Vector2(448,432), Vector2.UP)
	GameState.reset()
	assert_true(SaveGame.restore(GameState, snap))
	darius = GameState.party.members[1]
	assert_eq(GameState.player.scent, SWING)
	var fight := EncounterData.new()
	fight.solo = true
	GameState.start_encounter(fight, Vector2.ZERO, Vector2.UP)
	GameState.leave_encounter()
	assert_eq(GameState.player.scent, null)
	assert_eq(darius.scent, SWING)
	fight.solo = false
	fight.allies.assign([&"darius"])
	GameState.start_encounter(fight, Vector2.ZERO, Vector2.UP)
	GameState.finish_encounter(true)
	assert_eq(darius.scent, null)
