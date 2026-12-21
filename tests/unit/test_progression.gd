extends TestCase
## Relationship and character progression (docs/COMBAT_DESIGN.md, "What the
## player learns over dinner", "Relationships"; ADR 0017): persistent arcs,
## reusable events, character rewards, Sergio's training, pair attacks,
## Thicker Than Blood, the relationship menu and the developer controls.

const CREW: Array[String] = ["res://data/characters/player.tres", "res://data/characters/alex.tres",
	"res://data/characters/darius.tres", "res://data/characters/tina.tres"]

var inventory: Inventory
var rng: RandomNumberGenerator


func before_each() -> void:
	inventory = Inventory.new()
	rng = RandomNumberGenerator.new()
	rng.seed = 2002
	GameState.reset()


func after_each() -> void:
	GameState.reset()


func _foe(hp: int = 2000) -> CharacterState:
	var data := CharacterData.new()
	data.display_name = "Foe"
	data.base_stats = StatBlock.make(hp, 100, 5, 0, 1, 10, 0)
	data.steal_item = load("res://data/items/candy_bar.tres")
	return CharacterState.new(data)


func _crew_battle(p: Progression, foes: int = 1) -> Battle:
	var members: Array[CharacterState] = []
	for path: String in CREW:
		members.append(CharacterState.new(load(path)))
	var enemies: Array[CharacterState] = []
	for i: int in foes:
		enemies.append(_foe())
	var allies: Array[CharacterState] = []
	allies.assign(members.slice(1))
	var battle := Battle.new(members[0], enemies, inventory, rng, allies)
	battle.progression = p
	battle.start()
	return battle


func _crew(battle: Battle, id_: StringName) -> Combatant:
	for c: Combatant in battle.party:
		if c.state.data.id == id_:
			return c
	return null


## Runs turns until [param who] acts; other party members guard.
func _until(battle: Battle, who: Combatant, limit: int = 40) -> bool:
	for i: int in limit:
		if battle.is_over():
			return false
		var now: Combatant = battle.get_current_actor()
		if now == who:
			return true
		if now.is_party():
			battle.guard()
		else:
			battle.run_enemy_turn()
	return battle.get_current_actor() == who


func _ranked(rank: int) -> Progression:
	var p := Progression.in_memory()
	for bond: BondData in Progression.get_bonds():
		p.set_rank(bond.id, rank)
	return p


# ---- data ---------------------------------------------------------------------------

func test_six_arcs_six_duos_six_trees() -> void:
	var bonds: Array[BondData] = Progression.get_bonds()
	assert_eq(bonds.size(), 6, "six pairwise arcs")
	var pairs: Array[String] = []
	var duos: Array[String] = []
	for bond: BondData in bonds:
		pairs.append("%s+%s" % [bond.first, bond.second])
		assert_true(bond.get_duo() != null, "%s has a pair attack" % bond.display_name)
		duos.append(bond.get_duo().display_name)
		for kind: String in ["meal_", "favor_", "side_story_"]:
			assert_true(Progression.find_event(StringName(kind + String(bond.id))) != null, "%s%s" % [kind, bond.id])
	for a: StringName in Progression.CREW:
		for b: StringName in Progression.CREW:
			if a != b:
				assert_true(Progression.bond_between(a, b) != null, "%s and %s have an arc" % [a, b])
	for name_: String in ["Since ’90", "Loose Wire", "Got Your Back", "Supply and Demand", "Old Friends", "Frequent Flyer"]:
		assert_true(duos.has(name_), name_)
	assert_eq(Progression.get_training().size(), 6, "six neighborhood trees")


# ---- persistence and events -------------------------------------------------------------

func test_events_advance_arcs_in_story_flags() -> void:
	var p: Progression = GameState.progression
	var notes: PackedStringArray = GameState.progression_event(&"meal_sergio_alex")
	assert_eq(p.points(&"sergio_alex"), 10)
	assert_eq(p.rank(&"sergio_alex"), 1)
	assert_eq(GameState.get_flag(&"bond_points_sergio_alex"), 10, "kept in the flags")
	assert_eq(GameState.get_flag(&"bond_rank_sergio_alex"), 1, "quests can test the rank like any flag")
	assert_true(GameState.is_flag_set(&"reward_sa_contact_boxer"), "rank 1 reward earned")
	assert_true(" ".join(notes).contains("Retired boxer"), " ".join(notes))
	GameState.progression_event(&"meal_sergio_alex")
	assert_eq(p.points(&"sergio_alex"), 20, "meals repeat")
	GameState.progression_event(&"side_story_sergio_alex")
	assert_eq(p.points(&"sergio_alex"), 60)
	assert_true(GameState.progression_event(&"side_story_sergio_alex").is_empty(), "a side story happens once")
	assert_eq(p.why_not_event(&"side_story_sergio_alex"), "Already happened.")
	GameState.reset()
	assert_eq(GameState.progression.points(&"sergio_alex"), 0, "a new game starts over")


func test_shared_fights_build_every_present_pair() -> void:
	var p := Progression.in_memory()
	var present: Array[StringName] = [&"player", &"alex", &"tina"]
	p.on_shared_fight(present)
	assert_eq(p.points(&"sergio_alex"), Progression.SHARED_FIGHT_POINTS)
	assert_eq(p.points(&"alex_tina"), Progression.SHARED_FIGHT_POINTS)
	assert_eq(p.points(&"sergio_darius"), 0, "Darius wasn't there")


func test_arc_completion_caps_points() -> void:
	var p := Progression.in_memory()
	p.add_points(&"darius_tina", 500)
	assert_true(p.is_complete(&"darius_tina"))
	assert_eq(p.points(&"darius_tina"), 100)
	assert_true(not p.all_complete())
	for bond: BondData in Progression.get_bonds():
		p.add_points(bond.id, 100)
	assert_true(p.all_complete(), "all six arcs")


# ---- character rewards ------------------------------------------------------------------------

func test_alex_network_grows_and_contacts_get_stronger() -> void:
	var p := Progression.in_memory()
	var alex: AlexKitData = (load(CREW[1]) as CharacterData).kit as AlexKitData
	var start: AlexKitData = p.prepare_kit(&"alex", alex) as AlexKitData
	assert_eq(start.contacts.size(), Progression.STARTING_CONTACTS.size(), "six answer at first")
	p.set_rank(&"sergio_alex", 3)
	p.set_rank(&"alex_darius", 3)
	var grown: AlexKitData = p.prepare_kit(&"alex", alex) as AlexKitData
	var ids: Array[StringName] = []
	for c: ContactData in grown.contacts:
		ids.append(c.id)
	assert_true(ids.has(&"still_got_it") and ids.has(&"technical_difficulties"), "more people answer")
	var site_before: int = alex.contacts.filter(func(c: ContactData) -> bool: return c.id == &"site_clearance")[0].ability.power_percent
	var site_after: int = grown.contacts.filter(func(c: ContactData) -> bool: return c.id == &"site_clearance")[0].ability.power_percent
	assert_eq(site_after, site_before * 120 / 100, "existing contacts +20%")
	assert_eq(grown.start_influence, alex.start_influence + 1, "leadership")
	assert_eq(alex.contacts.size(), 10, "the authored kit is untouched")


func test_darius_wholesale_discount_stock_and_chain() -> void:
	GameState.progression.set_rank(&"sergio_darius", 4)
	assert_eq(GameState.progression.wholesale_discount(), 10)
	var shop: ShopData = load("res://data/shops/clothing_shop.tres") if ResourceLoader.exists("res://data/shops/clothing_shop.tres") else null
	if shop == null:
		for file: String in DirAccess.get_files_at("res://data/shops/"):
			var s: ShopData = load("res://data/shops/" + file) as ShopData
			if s != null and s.stock.any(func(i: ItemData) -> bool: return i is EquipmentData):
				shop = s
	assert_true(shop != null, "an equipment shop")
	var sneakers: ItemData = load("res://data/equipment/wholesale/wholesale_sneakers.tres")
	assert_true(shop.get_stock(GameState.progression.wholesale_items()).has(sneakers), "equipment access")
	assert_eq(shop.price_for(sneakers, 10), sneakers.price * 90 / 100)
	GameState.add_money(sneakers.price)
	var before: int = GameState.money
	assert_true(shop.buy(sneakers, GameState))
	assert_eq(before - GameState.money, sneakers.price * 90 / 100, "paid the wholesale price")
	assert_true(GameState.party.owns(load("res://data/equipment/heirlooms/darius_first_chain.tres")), "Darius's First Chain")
	var darius: DariusKitData = GameState.progression.prepare_kit(&"darius", (load(CREW[2]) as CharacterData).kit) as DariusKitData
	assert_eq(darius.start_heat, 1)


func test_tina_medical_training_and_taser() -> void:
	GameState.progression.set_rank(&"sergio_tina", 4)
	var tina_data: TinaKitData = (load(CREW[3]) as CharacterData).kit as TinaKitData
	var tina: TinaKitData = GameState.progression.prepare_kit(&"tina", tina_data) as TinaKitData
	assert_eq(tina.max_charges, tina_data.max_charges + 1, "defensive coverage")
	assert_eq(tina.stabilize_heal_percent, tina_data.stabilize_heal_percent + 10, "better interventions")
	assert_eq(tina.item_bonus_percent, tina_data.item_bonus_percent + 15)
	assert_true(GameState.player.taser_trained, "Sergio learned the Taser through her arc")
	assert_true(GameState.party.owns(load("res://data/equipment/heirlooms/tinas_first_responder_badge.tres")))


func test_sergio_inherits_skills_from_the_crew() -> void:
	var p := Progression.in_memory()
	p.set_rank(&"sergio_alex", 2)
	p.set_rank(&"sergio_darius", 3)
	p.set_rank(&"sergio_tina", 2)
	var names: Array[String] = []
	for skill: AbilityData in p.learned_skills(&"player"):
		names.append(skill.display_name)
	for want: String in ["Family Business", "Five Finger Discount", "You Missed", "First Aid"]:
		assert_true(names.has(want), "learned %s" % want)
	var battle := _crew_battle(p)
	var sergio: Combatant = _crew(battle, &"player")
	assert_true(sergio.get_skills().any(func(a: AbilityData) -> bool: return a.display_name == "First Aid"),
			"usable in a fight")
	assert_true(not _crew(battle, &"tina").get_skills().filter(func(a: AbilityData) -> bool:
			return a.display_name == "Five Finger Discount").size() > 0, "only Sergio learns")


func test_neighborhood_training_in_order() -> void:
	var p := Progression.in_memory()
	p.set_training(&"flushing", 3)
	assert_eq(p.neighborhoods_completed(), 0, "Flushing counts once Whitestone is done")
	for i: int in 3:
		p.add_training(&"whitestone", 1)
	assert_true(p.is_trained(&"whitestone"))
	assert_eq(p.neighborhoods_completed(), 2)
	var kit: SergioKitData = p.prepare_kit(&"player", (load(CREW[0]) as CharacterData).kit) as SergioKitData
	assert_eq(kit.neighborhoods_completed, 2, "two Made in Queens hits")
	assert_eq(kit.style_ranks[0], 2, "Flushing bouncer: Brawler rank up")
	GameState.progression.set_training(&"whitestone", 3)
	assert_true(GameState.player.masteries.has(EquipmentData.Family.IMPROVISED), "Whitestone mechanic")


# ---- pair attacks ---------------------------------------------------------------------------

func test_pair_attacks_unlock_cost_and_once_per_fight() -> void:
	var locked := _crew_battle(_ranked(1))
	assert_true(locked.get_duo_options().is_empty(), "rank 1: no duos yet")
	var battle := _crew_battle(_ranked(2))
	var sergio: Combatant = _crew(battle, &"player")
	var alex: Combatant = _crew(battle, &"alex")
	assert_true(_until(battle, sergio))
	assert_eq(battle.get_duo_options().size(), 3, "Sergio pairs with all three")
	var foe: Combatant = battle.enemies[0]
	var before: int = foe.state.health
	var work: float = battle.timeline.get_work(alex)
	var action: BattleAction = battle.use_duo(&"sergio_alex", foe)
	assert_true(action != null)
	assert_eq(action.hits.filter(func(h: BattleAction.Hit) -> bool: return h.target == foe).size(), 2, "both strike")
	assert_true(foe.state.health < before)
	assert_true(battle.timeline.get_work(alex) > work, "partner delayed")
	assert_true(_until(battle, sergio))
	assert_eq(Duos.why_not(battle, Progression.find_bond(&"sergio_alex")), "Already used this fight.")
	_crew(battle, &"darius").incapacitated_turns = 2
	assert_eq(Duos.why_not(battle, Progression.find_bond(&"sergio_darius")), "Darius can't act.")
	battle.duos_disabled = true
	assert_true(Duos.why_not(battle, Progression.find_bond(&"sergio_tina")).begins_with("Isolated"))


func test_each_pair_attack_payoff() -> void:
	var battle := _crew_battle(_ranked(2), 2)
	var sergio: Combatant = _crew(battle, &"player")
	var darius: Combatant = _crew(battle, &"darius")
	var tina: Combatant = _crew(battle, &"tina")
	var alex: Combatant = _crew(battle, &"alex")
	var foe: Combatant = battle.enemies[0]
	assert_true(_until(battle, sergio))
	var wire: BattleAction = battle.use_duo(&"sergio_darius", foe)
	assert_true(wire.hits[0].staggered and foe.is_stunned(), "Loose Wire: stun and heavy stagger")
	assert_true(_until(battle, sergio))
	tina.state.take_damage(40)
	var back: BattleAction = battle.use_duo(&"sergio_tina", tina)
	assert_true(back.hits[0].healed > 0, "Got Your Back heals")
	assert_eq(sergio.covering, tina, "and Sergio intercepts")
	assert_true(sergio.has_status(&"knock_it_off"), "and counters")
	assert_true(_until(battle, alex))
	var loot: BattleAction = battle.use_duo(&"alex_darius", battle.enemies[1])
	assert_true(loot.hits[0].stolen != null, "Supply and Demand: loot")
	assert_true(_until(battle, alex))
	sergio.state.take_damage(30)
	var friends: BattleAction = battle.use_duo(&"alex_tina")
	assert_true(friends.hits.any(func(h: BattleAction.Hit) -> bool: return h.target == sergio and h.healed > 0),
			"Old Friends: party recovery")
	assert_true(friends.hits.any(func(h: BattleAction.Hit) -> bool: return h.target == sergio and h.work_shift < 0),
			"and initiative advance")
	assert_true(_until(battle, darius))
	var flyer: BattleAction = battle.use_duo(&"darius_tina", foe if not foe.is_out() else battle.enemies[1])
	assert_true(darius.has_status(&"golden_hour"), "Frequent Flyer: Tina's protection")
	assert_eq(flyer.cut_ins[2]["text"], "AND YET.", "the design's exchange")


# ---- Thicker Than Blood ------------------------------------------------------------------------

func test_thicker_than_blood_needs_everything_and_spends_all_four_meters() -> void:
	var partial := _crew_battle(_ranked(3))
	assert_true(_until(partial, _crew(partial, &"player")))
	assert_eq(partial.why_no_thicker_than_blood(), "Complete all six relationship arcs.")
	var battle := _crew_battle(_ranked(4))
	var sergio: Combatant = _crew(battle, &"player")
	assert_true(_until(battle, sergio))
	assert_true(battle.why_no_thicker_than_blood().ends_with("ultimate isn't ready."))
	(sergio.kit as SergioKit).marks = 4
	(_crew(battle, &"alex").kit as AlexKit).influence = 6
	(_crew(battle, &"darius").kit as DariusKit).heat = 5
	(_crew(battle, &"tina").kit as TinaKit).golden = 5
	_crew(battle, &"tina").state.take_damage(50)
	assert_eq(battle.why_no_thicker_than_blood(), "")
	var foe: Combatant = battle.enemies[0]
	var before: int = foe.state.health
	var action: BattleAction = battle.use_thicker_than_blood(foe)
	assert_eq(action.title, "Thicker Than Blood")
	assert_eq(action.cut_ins.size(), 4, "Alex, Tina, Darius, Sergio")
	assert_true(before - foe.state.health >= 150, "overwhelming damage (%d)" % (before - foe.state.health))
	var tina: Combatant = _crew(battle, &"tina")
	assert_eq(tina.state.health, tina.state.get_max_health(), "party recovery")
	for c: Combatant in battle.party:
		assert_true(not c.kit.ultimate_ready(), "%s's meter spent" % c.get_display_name())


# ---- menu and dev controls -----------------------------------------------------------------------

func test_relationship_menu_shows_progress_and_benefits() -> void:
	var p := Progression.in_memory()
	p.set_rank(&"sergio_alex", 2)
	var menu := RelationshipMenu.new()
	menu.progression = p
	scratch.add_child(menu)
	menu.open()
	assert_eq(menu.get_options().size(), 9, "six arcs, training, Thicker Than Blood, close")
	assert_true(menu.get_options()[0].contains("rank 2/4"), menu.get_options()[0])
	var footer: String = menu.describe(0)
	assert_true(footer.contains("[x] R2 Pair attack: Since ’90"), footer)
	assert_true(footer.contains("[ ] R3"), footer)
	assert_true(menu.describe(7).contains("Arcs complete: 0/6"))
	menu._on_pick(6)
	assert_eq(menu.mode, RelationshipMenu.Mode.TRAINING)
	assert_eq(menu.get_options().size(), 7, "six trees and back")
	assert_true(menu.describe(0).contains("Whitestone mechanic"))


func test_item_menu_opens_relationships() -> void:
	var menu := ItemMenu.new()
	scratch.add_child(menu)
	menu.open()
	var row: int = Array(menu.get_options()).find("Relationships...")
	assert_true(row >= 0, "a Relationships row")
	menu._on_pick(row)
	assert_true(menu.relationships != null and menu.relationships.is_open(), "relationship menu open")


func test_developer_controls_reach_every_tier() -> void:
	for bond: BondData in Progression.get_bonds():
		for r: int in range(bond.max_rank() + 1):
			assert_true(DevUnlocks.set_bond_rank(bond.id, r))
			assert_eq(GameState.progression.rank(bond.id), r, "%s rank %d" % [bond.id, r])
			for reward: RewardData in bond.rewards:
				assert_eq(GameState.progression.has_reward(reward), reward.rank <= r, "%s at rank %d" % [reward.id, r])
	assert_true(DevUnlocks.set_all_progression(true))
	assert_true(GameState.progression.all_complete())
	assert_eq(GameState.progression.neighborhoods_completed(), 6)
	assert_true(DevUnlocks.set_all_progression(false))
	assert_eq(GameState.progression.neighborhoods_completed(), 0)
	assert_true(not DevUnlocks.trigger_event(&"favor_darius_tina").is_empty())
	assert_eq(GameState.progression.points(&"darius_tina"), 20)
