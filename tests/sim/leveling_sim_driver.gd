extends RefCounted
## Prints the tables for leveling_sim.gd, as Markdown.

const LEVELS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 20, 30, 40, 50]
const CREW: Array[StringName] = [&"player", &"alex", &"tina", &"darius"]
const FOE: String = "res://data/enemies/tough_guy_a.tres"
const FIGHTS: Array[String] = ["pizzeria_street", "pinche_gato_tough_guys"]
const SEEDS: int = 400
## Clock time to count turns over.
const CLOCK: float = 100000.0


func run() -> void:
	_curve()
	_growth()
	_combat()
	_fights()


func _fighter(id: StringName, level: int) -> CharacterState:
	var state := CharacterState.new(load("res://data/characters/%s.tres" % id) as CharacterData)
	state.gain_xp(state.curve.get_xp_for(level))
	return state


func _curve() -> void:
	var curve: LevelCurve = LevelCurve.get_default()
	print("\n| Level | Total XP | To next |\n|---|---|---|")
	for level: int in LEVELS:
		var xp: int = curve.get_xp_for(level)
		print("| %d | %d | %d |" % [level, xp, curve.get_xp_to_next(xp)])


func _growth() -> void:
	print("\n| Level | Sergio | Alex | Tina | Darius |\n|---|---|---|---|---|")
	for level: int in LEVELS:
		var cells := PackedStringArray()
		for id: StringName in CREW:
			var stats: StatBlock = _fighter(id, level).get_stats()
			var values := PackedStringArray()
			for pair: Array in StatBlock.LABELS:
				values.append(str(stats.get(pair[1])))
			cells.append("/".join(values))
		print("| %d | %s |" % [level, " | ".join(cells)])


## Basic attack damage (before variance) on the driveway's first tough guy,
## his on them, and turns per ten of Sergio's at level 1.
func _combat() -> void:
	print("\n| Level | Who | Deals | Takes | Hits to fall | Turns per 10 of level 1 Sergio's |\n|---|---|---|---|---|---|")
	var foe := Combatant.new(CharacterState.new(load(FOE) as CharacterData), Combatant.Side.ENEMY)
	var yard: float = _turns([_fighter(&"player", 1)])[0]
	for level: int in [1, 2, 5, 10, 20, 50] as Array[int]:
		var crew: Array[CharacterState] = []
		for id: StringName in CREW:
			crew.append(_fighter(id, level))
		var turns: Array[int] = _turns(crew)
		for i: int in crew.size():
			var who := Combatant.new(crew[i], Combatant.Side.PLAYER)
			var taken: int = Battle.base_damage(foe, who, null)
			print("| %d | %s | %d | %d | %d | %.1f |" % [level, who.get_display_name(), Battle.base_damage(who, foe, null),
					taken, ceili(float(crew[i].get_max_health()) / taken), 10.0 * turns[i] / yard])


## Turns each of [param crew] gets on the real scheduler, everyone acting as
## soon as they can.
func _turns(crew: Array[CharacterState]) -> Array[int]:
	var timeline := TurnTimeline.new(func(who: CharacterState) -> float: return who.get_stats().speed)
	var out: Array[int] = []
	for member: CharacterState in crew:
		timeline.add(member)
		out.append(0)
	while timeline.get_clock() < CLOCK:
		var next: CharacterState = timeline.next() as CharacterState
		out[crew.find(next)] += 1
		timeline.finish_turn(next)
	return out


func _fights() -> void:
	print("\n| Fight, basic attacks only | Level | Wins of %d | Party turns | Enemy turns | HP lost |\n|---|---|---|---|---|---|" % SEEDS)
	for path: String in FIGHTS:
		var fight: EncounterData = load("res://data/encounters/%s.tres" % path)
		for level: int in [1, 2] as Array[int]:
			var wins: int = 0
			var turns: Array[int] = [0, 0]
			var lost: int = 0
			for s: int in SEEDS:
				var party: Array[CharacterState] = [_fighter(&"player", level), _fighter(&"alex", level)]
				var foes: Array[CharacterState] = []
				for foe: CharacterData in fight.enemies:
					foes.append(CharacterState.new(foe))
				var rng := RandomNumberGenerator.new()
				rng.seed = s
				var battle := Battle.new(party[0], foes, Inventory.new(), rng, party.slice(1))
				battle.start()
				battle.firearms.escalation_bias = fight.escalation
				for turn: int in 400:
					if battle.is_over():
						break
					if battle.is_player_turn():
						turns[0] += 1
						battle.attack(battle.get_living_enemies()[0])
					else:
						turns[1] += 1
						battle.run_enemy_turn()
				wins += 1 if battle.outcome == Battle.Outcome.VICTORY else 0
				for member: CharacterState in party:
					lost += member.get_max_health() - member.health
			print("| %s | %d | %d | %.1f | %.1f | %.0f |" % [path, level, wins, float(turns[0]) / SEEDS,
					float(turns[1]) / SEEDS, float(lost) / SEEDS])
