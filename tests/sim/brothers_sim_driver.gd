extends RefCounted
## Runs and prints the comparison for brothers_sim.gd.

const SEEDS: int = 400
const FIGHTS: Array[String] = ["pizzeria_street", "pinche_gato_tough_guys"]


func run() -> void:
	print("fight | party | play | start HP | wins/%d | Sergio HP left (wins) | Alex HP left (wins) | wins with someone down | party turns | enemy turns" % SEEDS)
	for fight: String in FIGHTS:
		for skills: bool in [false, true]:
			for start: int in [100, 60, 30]:
				for duo: bool in [false, true]:
					_row(fight, duo, skills, start)


func _row(fight: String, duo: bool, skills: bool, start: int) -> void:
	var data: EncounterData = load("res://data/encounters/%s.tres" % fight)
	var wins: int = 0
	var left: Array[int] = [0, 0]
	var downs: int = 0
	var turns: Array[int] = [0, 0]
	for s: int in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var party: Array[CharacterState] = [_fighter("player", start)]
		if duo:
			party.append(_fighter("alex", start))
		var foes: Array[CharacterState] = []
		for foe: CharacterData in data.enemies:
			foes.append(CharacterState.new(foe))
		var battle := Battle.new(party[0], foes, Inventory.new(), rng, party.slice(1))
		battle.start()
		battle.firearms.escalation_bias = data.escalation
		for turn: int in 400:
			if battle.is_over():
				break
			if battle.is_player_turn():
				turns[0] += 1
				_act(battle, skills)
			else:
				turns[1] += 1
				battle.run_enemy_turn()
		if battle.outcome == Battle.Outcome.VICTORY:
			wins += 1
			for i: int in party.size():
				left[i] += party[i].health
			downs += 1 if party.any(func(m: CharacterState) -> bool: return m.is_defeated()) else 0
	print("%s | %s | %s | %d | %d | %.0f | %s | %d | %.1f | %.1f" % [fight, "both" if duo else "Sergio",
			"skills" if skills else "attack", start, wins, float(left[0]) / maxi(wins, 1),
			"%.0f" % (float(left[1]) / maxi(wins, 1)) if duo else "-", downs,
			float(turns[0]) / SEEDS, float(turns[1]) / SEEDS])


func _fighter(id: String, health: int) -> CharacterState:
	var state := CharacterState.new(load("res://data/characters/%s.tres" % id) as CharacterData)
	state.health = health
	return state


func _act(battle: Battle, skills: bool) -> void:
	var target: Combatant = battle.get_living_enemies()[0]
	var best: AbilityData = null
	if skills:
		for skill: AbilityData in battle.get_current_actor().get_skills():
			if skill.power_percent > 0 and battle.why_not(skill) == "" and battle.get_targets(skill).has(target) \
					and (best == null or skill.power_percent * skill.hits > best.power_percent * best.hits):
				best = skill
	if best == null or battle.use_skill(best, target) == null:
		battle.attack(target)
