extends RefCounted
## Development-only encounter laboratory: plays a JSON scenario
## (tools/sim/scenarios/) many times through the real [Battle] rules, headless,
## and writes what happened. Report-only: it changes no rule, number or save.
##
## A "chain" scenario plays several fights with one party and bag.
## Wait mode with instant decisions (ADR 0037), so battle speed and Active mode
## don't exist here; duration is the battle clock and the turn count. Run i
## uses seed + i and a fresh party and bag, so a scenario repeats exactly.
## See docs/COMBAT_LAB_REPORT.md for the scenario format.

const BROTHERS: String = "res://tests/sim/brothers_sim_driver.gd"
const CHARACTER: String = "res://data/characters/%s.tres"
const ITEM: String = "res://data/items/%s.tres"
const PLAYER_POLICY: String = "res://tools/sim/player_policy.gd"
const POLICIES: PackedStringArray = ["player", "skilled", "masher", "cautious_newcomer", "attack", "skills", "careful",
		"gantry:basic", "gantry:competent"]
## The policies player_policy.gd plays.
const HUMANS: PackedStringArray = ["player", "skilled", "masher", "cautious_newcomer"]
const KEYS: PackedStringArray = ["id", "description", "encounter", "enemies", "party", "bag", "atb",
		"seed", "runs", "policies", "max_turns", "progression", "escalation", "allow_escape",
		"escape_below_percent", "chain", "enemy_mind"]
const STEP_KEYS: PackedStringArray = ["encounter", "meal_after"]
const MEMBER_KEYS: PackedStringArray = ["character", "level", "hp_percent", "sp_percent", "equipment",
		"loadout", "taser_trained"]
const MIND_KEYS: PackedStringArray = ["tier", "special_chance"]
const MEMBER_STATS: PackedStringArray = ["actions", "damage_dealt", "damage_taken", "healing_done",
		"healing_received", "sp_spent", "knockouts", "hp_start", "sp_start", "hp_end", "sp_end", "hp_min", "healing_needed"]
const TOTALS: PackedStringArray = ["clock", "turns", "party_turns", "enemy_turns", "damage_dealt",
		"damage_taken", "sp_spent", "healing_done", "healing_received", "items_used", "healing_needed", "knockouts",
		"party_hp_min", "telegraphs", "telegraphs_landed", "telegraphs_answerable", "telegraphs_guarded",
		"telegraph_damage"]
## Measured at the end or as a lowest point: a chain doesn't add these up.
const LOWEST: PackedStringArray = ["hp_min", "party_hp_min"]
const LAST: PackedStringArray = ["hp_end", "sp_end", "healing_needed"]

var _brothers: RefCounted = (load(BROTHERS) as GDScript).new()
## Set by a signal during the current command: the policy did something.
var _moved: bool = false
var _record: Dictionary
var _ids: Dictionary = {}
var _human: RefCounted
## Enemy -> its announced move: {"on": Combatant or null, "move": AbilityData,
## "answered": bool}.
var _announced: Dictionary = {}
## HP of the members who sit this fight out.
var _resting_hp: int = 0


## The scenario in [param path], checked. {"error": why} if it can't be run.
func load_scenario(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"error": "no scenario file %s" % path}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return {"error": "%s is not a JSON object" % path}
	var scenario: Dictionary = parsed
	var why: String = check(scenario)
	return {"error": "%s: %s" % [path, why]} if why != "" else scenario


## "" if [param scenario] can be run, else what is wrong with it.
func check(scenario: Dictionary) -> String:
	for key: String in scenario:
		if not KEYS.has(key):
			return "unknown key '%s'" % key
	if not scenario.has("id") or (scenario.get("party", []) as Array).is_empty():
		return "needs an id and a party"
	if int(scenario.has("encounter")) + int(scenario.has("enemies")) + int(scenario.has("chain")) != 1:
		return "needs exactly one of 'encounter', 'enemies' or 'chain'"
	if (scenario["party"] as Array).size() > Battle.MAX_PARTY:
		return "at most %d in the party" % Battle.MAX_PARTY
	var paths: Array = [scenario["encounter"]] if scenario.has("encounter") else scenario.get("enemies", []).duplicate()
	for step: Dictionary in scenario.get("chain", []):
		for key: String in step:
			if not STEP_KEYS.has(key):
				return "unknown chain key '%s'" % key
		paths.append(step.get("encounter", ""))
	for member: Dictionary in scenario["party"]:
		for key: String in member:
			if not MEMBER_KEYS.has(key):
				return "unknown party key '%s'" % key
		paths.append(CHARACTER % member.get("character", ""))
		paths.append_array(member.get("equipment", []))
		if member.has("loadout"):
			paths.append(member["loadout"])
	for item: String in scenario.get("bag", {}):
		paths.append(ITEM % item)
	for path: String in paths:
		if not ResourceLoader.exists(path):
			return "no such resource '%s'" % path
	for policy: String in scenario.get("policies", ["skills"]):
		if not POLICIES.has(policy):
			return "unknown policy '%s'" % policy
	var atb: Dictionary = scenario.get("atb", {})
	for key: String in atb:
		if key not in ["mode", "starting_work"]:
			return "unknown atb key '%s' (battle speed is pacing only and has no headless meaning)" % key
	if atb.get("mode", "wait") != "wait":
		return "only atb mode 'wait' can run headless"
	var mind: Dictionary = scenario.get("enemy_mind", {})
	for key: String in mind:
		if not MIND_KEYS.has(key):
			return "unknown enemy_mind key '%s'" % key
	if not mind.is_empty() and (int(mind.get("tier", 0)) < 1 or int(mind.get("tier", 0)) > 6):
		return "enemy_mind needs a tier from 1 to 6"
	if not ["new_game", "none"].has(scenario.get("progression", "new_game")):
		return "progression is 'new_game' or 'none'"
	return ""


## Every run of every policy, in order. [param runs] overrides the scenario's.
func run(scenario: Dictionary, runs: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var count: int = runs if runs > 0 else int(scenario.get("runs", 200))
	for policy: String in scenario.get("policies", ["skills"]):
		for i: int in count:
			var fight_seed: int = int(scenario.get("seed", 1000)) + i
			if scenario.has("chain"):
				out.append_array(play_chain(scenario, policy, fight_seed, i))
			else:
				out.append(play(scenario, policy, fight_seed, i))
	return out


## The scenario's fights in order with one party and bag: HP, SP, XP and items
## carry over, paid as GameState.finish_encounter pays them. Nothing is
## restored unless a step says "meal_after" (Mrs. Russo's lunch). One record
## per fight; a defeat ends the chain.
func play_chain(scenario: Dictionary, policy: String, fight_seed: int, index: int = 0) -> Array[Dictionary]:
	var kit: Dictionary = _outfit(scenario)
	var out: Array[Dictionary] = []
	var steps: Array = scenario["chain"]
	for n: int in steps.size():
		var step: Dictionary = steps[n]
		var fight: EncounterData = load(step["encounter"]) as EncounterData
		var foes: Array[CharacterData] = []
		foes.assign(fight.enemies)
		var fighters: Array[CharacterState] = _fighters(fight, kit["members"])
		var record: Dictionary = _fight(scenario, policy, fight_seed + n * 10000, index, fight, foes, kit, fighters)
		record["fight"] = n + 1
		record["encounter"] = String(fight.id)
		out.append(record)
		if record["outcome"] != "victory":
			break
		_pay(fight, kit, fighters)
		if bool(step.get("meal_after", false)):
			# WorldEvents.share_meal(), which works on GameState's party.
			for member: CharacterState in kit["members"]:
				member.heal(member.get_max_health())
				member.restore_stamina(member.get_max_stamina())
		record["level_after"] = (kit["members"] as Array[CharacterState])[0].get_level()
	return out


## Who fights in a chain's [param fight], as GameState.get_encounter_fighters
## has it: only the first member in a solo fight, else the allies it names. A
## development encounter names nobody: everyone fights.
func _fighters(fight: EncounterData, members: Array[CharacterState]) -> Array[CharacterState]:
	if not fight.solo and fight.allies.is_empty():
		return members
	var out: Array[CharacterState] = [members[0]]
	for member: CharacterState in members.slice(1):
		if not fight.solo and fight.allies.has(member.data.id):
			out.append(member)
	return out


## The party and bag a scenario starts with.
func _outfit(scenario: Dictionary) -> Dictionary:
	var bag := Inventory.new()
	var stock: Dictionary = scenario.get("bag", {})
	for item: String in stock:
		bag.add(load(ITEM % item) as ItemData, int(stock[item]))
	var group := Party.new(bag)
	var members: Array[CharacterState] = []
	for spec: Dictionary in scenario["party"]:
		members.append(_member(group, spec))
	var store: Dictionary = {}
	return {"bag": bag, "group": group, "members": members,
			"progression": Progression.in_memory(store)}


## What a won fight pays, in GameState.finish_encounter's order: XP (level-ups
## raise current HP/SP by the gain), reward items and drops, the fallen back on
## their feet at 1 HP, bond points.
func _pay(fight: EncounterData, kit: Dictionary, members: Array[CharacterState]) -> void:
	for member: CharacterState in members:
		member.gain_xp(fight.xp_reward)
	var items: Array[ItemData] = fight.reward_items.duplicate()
	for foe: CharacterData in fight.enemies:
		items.append_array(foe.drops)
	for item: ItemData in items:
		(kit["group"] as Party).acquire(item)
	var ids: Array[StringName] = []
	for member: CharacterState in members:
		if member.is_defeated():
			member.revive(1)
		ids.append(member.data.id)
	(kit["progression"] as Progression).on_shared_fight(ids)


## One fight.
func play(scenario: Dictionary, policy: String, fight_seed: int, index: int = 0) -> Dictionary:
	var fight: EncounterData = load(scenario["encounter"]) as EncounterData if scenario.has("encounter") else null
	var foes: Array[CharacterData] = []
	if fight != null:
		foes.assign(fight.enemies)
	else:
		for path: String in scenario["enemies"]:
			foes.append(load(path) as CharacterData)
	var kit: Dictionary = _outfit(scenario)
	return _fight(scenario, policy, fight_seed, index, fight, foes, kit, kit["members"])


## The same enemy with another mind: a copy whose tier (and, for tier I, which
## has no other way to pick a skill, skill chance) is the scenario's. Stats,
## moves, job and traits stay.
func _with_mind(data: CharacterData, mind: Dictionary) -> CharacterData:
	if mind.is_empty():
		return data
	var copy: CharacterData = data.duplicate() as CharacterData
	copy.intelligence_tier = int(mind["tier"])
	copy.special_chance = float(mind.get("special_chance", data.special_chance))
	return copy


func _fight(scenario: Dictionary, policy: String, fight_seed: int, index: int, fight: EncounterData,
		foes: Array[CharacterData], kit: Dictionary, members: Array[CharacterState]) -> Dictionary:
	var bag: Inventory = kit["bag"]
	var enemy_states: Array[CharacterState] = []
	for data: CharacterData in foes:
		enemy_states.append(CharacterState.new(_with_mind(data, scenario.get("enemy_mind", {}))))
	var rng := RandomNumberGenerator.new()
	rng.seed = fight_seed
	var allies: Array[CharacterState] = []
	allies.assign(members.slice(1))
	var battle := Battle.new(members[0], enemy_states, bag, rng, allies)
	battle.can_escape = bool(scenario.get("allow_escape", false))
	if fight != null:
		battle.terms_possible = fight.terms_possible
		battle.items_allowed = not fight.no_items
	if scenario.get("progression", "new_game") == "new_game":
		battle.progression = kit["progression"]

	_record = {"scenario": scenario["id"], "policy": policy, "run": index, "seed": fight_seed,
			"outcome": "", "clock": 0.0, "turns": 0, "party_turns": 0, "enemy_turns": 0,
			"damage_dealt": 0, "damage_taken": 0, "sp_spent": 0, "healing_done": 0,
			"healing_received": 0, "items_used": 0,
			"healing_needed": 0, "knockouts": 0, "party_hp_min": 0, "telegraphs": 0,
			"telegraphs_landed": 0, "telegraphs_answerable": 0, "telegraphs_guarded": 0,
			"telegraph_damage": 0, "members": {}}
	_ids = {}
	_announced = {}
	_resting_hp = 0
	_human = null
	if HUMANS.has(policy):
		_human = (load(PLAYER_POLICY) as GDScript).new()
		_human.call(&"setup", policy, fight_seed)
		battle.action_resolved.connect(_human.observe)
	var stock: Dictionary = {}
	for item: ItemData in bag.get_items():
		stock[item] = bag.get_count(item)
	battle.action_resolved.connect(_saw)
	battle.charge_changed.connect(func(_actor: Combatant) -> void: _moved = true)

	var gauges: Dictionary = (scenario.get("atb", {}) as Dictionary).get("starting_work", {})
	# To set starting gauges the clock must not move inside start().
	battle.realtime = not gauges.is_empty()
	var start_hp: Array[int] = []
	for state: CharacterState in members:
		start_hp.append(state.health)
	battle.start()
	for who: Combatant in battle.party:
		var id_: String = String(who.state.data.id)
		_ids[who] = id_
		var row: Dictionary = {}
		for key: String in MEMBER_STATS:
			row[key] = 0
		row["hp_start"] = who.state.health
		row["sp_start"] = who.state.stamina
		row["hp_min"] = who.state.health
		_record["party_hp_min"] = int(_record["party_hp_min"]) + who.state.health
		(_record["members"] as Dictionary)[id_] = row
	# Whoever sits this one out keeps what they have.
	for state: CharacterState in kit["members"]:
		if not members.has(state):
			(_record["members"] as Dictionary)[String(state.data.id)] = _resting(state)
			_record["party_hp_min"] = int(_record["party_hp_min"]) + state.health
			_resting_hp += state.health
	battle.firearms.escalation_bias = int(scenario.get("escalation", fight.escalation if fight != null else 0))
	if not gauges.is_empty():
		_set_gauges(battle, battle.party, gauges.get("party", []))
		_set_gauges(battle, battle.enemies, gauges.get("enemies", []))
		battle.realtime = false
		battle.advance(INF)

	var chooser: GantryPolicy = null
	if policy.begins_with("gantry:"):
		chooser = GantryPolicy.named(policy.get_slice(":", 1))
	elif policy == "careful":
		chooser = GantryPolicy.named("competent")
	var limit: int = int(scenario.get("max_turns", 600))
	var escape_below: int = int(scenario.get("escape_below_percent", 0))
	while not battle.is_over() and battle.turn_count < limit:
		if not battle.is_player_turn():
			_record["enemy_turns"] = int(_record["enemy_turns"]) + 1
			battle.run_enemy_turn()
			continue
		_record["party_turns"] = int(_record["party_turns"]) + 1
		if escape_below > 0 and _party_percent(battle) < escape_below and battle.escape() != null:
			continue
		var actor: Combatant = battle.get_current_actor()
		var turn: int = battle.turn_count
		for told: Dictionary in _announced.values():
			if told["on"] == null or told["on"] == actor:
				told["answered"] = true
		_moved = false
		_act(battle, policy, chooser)
		# A refused command would leave the same turn open for ever.
		if not _moved and battle.is_player_turn() and battle.get_current_actor() == actor \
				and battle.turn_count == turn:
			battle.guard()

	_record["clock"] = snappedf(battle.timeline.get_clock(), 0.01)
	_record["turns"] = battle.turn_count
	_record["outcome"] = ["timeout", "victory", "defeat", "escaped"][battle.outcome]
	for who: Combatant in battle.party:
		var row: Dictionary = (_record["members"] as Dictionary)[_ids[who]]
		row["hp_end"] = who.state.health
		row["sp_end"] = who.state.stamina
		row["healing_needed"] = who.state.get_max_health() - who.state.health
		# Worked out from HP, as a check on "healing_done" (from reports).
		row["healing_received"] = who.state.health - start_hp[battle.party.find(who)] + int(row["damage_taken"])
		_record["healing_received"] = int(_record["healing_received"]) + int(row["healing_received"])
		_record["healing_needed"] = int(_record["healing_needed"]) + int(row["healing_needed"])
	for item: ItemData in stock:
		_record["items_used"] = int(_record["items_used"]) + int(stock[item]) - bag.get_count(item)
	battle.action_resolved.disconnect(_saw)
	if _human != null:
		battle.action_resolved.disconnect(_human.observe)
	return _record


func _resting(state: CharacterState) -> Dictionary:
	var row: Dictionary = {}
	for key: String in MEMBER_STATS:
		row[key] = 0
	for key: String in ["hp_start", "hp_end", "hp_min"]:
		row[key] = state.health
	for key: String in ["sp_start", "sp_end"]:
		row[key] = state.stamina
	row["healing_needed"] = state.get_max_health() - state.health
	return row


func _member(group: Party, spec: Dictionary) -> CharacterState:
	var state := CharacterState.new(load(CHARACTER % spec["character"]) as CharacterData)
	state.gain_xp(state.curve.get_xp_for(int(spec.get("level", 1))))
	state.taser_trained = bool(spec.get("taser_trained", false))
	group.add_member(state)
	if spec.has("loadout"):
		group.apply_loadout(state, load(spec["loadout"]) as LoadoutData)
	for path: String in spec.get("equipment", []):
		var piece: EquipmentData = load(path) as EquipmentData
		group.acquire(piece)
		if not group.equip(state, piece):
			push_error("%s can't equip %s" % [spec["character"], path])
	var rules: FirearmRules = FirearmRules.get_rules()
	state.loaded_rounds = rules.capacity
	state.taser_cartridges = rules.taser_capacity
	state.health = maxi(state.get_max_health() * int(spec.get("hp_percent", 100)) / 100, 1)
	state.stamina = state.get_max_stamina() * int(spec.get("sp_percent", 100)) / 100
	return state


func _set_gauges(battle: Battle, side: Array[Combatant], work: Array) -> void:
	for i: int in mini(side.size(), work.size()):
		if battle.timeline.has(side[i]):
			battle.timeline.add(side[i], float(work[i]))


func _party_percent(battle: Battle) -> int:
	var now: int = 0
	var top: int = 0
	for who: Combatant in battle.party:
		now += who.state.health
		top += who.state.get_max_health()
	return now * 100 / maxi(top, 1)


## [constant HUMANS] are player_policy.gd. The bounds are the
## existing sims' players: brothers_sim ("attack", "skills") and GantryPolicy (healing for "careful", all of it for
## "gantry:*").
func _act(battle: Battle, policy: String, chooser: GantryPolicy) -> void:
	if _human != null:
		_human.call(&"act", battle)
		return
	if policy.begins_with("gantry:"):
		chooser.act(battle)
		return
	if policy == "careful":
		var me: Combatant = battle.get_current_actor()
		var fallen: Array[Combatant] = battle.get_fallen_party()
		if not fallen.is_empty():
			if chooser._revive(battle, me) != null:
				return
			for item: ItemData in battle.inventory.get_items():
				if item.revive_health > 0 and battle.use_item(item, fallen[0]) != null:
					return
		if chooser._heal(battle, me) != null:
			return
	_brothers.call(&"_act", battle, policy != "attack")


func _saw(action: BattleAction) -> void:
	_moved = true
	var rows: Dictionary = _record["members"]
	if action.actor == null or action.kind == BattleAction.Kind.CHARGE:
		return
	if _ids.has(action.actor):
		var row: Dictionary = rows[_ids[action.actor]]
		if action.is_normal():
			row["actions"] = int(row["actions"]) + 1
		# Calls cost Influence, not SP.
		if action.ability != null and action.kind != BattleAction.Kind.CALL:
			_count("sp_spent", action.actor, action.actor.cost_of(action.ability))
	if action.tick_damage > 0 and _ids.has(action.actor):
		_count("damage_taken", action.actor, action.tick_damage)
	for hit: BattleAction.Hit in action.hits:
		if hit.target == null:
			continue
		var by: Combatant = hit.by if hit.by != null else action.actor
		if hit.damage > 0:
			if _ids.has(hit.target):
				_count("damage_taken", hit.target, hit.damage)
			elif _ids.has(by):
				_count("damage_dealt", by, hit.damage)
		if hit.healed > 0 and _ids.has(by):
			_count("healing_done", by, hit.healed)
	for heal: Dictionary in action.other_healing:
		if _ids.has(heal["by"]):
			_count("healing_done", heal["by"], heal["amount"])
	_low_points(action)
	_telegraph(action)
	for fallen: Combatant in action.knocked_out:
		if _ids.has(fallen):
			_count("knockouts", fallen, 1)


## Lowest HP so far. A heal in the same action (Stabilize) came after the hurt,
## so it is taken off again to find the low point.
func _low_points(action: BattleAction) -> void:
	var total: int = _resting_hp
	for who: Combatant in _ids:
		var low: int = who.state.health
		for hit: BattleAction.Hit in action.hits:
			if hit.target == who:
				low -= hit.healed
		for heal: Dictionary in action.other_healing:
			if heal["on"] == who:
				low -= int(heal["amount"])
		low = maxi(low, 0)
		total += low
		var row: Dictionary = (_record["members"] as Dictionary)[_ids[who]]
		row["hp_min"] = mini(int(row["hp_min"]), low)
	_record["party_hp_min"] = mini(int(_record["party_hp_min"]), total)


## Announced enemy moves: how many, how many landed, and of those how many
## their target had a turn to answer, and met with Guard up.
func _telegraph(action: BattleAction) -> void:
	var by: Combatant = action.actor
	if action.kind == BattleAction.Kind.WINDUP:
		if not _announced.has(by):
			_record["telegraphs"] = int(_record["telegraphs"]) + 1
			_announced[by] = {"on": by.commitment.get("target") as Combatant, "move": action.ability,
					"answered": false}
		return
	if not _announced.has(by):
		return
	var told: Dictionary = _announced[by]
	_announced.erase(by)
	if action.ability == null or action.ability != told["move"]:
		return
	_record["telegraphs_landed"] = int(_record["telegraphs_landed"]) + 1
	_record["telegraphs_answerable"] = int(_record["telegraphs_answerable"]) + int(told["answered"])
	_record["telegraphs_guarded"] = int(_record["telegraphs_guarded"]) \
			+ int(action.hits.any(func(h: BattleAction.Hit) -> bool: return h.guarded))
	for hit: BattleAction.Hit in action.hits:
		if _ids.has(hit.target):
			_record["telegraph_damage"] = int(_record["telegraph_damage"]) + hit.damage


func _count(key: String, who: Combatant, amount: int) -> void:
	var row: Dictionary = (_record["members"] as Dictionary)[_ids[who]]
	row[key] = int(row[key]) + amount
	_record[key] = int(_record[key]) + amount


# ---- output -------------------------------------------------------------------

## Writes runs.csv, runs.json and summary.md into [param dir].
func write(scenario: Dictionary, results: Array[Dictionary], dir: String) -> Error:
	var error: Error = DirAccess.make_dir_recursive_absolute(dir)
	if error != OK:
		return error
	var ids := PackedStringArray()
	for spec: Dictionary in scenario["party"]:
		ids.append(spec["character"])
	var head := PackedStringArray(["scenario", "policy", "run", "seed", "outcome"])
	if scenario.has("chain"):
		head = PackedStringArray(["scenario", "policy", "run", "seed", "outcome", "fight", "encounter"])
	var fixed: int = head.size()
	head.append_array(TOTALS)
	for id_: String in ids:
		for key: String in MEMBER_STATS:
			head.append("%s_%s" % [id_, key])
	var lines := PackedStringArray([",".join(head)])
	for result: Dictionary in results:
		var cells := PackedStringArray()
		for key: String in head.slice(0, fixed + TOTALS.size()):
			cells.append(str(result[key]))
		for id_: String in ids:
			for key: String in MEMBER_STATS:
				cells.append(str((result["members"] as Dictionary)[id_][key]))
		lines.append(",".join(cells))
	var files: Dictionary = {"runs.csv": "\n".join(lines) + "\n",
			"runs.json": JSON.stringify({"scenario": scenario, "runs": results}, " ") + "\n",
			"summary.md": summary(scenario, results)}
	for name: String in files:
		var file := FileAccess.open(dir.path_join(name), FileAccess.WRITE)
		if file == null:
			return FileAccess.get_open_error()
		file.store_string(files[name])
		file.close()
	return OK


func summary(scenario: Dictionary, results: Array[Dictionary]) -> String:
	var lines := PackedStringArray(["# %s" % scenario["id"], "", scenario.get("description", ""), "",
			"Wait mode, instant decisions. First seed %d. Means per run; duration percentiles are over all runs."
			% int(scenario.get("seed", 1000))])
	for policy: String in scenario.get("policies", ["skills"]):
		var all: Array = results.filter(func(r: Dictionary) -> bool: return r["policy"] == policy)
		for part: Array in _parts(scenario, policy, all):
			_table(scenario, part[0], part[1], lines)
	return "\n".join(lines) + "\n"


## [title, records] for each table of [param policy]: one, or for a chain each
## fight and then every run's fights added together.
func _parts(scenario: Dictionary, policy: String, records: Array) -> Array:
	if not scenario.has("chain"):
		return [[policy, records]]
	var out: Array = []
	for n: int in (scenario["chain"] as Array).size():
		var here: Array = records.filter(func(r: Dictionary) -> bool: return r["fight"] == n + 1)
		if not here.is_empty():
			out.append(["%s, fight %d %s" % [policy, n + 1, here[0]["encounter"]], here])
	var whole: Dictionary = {}
	for record: Dictionary in records:
		var run_: int = record["run"]
		if not whole.has(run_):
			whole[run_] = record.duplicate(true)
			continue
		var sum: Dictionary = whole[run_]
		for key: String in TOTALS:
			sum[key] = mini(sum[key], record[key]) if LOWEST.has(key) else sum[key] + record[key]
		for id_: String in record["members"]:
			for key: String in MEMBER_STATS:
				# What they ended on is the last fight's, not a sum.
				if key in ["hp_start", "sp_start"]:
					continue
				if LOWEST.has(key):
					sum["members"][id_][key] = mini(sum["members"][id_][key], record["members"][id_][key])
				elif LAST.has(key):
					sum["members"][id_][key] = record["members"][id_][key]
				else:
					sum["members"][id_][key] += record["members"][id_][key]
		sum["healing_needed"] = record["healing_needed"]
		sum["outcome"] = record["outcome"]
	out.append(["%s, whole chain" % policy, whole.values()])
	return out


func _table(scenario: Dictionary, title: String, mine: Array, lines: PackedStringArray) -> void:
	var n: int = mine.size()
	var rates := PackedStringArray()
	for outcome: String in ["victory", "defeat", "escaped", "timeout"]:
		var hits: int = mine.filter(func(r: Dictionary) -> bool: return r["outcome"] == outcome).size()
		rates.append("%s %.1f%%" % [outcome, 100.0 * hits / n])
	var fell: int = mine.filter(func(r: Dictionary) -> bool: return int(r["knockouts"]) > 0).size()
	rates.append("someone knocked out %.1f%%" % (100.0 * fell / n))
	lines.append_array(["", "## %s (%d runs)" % [title, n], "", ", ".join(rates), "",
			"| Measure | mean | p10 | median | p90 |", "|---|---|---|---|---|"])
	for key: String in TOTALS:
		lines.append("| %s | %s |" % [key, _spread(mine.map(func(r: Dictionary) -> float: return float(r[key])))])
	for spec: Dictionary in scenario["party"]:
		var id_: String = spec["character"]
		var rows: Array = mine.map(func(r: Dictionary) -> Dictionary: return r["members"][id_])
		var down: int = rows.filter(func(row: Dictionary) -> bool: return int(row["knockouts"]) > 0).size()
		lines.append_array(["", "### %s: knocked out in %.1f%% of runs" % [id_, 100.0 * down / n], "",
				"| Measure | mean | p10 | median | p90 |", "|---|---|---|---|---|"])
		for key: String in MEMBER_STATS:
			lines.append("| %s | %s |" % [key, _spread(rows.map(func(row: Dictionary) -> float: return float(row[key])))])


## "mean | p10 | median | p90" (nearest rank).
func _spread(values: Array) -> String:
	values.sort()
	var n: int = values.size()
	var total: float = 0.0
	for value: float in values:
		total += value
	return "%.1f | %.0f | %.0f | %.0f" % [total / n, values[(n - 1) / 10], values[(n - 1) / 2],
			values[(n - 1) * 9 / 10]]
