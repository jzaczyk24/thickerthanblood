extends TestCase
## The development combat lab: pick party and enemies, fight, come back.

const LAB: PackedScene = preload("res://src/debug/combat_lab.tscn")


func test_pick_four_and_several_enemies_fight_and_return() -> void:
	var lab: CombatLab = LAB.instantiate()
	scratch.add_child(lab)
	lab.party_on = [true, true, true, true] as Array[bool]
	lab.enemy_counts = [0, 2, 1, 0, 1, 0, 0] as Array[int]
	var combat: CombatScene = lab.start_fight()
	assert_true(combat != null)
	combat.turn_delay = 0.0
	await tree.process_frame
	assert_eq(combat.battle.party.size(), 4)
	assert_eq(combat.battle.enemies.size(), 4)
	assert_eq(combat.battle.party[1].get_skills().size(), 10, "Alex knows his ten kit skills")
	assert_eq(combat.battle.party[0].state.data.base_stats.technique, 10, "Sergio's TEC")
	assert_true(not lab.visible)
	for enemy: Combatant in combat.battle.enemies:
		enemy.state.take_damage(enemy.state.health)
	for i: int in 120:
		if combat.mode == CombatScene.Mode.COMMAND:
			combat.choose(6)
		if combat.mode == CombatScene.Mode.ENDED:
			break
		await tree.process_frame
	assert_eq(combat.mode, CombatScene.Mode.ENDED)
	combat.confirm()
	await tree.process_frame
	assert_true(lab.visible, "back in the lab")
	assert_eq(lab.fight_seed, 2003, "next fight uses the next seed")
	lab.free()


func test_needs_an_enemy_and_a_fighter() -> void:
	var lab: CombatLab = LAB.instantiate()
	scratch.add_child(lab)
	lab.enemy_counts = [0, 0, 0, 0, 0, 0, 0] as Array[int]
	assert_eq(lab.start_fight(), null)
	lab.party_on = [false, true, false, false] as Array[bool]
	lab.activate(1)
	assert_true(lab.party_on.has(true), "can't untick the last one")
	lab.free()


func test_every_ultimate_through_the_menus() -> void:
	var lab: CombatLab = LAB.instantiate()
	scratch.add_child(lab)
	lab.party_on = [true, true, true, true] as Array[bool]
	lab.enemy_counts = [0, 0, 0, 0, 0, 0, 1] as Array[int]
	lab.meters_full = true
	var combat: CombatScene = lab.start_fight()
	combat.turn_delay = 0.0
	var used: Dictionary = {}
	for i: int in 400:
		combat.fast_forward()
		if combat.mode == CombatScene.Mode.ENDED or used.size() == 4:
			break
		if combat.mode == CombatScene.Mode.COMMAND:
			var actor: Combatant = combat.battle.get_current_actor()
			if not used.has(actor):
				assert_eq(combat.get_options()[5], actor.kit.data.ultimate_name, "Ultimate shows its name")
				used[actor] = true
				combat.choose(5)
				if combat.mode == CombatScene.Mode.TARGET:
					combat.choose(0)
			else:
				combat.choose(2)
		await tree.process_frame
	assert_eq(used.size(), 4, "all four ultimates")
	var log: PackedStringArray = combat.get_cut_in_log()
	for line: String in ["Sergio adjusts his watch.", "Alex: Yeah. Everybody.", "Darius: Oh, you motherfucker.",
			"Tina: Everybody look at me. We're going home."]:
		assert_true(log.has(line), "cut-in: %s" % line)
	lab.free()


func test_signature_menus_and_kit_settings() -> void:
	var lab: CombatLab = LAB.instantiate()
	scratch.add_child(lab)
	assert_true(lab.find_row("contact", 0) > 0, "contacts are listed")
	lab.activate(lab.find_row("contact", 1))
	assert_eq(lab.phonebook.size(), 5, "tow truck off")
	lab.activate(lab.find_row("contact", 3))
	assert_eq(lab.phonebook.size(), 6, "electronics dealer on")
	lab.activate(lab.find_row("contact", 4))
	assert_eq(lab.phonebook.size(), 6, "six at most")
	lab.activate(lab.find_row("hoods"))
	assert_eq(lab.neighborhoods, 1)
	lab.party_on = [true, false, false, false] as Array[bool]
	lab.enemy_counts = [0, 1, 0, 0, 0, 0, 0] as Array[int]
	var combat: CombatScene = lab.start_fight()
	combat.turn_delay = 0.0
	for i: int in 60:
		combat.fast_forward()  # no real time in tests: run the ATB clock
		if combat.mode == CombatScene.Mode.COMMAND and combat.battle.get_current_actor() == combat.battle.party[0]:
			break
		if combat.mode == CombatScene.Mode.COMMAND:
			combat.choose(2)
		await tree.process_frame
	assert_eq(combat.get_options()[4], "Styles")
	combat.choose(4)
	assert_eq(combat.mode, CombatScene.Mode.SIGNATURE)
	assert_eq(combat.get_options().size(), 4)
	combat.choose(1)
	assert_eq(combat.mode, CombatScene.Mode.SIGNATURE, "a free choice keeps the menu up")
	assert_true(combat.get_message().contains("Boxer"))
	assert_eq((combat.battle.party[0].kit as SergioKit).kit().neighborhoods_completed, 1, "lab settings reach the kit")
	lab.free()


func test_level_health_stamina_and_seed_rows() -> void:
	var lab: CombatLab = LAB.instantiate()
	scratch.add_child(lab)
	lab.activate(lab.find_row("level"))
	lab.activate(lab.find_row("hp"))
	lab.activate(lab.find_row("sp"))
	lab.activate(lab.find_row("seed"))
	assert_eq(lab.fight_seed, 2003)
	var combat: CombatScene = lab.start_fight()
	var sergio: CharacterState = lab.last_party.members[0]
	assert_eq(sergio.get_level(), 2)
	assert_eq(sergio.health, sergio.get_max_health() * 75 / 100)
	assert_eq(sergio.stamina, sergio.get_max_stamina() * 75 / 100)
	combat.free()
	lab.free()
