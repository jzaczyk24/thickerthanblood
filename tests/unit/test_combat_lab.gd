extends TestCase
## The development combat lab: pick party and enemies, fight, come back.

const LAB: PackedScene = preload("res://src/debug/combat_lab.tscn")


func test_pick_four_and_several_enemies_fight_and_return() -> void:
	var lab: CombatLab = LAB.instantiate()
	scratch.add_child(lab)
	lab.party_on = [true, true, true, true] as Array[bool]
	lab.enemy_counts = [0, 2, 1, 0, 1] as Array[int]
	var combat: CombatScene = lab.start_fight()
	assert_true(combat != null)
	combat.turn_delay = 0.0
	await tree.process_frame
	assert_eq(combat.battle.party.size(), 4)
	assert_eq(combat.battle.enemies.size(), 4)
	assert_true(combat.battle.party[1].get_skills().size() >= 10, "everyone knows the lab skills")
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
	lab.enemy_counts = [0, 0, 0, 0, 0] as Array[int]
	assert_eq(lab.start_fight(), null)
	lab.party_on = [false, true, false, false] as Array[bool]
	lab.activate(1)
	assert_true(lab.party_on.has(true), "can't untick the last one")
	lab.free()
