extends TestCase


func _state(id: String) -> CharacterState:
	return CharacterState.new(load("res://data/characters/%s.tres" % id))


func _battle(actor: CharacterState) -> Battle:
	var random := RandomNumberGenerator.new()
	random.seed = 2002
	var fight := Battle.new(actor, [_state("player")], Inventory.new(), random)
	fight.start()
	return fight


func test_personal_accessories_keep_their_owner_and_bonus() -> void:
	for row: Array in [
		["txtr", "player", "confusion_resist", 10],
		["digitough_watch", "player", "unarmed_damage", 10],
		["chirptec", "alex", "call_power", 15],
		["spring_110", "darius", "luck_percent", 10],
		["spring_110", "darius", "charisma", 10],
		["tec150", "tina", "triage_recharge", 10],
	]:
		var gear: EquipmentData = EquipmentCatalog.find(row[0])
		var wearer: CharacterState = _state(row[1])
		assert_true(not gear.description.is_empty())
		assert_eq(wearer.why_cannot_wear(gear), "")
		assert_true(_state("alex" if row[1] == "player" else "player").why_cannot_wear(gear) != "")
		wearer.equip(gear)
		assert_eq(wearer.get_passive_amount(row[2]), row[3], row[0])


func test_txtr_reduces_only_confusion() -> void:
	var wearer: CharacterState = _state("player")
	var fight: Battle = _battle(wearer)
	var status: StatusData = load("res://data/statuses/weapons/confused.tres")
	var before: int = fight._status_odds(fight.enemies[0], fight.player, 50, status)
	wearer.equip(EquipmentCatalog.find(&"txtr"))
	assert_eq(fight._status_odds(fight.enemies[0], fight.player, 50, status), before - 10)
	assert_eq(fight._status_odds(fight.enemies[0], fight.player, 50), before)
	assert_eq(wearer.get_passive(&"call_delay"), null)


func test_tec150_can_restore_extra_triage_without_overflow_or_recursion() -> void:
	var tina: CharacterState = _state("tina")
	var phone := EquipmentCatalog.find(&"tec150").duplicate(true) as EquipmentData
	phone.passives[0].amount = 100
	tina.equip(phone)
	var fight: Battle = _battle(tina)
	var kit := fight.player.kit as TinaKit
	kit.charges = 0
	var action := BattleAction.new(BattleAction.Kind.GUARD, fight.player, fight.player)
	kit.on_action(action)
	assert_eq(kit.charges, 2)
	kit.on_action(action)
	assert_eq(kit.charges, kit.kit().max_charges)
