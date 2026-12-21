extends TestCase
## Task 16: the combat scene drives a Battle and reports the result.

const SCENE: PackedScene = preload("res://src/combat/combat_scene.tscn")
const SLICE: ItemData = preload("res://data/items/pizza_slice.tres")

var inventory: Inventory
var results: Array[Battle.Outcome] = []


func before_each() -> void:
	inventory = Inventory.new()
	results.clear()


func _character(health: int, stamina: int, attack: int, speed: int, special: AbilityData = null) -> CharacterData:
	var stats := StatBlock.new()
	stats.max_health = health
	stats.max_stamina = stamina
	stats.attack = attack
	stats.speed = speed
	var data := CharacterData.new()
	data.display_name = "test"
	data.base_stats = stats
	data.special = special
	return data


func _scene(player: CharacterState, enemies: Array[CharacterData]) -> CombatScene:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var combat: CombatScene = SCENE.instantiate()
	combat.turn_delay = 0.0
	combat.setup(enemies, player, inventory, rng)
	combat.finished.connect(func(outcome: Battle.Outcome) -> void: results.append(outcome))
	scratch.add_child(combat)
	return combat


func _wait_for(combat: CombatScene, wanted: CombatScene.Mode, frames: int = 60) -> bool:
	for i: int in frames:
		# No real time passes in tests: run the ATB clock to its next stop.
		combat.fast_forward()
		if combat.mode == wanted:
			return true
		await tree.process_frame
	combat.fast_forward()
	return combat.mode == wanted


func _press(action: StringName) -> void:
	Input.action_press(action)
	await tree.physics_frame
	await tree.physics_frame
	Input.action_release(action)
	await tree.physics_frame


func test_shows_commands_on_players_turn() -> void:
	var player := CharacterState.new(_character(50, 10, 10, 10, AbilityData.new()))
	var combat := _scene(player, [_character(50, 0, 1, 1)] as Array[CharacterData])
	assert_true(await _wait_for(combat, CombatScene.Mode.COMMAND), "command menu")
	assert_eq(combat.get_options(), CombatScene.COMMANDS)
	assert_eq(combat.get_options()[0], "Attack")
	combat.choose(4)
	assert_eq(combat.get_message(), "No signature moves.", "no kit: signature shows why it's unavailable")
	combat.choose(6)
	assert_eq(combat.get_message(), "Can't escape this fight.")
	assert_eq(combat.mode, CombatScene.Mode.COMMAND)


func test_attacking_to_victory_reports_result_once() -> void:
	var player := CharacterState.new(_character(50, 0, 30, 10))
	var combat := _scene(player, [_character(40, 0, 1, 1)] as Array[CharacterData])
	for i: int in 10:
		if not await _wait_for(combat, CombatScene.Mode.COMMAND, 20):
			break
		combat.choose(0)
	assert_true(await _wait_for(combat, CombatScene.Mode.ENDED), "result shown")
	assert_eq(combat.get_message(), "Victory!")
	assert_eq(results.size(), 0, "waits for confirm")
	combat.confirm()
	combat.confirm()
	assert_eq(results, [Battle.Outcome.VICTORY] as Array[Battle.Outcome])


func test_defeat_reports_result() -> void:
	var player := CharacterState.new(_character(20, 0, 1, 1))
	var combat := _scene(player, [_character(500, 0, 30, 10)] as Array[CharacterData])
	for i: int in 10:
		if combat.mode == CombatScene.Mode.COMMAND:
			combat.choose(0)
		if await _wait_for(combat, CombatScene.Mode.ENDED, 10):
			break
	assert_eq(combat.mode, CombatScene.Mode.ENDED)
	assert_eq(combat.get_message(), "Defeated...")
	assert_true(player.is_defeated(), "damage lands on the real player state")
	combat.confirm()
	assert_eq(results, [Battle.Outcome.DEFEAT] as Array[Battle.Outcome])


func test_special_without_stamina_keeps_menu() -> void:
	var special := AbilityData.new()
	special.stamina_cost = 50
	var player := CharacterState.new(_character(50, 10, 10, 10, special))
	var combat := _scene(player, [_character(50, 0, 1, 1)] as Array[CharacterData])
	await _wait_for(combat, CombatScene.Mode.COMMAND)
	combat.choose(1)
	assert_eq(combat.mode, CombatScene.Mode.SKILL)
	combat.choose(0)
	assert_eq(combat.get_message(), "Not enough SP.")
	assert_eq(combat.mode, CombatScene.Mode.SKILL)
	assert_eq(combat.battle.enemies[0].state.health, 50, "no turn taken")


func test_eating_from_item_menu() -> void:
	var player := CharacterState.new(_character(100, 10, 10, 10))
	player.take_damage(50)
	inventory.add(SLICE)
	var combat := _scene(player, [_character(50, 0, 1, 1)] as Array[CharacterData])
	await _wait_for(combat, CombatScene.Mode.COMMAND)
	combat.choose(3)
	assert_eq(combat.mode, CombatScene.Mode.ITEM)
	assert_true(combat.get_options()[0].begins_with(SLICE.display_name))
	combat.choose(0)
	assert_eq(player.health, 80)
	assert_true(not inventory.has(SLICE))
	assert_true(combat.get_message().contains("HP +30"))


func test_keyboard_picks_special() -> void:
	var special := AbilityData.new()
	special.stamina_cost = 4
	var player := CharacterState.new(_character(50, 10, 10, 10, special))
	var combat := _scene(player, [_character(200, 0, 1, 1)] as Array[CharacterData])
	await _wait_for(combat, CombatScene.Mode.COMMAND)
	await _press(&"move_down")
	await _press(&"interact")
	assert_eq(combat.mode, CombatScene.Mode.SKILL)
	await _press(&"interact")
	assert_eq(player.stamina, 6, "special used")


func test_cancel_leaves_item_menu() -> void:
	var player := CharacterState.new(_character(50, 10, 10, 10))
	var combat := _scene(player, [_character(50, 0, 1, 1)] as Array[CharacterData])
	await _wait_for(combat, CombatScene.Mode.COMMAND)
	combat.choose(3)
	assert_eq(combat.get_options()[0], "(nothing)")
	await _press(&"cancel")
	assert_eq(combat.mode, CombatScene.Mode.COMMAND)


func test_drinking_in_combat() -> void:
	var player := CharacterState.new(_character(100, 30, 10, 10))
	player.spend_stamina(20)
	inventory.add(preload("res://data/items/spark_cola.tres"))
	var combat := _scene(player, [_character(50, 0, 1, 1)] as Array[CharacterData])
	await _wait_for(combat, CombatScene.Mode.COMMAND)
	combat.choose(3)
	combat.choose(0)
	assert_eq(player.stamina, 20)
	assert_true(combat.get_message().contains("drinks"), combat.get_message())
	assert_true(combat.get_message().contains("SP +10"))


func test_turbolixr_in_combat_shows_the_cost() -> void:
	var player := CharacterState.new(_character(100, 50, 10, 10))
	player.spend_stamina(50)
	inventory.add(preload("res://data/items/turbolixr.tres"))
	var combat := _scene(player, [_character(50, 0, 1, 1)] as Array[CharacterData])
	await _wait_for(combat, CombatScene.Mode.COMMAND)
	combat.choose(3)
	combat.choose(0)
	assert_eq(player.health, 85)
	assert_true(combat.get_message().contains("SP +40, HP -15"), combat.get_message())


func test_turn_order_strip_shows_eight_upcoming_actions() -> void:
	var player_data := _character(50, 10, 10, 20)
	player_data.display_name = "Sergio"
	var enemy := _character(50, 0, 1, 10)
	enemy.display_name = "Thug"
	var combat := _scene(CharacterState.new(player_data), [enemy] as Array[CharacterData])
	assert_true(await _wait_for(combat, CombatScene.Mode.COMMAND))
	var names: PackedStringArray = combat.get_turn_order_names()
	assert_eq(names.size(), 8)
	assert_eq(names[0], "Sergio", "whoever is acting first")
	# The cursor starts on Attack: the strip previews a bare-handed (quick) attack.
	assert_eq(" ".join(names), " ".join(PackedStringArray(combat.battle.preview_turn_order(
			combat.battle.attack_recovery()).map(
			func(c: Combatant) -> String: return c.get_display_name()))), "matches the forecast")
	assert_true(names.count("Sergio") > names.count("Thug"), "twice the speed, more slots")


func test_four_party_members_and_several_enemies() -> void:
	var lead := CharacterState.new(load("res://data/characters/player.tres"))
	var allies: Array[CharacterState] = []
	for id: String in ["alex", "darius", "tina"]:
		allies.append(CharacterState.new(load("res://data/characters/%s.tres" % id)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var combat: CombatScene = SCENE.instantiate()
	combat.turn_delay = 0.0
	var foes: Array[CharacterData] = [load("res://data/enemies/dev/punk.tres"), load("res://data/enemies/dev/punk.tres"), load("res://data/enemies/dev/heavy.tres")]
	combat.setup(foes, lead, inventory, rng)
	combat.setup_party(allies, true)
	scratch.add_child(combat)
	assert_true(await _wait_for(combat, CombatScene.Mode.COMMAND))
	assert_eq(combat.battle.party.size(), 4)
	assert_eq(combat.battle.enemies.size(), 3)
	combat.choose(0)
	assert_eq(combat.mode, CombatScene.Mode.TARGET, "three enemies: pick one")
	assert_eq(combat.get_options().size(), 3)
	await _press(&"cancel")
	assert_eq(combat.mode, CombatScene.Mode.COMMAND)
	combat.choose(6)
	assert_true(await _wait_for(combat, CombatScene.Mode.ENDED))
	assert_eq(combat.get_message(), "Got away.")


func test_highlighting_previews_the_turn_order() -> void:
	var data := _character(100, 50, 10, 10)
	data.display_name = "Hero"
	var quick := AbilityData.new()
	quick.display_name = "Quick"
	quick.weight = AbilityData.Weight.QUICK
	var heavy := AbilityData.new()
	heavy.display_name = "Heavy"
	heavy.weight = AbilityData.Weight.HEAVY
	data.skills = [quick, heavy] as Array[AbilityData]
	var foe := _character(500, 0, 1, 9)
	foe.display_name = "Foe"
	var combat := _scene(CharacterState.new(data), [foe] as Array[CharacterData])
	assert_true(await _wait_for(combat, CombatScene.Mode.COMMAND))
	var plain: PackedStringArray = combat.get_turn_order_names()
	combat.choose(1)
	combat.highlight(0)
	var with_quick: PackedStringArray = combat.get_turn_order_names()
	combat.highlight(1)
	var with_heavy: PackedStringArray = combat.get_turn_order_names()
	assert_true(with_quick != with_heavy, "quick %s vs heavy %s" % [with_quick, with_heavy])
	assert_eq(with_quick.count("Hero"), plain.count("Hero") + 1 if with_quick != plain else plain.count("Hero"))
	assert_true(combat.is_previewing())
	assert_eq(combat.battle.enemies[0].state.health, 500, "highlighting takes no turn")
