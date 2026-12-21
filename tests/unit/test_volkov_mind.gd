extends TestCase
## Viktor Volkov's observation, inference and belief model (ADR 0023,
## docs/VOLKOV_MIND.md): information isolation, hidden-state invariance,
## learning, contradiction, the single-observation limit, wrong guesses,
## combat-rule integrity (Juke, Tina, Crack Shot), phase continuity, retry
## isolation, strategy variation and performance.

const MIND_DIR: String = "res://src/combat/boss/volkov_mind/"
const O = preload("res://src/combat/boss/volkov_mind/volkov_observation.gd")
const B = preload("res://src/combat/boss/volkov_mind/volkov_belief_model.gd")
const CHIPS: String = "res://data/items/chips.tres"
const CHIRPTEC: String = "res://data/equipment/accessories/chirptec.tres"
const TXTR: String = "res://data/equipment/accessories/txtr.tres"

## Classes a mind object may hold. Anything else is a leak.
const MIND_CLASSES: Array[String] = ["VolkovMind", "VolkovMemory", "VolkovBeliefModel", "VolkovBelief",
		"VolkovInference", "VolkovDecision", "VolkovObservation"]
## Names the mind's code must never use (only the gateway touches the engine).
const FORBIDDEN: Array[String] = ["Battle", "BattleAction", "Combatant", "CharacterState", "CharacterData",
		"GameState", "Party", "Inventory", "EquipmentData", "ItemData", "StatusEffect", "StatusData", "AbilityData",
		"CombatKit", "DariusKit", "TinaKit", "Firearms", "TurnTimeline", "MusicManager", "ResourceLoader", "Engine",
		"get_tree", "get_node", "load(", "VolkovPerception", "VolkovKit"]

var _seq: int = 10000


func before_each() -> void:
	GameState.reset()
	_seq = 10000


func after_each() -> void:
	MusicManager.clear_section_loop()
	MusicManager.cancel_jump()
	MusicManager.cancel_transition()
	MusicManager.stop(0.0)
	GameState.reset()


# ---- helpers ------------------------------------------------------------------

func _setup(id_: StringName) -> GantrySetup:
	return GantrySetup.build(GantrySetup.load_preset(id_), -1, -1)


func _battle(id_: StringName, seed: int = 1000) -> Battle:
	var fight: Battle = _setup(id_).make_battle(seed)
	fight.start()
	return fight


## A fight where [param who] wears [param items] (paths) from the start.
func _wearing(id_: StringName, who: Dictionary, seed: int = 1000) -> Battle:
	var setup: GantrySetup = _setup(id_)
	for state: CharacterState in setup.members:
		if who.has(state.data.id):
			state.equip(load(String(who[state.data.id])), EquipmentData.Slot.ACCESSORY_2)
	var fight: Battle = setup.make_battle(seed)
	fight.start()
	return fight


func _boss(fight: Battle) -> Combatant:
	return fight.enemies[0]


func _kit(fight: Battle) -> VolkovKit:
	return fight.enemies[0].kit as VolkovKit


func _member(fight: Battle, id_: StringName) -> Combatant:
	for c: Combatant in fight.party:
		if c.state.data.id == id_:
			return c
	return null


func _until_boss(fight: Battle, bot: GantryBot, limit: int = 400) -> bool:
	for i: int in limit:
		if fight.is_over():
			return false
		if fight.get_current_actor() == _boss(fight):
			return true
		if fight.is_player_turn():
			bot.act(fight)
		else:
			fight.run_enemy_turn()
	return false


func _until_turn(fight: Battle, who: Combatant, limit: int = 400) -> bool:
	var bot := GantryBot.new()
	for i: int in limit:
		if fight.is_over():
			return false
		if fight.get_current_actor() == who:
			return true
		if fight.is_player_turn():
			bot.act(fight)
		else:
			fight.run_enemy_turn()
	return false


## A synthetic observation (what the gateway would have made).
func _obs(kind: StringName, who: int, on: int = -1, about: StringName = &"", extra: Dictionary = {}) -> VolkovObservation:
	var o := VolkovObservation.new()
	_seq += 1
	o.seq = _seq
	o.kind = kind
	o.who = who
	o.on = on
	o.about = about
	for k: String in extra:
		o.set(k, extra[k])
	return o


func _feed(mind: VolkovMind, seen: Array) -> void:
	var batch: Array[VolkovObservation] = []
	batch.assign(seen)
	mind.observe(batch)


## Every object reachable from [param root] through script variables.
func _walk(root: Object, found: Array[Object], depth: int = 0) -> void:
	if root == null or found.has(root) or depth > 8:
		return
	found.append(root)
	for p: Dictionary in root.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		_walk_value(root.get(p["name"]), found, depth + 1)


func _walk_value(v: Variant, found: Array[Object], depth: int) -> void:
	match typeof(v):
		TYPE_OBJECT:
			_walk(v as Object, found, depth)
		TYPE_ARRAY:
			for x: Variant in (v as Array):
				_walk_value(x, found, depth)
		TYPE_DICTIONARY:
			for k: Variant in (v as Dictionary):
				_walk_value(k, found, depth)
				_walk_value((v as Dictionary)[k], found, depth)


func _class_of(o: Object) -> String:
	var s: Script = o.get_script() as Script
	if s != null and s.get_global_name() != &"":
		return String(s.get_global_name())
	if s != null:
		return s.resource_path
	return o.get_class()


## The whole scene as text (every field he gets).
func _scene_text(view: VolkovScene) -> String:
	var lines := PackedStringArray(["turn %d" % view.turn])
	var me: VolkovScene.Myself = view.me
	lines.append("me %d %d %s %s %s %s %d %s" % [me.health_percent, me.stamina, str(me.statuses), me.harmed,
			me.committed, me.gun_holstered, me.forced_target, str(me.moves)])
	for s: VolkovScene.Sighting in view.opponents:
		lines.append("%d %s %s inj%d ex%d g%s c%d e%s st%s %s %s %s b%d su%s" % [s.handle, s.name, s.standing,
				s.injury, s.exhaustion, s.guarding, s.covering, s.exposed, s.staggered, s.in_hand, str(s.gear),
				str(s.conditions), s.boosts, s.set_up])
	return "\n".join(lines)


func _intent_text(i: Dictionary) -> String:
	return "%s %s %d %s %.3f %s" % [i["move"], i["mode"], i["target"], str(i["marks"]), i["utility"], str(i["why"])]


## Volkov's decisions in a fight, one line per action.
func _record(fight: Battle) -> PackedStringArray:
	var log := PackedStringArray()
	fight.action_resolved.connect(func(a: BattleAction) -> void:
		if a.actor == _boss(fight) and a.is_normal():
			log.append("%d %s %s" % [fight.turn_count, a.ability.id if a.ability != null else &"attack",
					a.target.get_display_name() if a.target != null else "-"]))
	return log


## Plays a fight where the party only guards, for [param boss_turns] of his turns.
func _guard_only(fight: Battle, boss_turns: int) -> void:
	var turns: int = 0
	while not fight.is_over() and turns < boss_turns and fight.turn_count < 2000:
		if fight.is_player_turn():
			fight.guard()
		else:
			fight.run_enemy_turn()
			turns += 1


## Makes Volkov use [param id_] on [param on] now (it's his turn).
func _volkov_uses(fight: Battle, id_: StringName, on: Combatant, gear: String = "") -> BattleAction:
	var kit: VolkovKit = _kit(fight)
	var mode: String = "crack_shot" if id_ == VolkovDecision.CRACK_SHOT else "act"
	var intent: Dictionary = kit.mind.decision._intent(id_, mode, on.slot, 50.0, ["test"])
	intent["gear"] = gear
	return kit._execute(intent)


# ---- 1. information isolation ----------------------------------------------------

func test_mind_holds_nothing_from_the_engine_after_a_whole_fight() -> void:
	var fight: Battle = _battle(&"all_bonds", 1003)
	GantryBot.new().play(fight, 2000)
	var found: Array[Object] = []
	_walk(_kit(fight).mind, found)
	assert_true(found.size() > 10, "walked the mind")
	for o: Object in found:
		var cls: String = _class_of(o)
		var ok: bool = MIND_CLASSES.has(cls) or o is RandomNumberGenerator \
				or cls.begins_with("VolkovScene") or cls.begins_with(MIND_DIR)
		assert_true(ok, "the mind holds only its own parts and plain values (found %s)" % cls)
		assert_true(not (o is Node) and not (o is Resource and not (o is Script)), "no nodes or resources: %s" % cls)


func test_mind_code_never_names_the_engine() -> void:
	var dir := DirAccess.open(MIND_DIR)
	var checked: int = 0
	for file: String in dir.get_files():
		if not file.ends_with(".gd") or file == "volkov_perception.gd":
			continue
		var code: PackedStringArray = []
		for line: String in FileAccess.get_file_as_string(MIND_DIR + file).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			code.append(line)
		var text: String = "\n".join(code)
		for name: String in FORBIDDEN:
			var re := RegEx.create_from_string("(?<![A-Za-z_])" + name.replace("(", "\\(")
					+ ("" if name.ends_with("(") else "(?![A-Za-z_0-9])"))
			assert_true(re.search(text) == null, "%s never uses %s" % [file, name])
		for m: RegExMatch in RegEx.create_from_string("preload\\(\"([^\"]+)\"\\)").search_all(text):
			assert_true(m.get_string(1).begins_with(MIND_DIR), "%s preloads only the mind's own files" % file)
		checked += 1
	assert_eq(checked, 8, "every mind file but the gateway was checked")


func test_observations_carry_only_plain_coarse_values() -> void:
	var fight: Battle = _battle(&"all_bonds", 1001)
	var kit: VolkovKit = _kit(fight)
	var visible := PackedStringArray([""])
	for c: Combatant in fight.party:
		for slot: int in VolkovPerception.VISIBLE_SLOTS:
			var item: EquipmentData = c.state.get_equipped(slot as EquipmentData.Slot)
			if item != null:
				visible.append(item.display_name)
	var allowed := PackedStringArray(["seq", "turn", "kind", "who", "on", "about", "form", "gear", "label", "injury",
			"injury_before", "magnitude", "telling", "related", "contradicted"])
	var seen: Array[VolkovObservation] = []
	var last: Dictionary = {"total": 0}
	fight.action_resolved.connect(func(_a: BattleAction) -> void:
		var mem: VolkovMemory = kit.mind.memory
		var fresh: int = mem.total - int(last["total"])
		last["total"] = mem.total
		seen.append_array(mem.recent.slice(maxi(mem.recent.size() - fresh, 0))))
	GantryBot.new().play(fight, 2000)
	assert_true(seen.size() > 50, "plenty seen")
	var labels: Dictionary = {}
	for o: VolkovObservation in seen:
		for p: Dictionary in o.get_property_list():
			if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				assert_true(allowed.has(p["name"]), "no extra field %s" % p["name"])
				assert_true(typeof(o.get(p["name"])) in [TYPE_INT, TYPE_BOOL, TYPE_STRING, TYPE_STRING_NAME],
						"plain values only")
		assert_true(VolkovObservation.KINDS.has(o.kind), "known kind %s" % o.kind)
		assert_true(VolkovObservation.ABOUTS.has(o.about), "known look %s" % o.about)
		assert_true(o.magnitude >= 0 and o.magnitude <= 3, "coarse size")
		assert_true(o.injury >= -1 and o.injury <= 5 and o.injury_before >= -1 and o.injury_before <= 5, "bands")
		assert_true(o.who >= -2 and o.who <= 3 and o.on >= -2 and o.on <= 3, "handles, not ids")
		assert_true(visible.has(o.gear) or o.kind == VolkovObservation.GEAR_DESTROYED, "only visible pieces: %s" % o.gear)
		if o.label != "":
			labels[o.label] = true
	for label: String in labels:
		assert_true(not label.contains("_"), "a look, not a status id: %s" % label)


func test_concealed_handgun_and_unseen_statuses_stay_out_of_the_scene() -> void:
	var setup: GantrySetup = _setup(&"phase_ii")
	var fight: Battle = setup.make_battle(1000)
	fight.start()
	var darius: Combatant = _member(fight, &"darius")
	var sergio: Combatant = _member(fight, &"player")
	sergio.state.equip(load("res://data/equipment/holster/the_gentlemans_45.tres"), EquipmentData.Slot.HOLSTER)
	(darius.kit as DariusKit).heat = 3
	darius.add_status((darius.kit as DariusKit).kit().juke_status, darius)  # Juke readied
	var view: VolkovScene = _kit(fight).perception.scene()
	var text: String = _scene_text(view)
	assert_true(not text.contains("Gentleman"), "a holstered gun is concealed")
	assert_true(not text.contains("Juke"), "Juke readiness can't be seen")
	assert_true(not text.to_lower().contains("heat"), "no Heat")


func test_rejected_options_tell_him_nothing_new() -> void:
	var fight: Battle = _battle(&"phase_iii")
	var kit: VolkovKit = _kit(fight)
	var intent: Dictionary = kit.mind.decision._intent(VolkovDecision.NEUTRALIZE, "telegraph", 0, 10.0, ["x"])
	kit.mind.decision.last_candidates = [intent]
	kit.mind.rejected(intent)
	var entry: Dictionary = kit.mind.trace.back()
	assert_eq(entry.keys(), ["kind", "move", "target"], "only that it couldn't be done, never why")


func test_debug_instrumentation_never_changes_a_decision() -> void:
	var a: Battle = _battle(&"main_story", 1006)
	var log_a: PackedStringArray = _record(a)
	GantryBot.new().play(a, 2000)
	var b: Battle = _battle(&"main_story", 1006)
	var log_b: PackedStringArray = _record(b)
	b.action_resolved.connect(func(_x: BattleAction) -> void:
		_kit(b).explain_mind()
		_kit(b).mind.trace_text(true)
		_kit(b).mind.belief_lines()
		_kit(b).report())
	GantryBot.new().play(b, 2000)
	assert_true(log_a.size() > 10)
	assert_eq(log_b, log_a, "reading the trace and inspector changes nothing")


func test_his_generator_is_his_own() -> void:
	var fight: Battle = _battle(&"main_story", 1000)
	var mind: VolkovMind = _kit(fight).mind
	assert_true(mind.rng != fight._rng, "never the fight's rolls")
	var before: int = fight._rng.state
	var view: VolkovScene = _kit(fight).perception.scene()
	mind.decide(view)
	assert_eq(fight._rng.state, before, "deciding draws nothing from the fight's generator")


# ---- 2. hidden-state invariance (the critical acceptance test) ---------------------

## Same observable situation, different hidden party state: the same scene,
## and with the same history and seed, the same decisions.
func test_identical_observations_different_hidden_state_same_decisions() -> void:
	var a: Battle = _battle(&"phase_ii", 1000)
	var setup: GantrySetup = _setup(&"phase_ii")
	setup.bag.add(load(CHIPS), 7)
	var b: Battle = setup.make_battle(1000)
	b.start()
	# Hidden differences, each inside the same visible band.
	for i: int in a.party.size():
		var pa: Combatant = a.party[i]
		var pb: Combatant = b.party[i]
		pa.state.health = pa.state.get_max_health() * 95 / 100
		pb.state.health = pb.state.get_max_health() * 78 / 100
		pa.state.stamina = pa.state.get_max_stamina()
		pb.state.stamina = pb.state.get_max_stamina() * 60 / 100
		for skill: AbilityData in pb.get_skills():
			pb.cooldowns[skill.id] = 3
	(_member(a, &"darius").kit as DariusKit).heat = 0
	var darius_b: DariusKit = _member(b, &"darius").kit as DariusKit
	darius_b.heat = 3
	_member(b, &"darius").add_status(darius_b.kit().juke_status, _member(b, &"darius"))  # Juke readied: unseen
	(_member(b, &"tina").kit as TinaKit).charges = 0
	(_member(a, &"tina").kit as TinaKit).charges = 9
	var ka: VolkovKit = _kit(a)
	var kb: VolkovKit = _kit(b)
	assert_eq(_scene_text(kb.perception.scene()), _scene_text(ka.perception.scene()), "he sees the same room")
	var darius: int = _member(a, &"darius").slot
	var alex: int = _member(a, &"alex").slot
	var tina: int = _member(a, &"tina").slot
	var history: Array = [
		[_obs(O.ACTED, alex, -2, O.STRIKE, {"form": 1}), _obs(O.CONNECTED, alex, -2, O.STRIKE, {"magnitude": 2})],
		[_obs(O.EVADED, darius, -2, O.TECHNIQUE)],
		[_obs(O.ACTED, tina, alex, O.TREATMENT, {"form": 2}), _obs(O.RECOVERED, tina, alex, &"", {"magnitude": 1})],
		[_obs(O.ACTED, darius, -2, O.STRIKE), _obs(O.CONNECTED, darius, -2, O.STRIKE, {"magnitude": 1})],
		[_obs(O.COVERED, tina, darius, O.TECHNIQUE)],
	]
	for step: Array in history:
		_feed(ka.mind, step)
		_feed(kb.mind, step)
		var ia: Dictionary = ka.mind.decide(ka.perception.scene())
		var ib: Dictionary = kb.mind.decide(kb.perception.scene())
		assert_eq(_intent_text(ib), _intent_text(ia), "same history, same seed, same decision")
	assert_eq(kb.mind.belief_lines(), ka.mind.belief_lines(), "same beliefs")


## The whole loop: a party that only guards, with a different bag behind
## the scenes, gets the same Volkov. (Heat changes Darius's visible speed and
## swagger, so the scene-level test above covers it.)
func test_a_hidden_bag_never_changes_his_fight() -> void:
	var a: Battle = _battle(&"main_story", 1007)
	var log_a: PackedStringArray = _record(a)
	_guard_only(a, 18)
	var setup: GantrySetup = _setup(&"main_story")
	setup.bag.add(load(CHIPS), 9)
	var b: Battle = setup.make_battle(1007)
	b.start()
	var log_b: PackedStringArray = _record(b)
	_guard_only(b, 18)
	assert_true(log_a.size() >= 18)
	assert_eq(log_b, log_a, "nothing hidden changes what he does")


# ---- 3. learning, contradiction, the single-observation limit ----------------------

func test_one_evasion_is_observed_never_understood() -> void:
	var mind := VolkovMind.new(1)
	_feed(mind, [_obs(O.EVADED, 2, -2, O.TECHNIQUE)])
	var belief: VolkovBelief = mind.beliefs.peek(2, B.EVASIVE)
	assert_eq(belief.state(), "observed", "one sighting is a belief, not a definition")
	assert_true(belief.confidence() < VolkovBelief.UNDERSTOOD)
	assert_true(belief.alternatives.has("luck"), "luck is still on the table")
	assert_true(belief.unknowns.has("what it costs"), "he can't see the cost")


func test_repeated_evasions_become_understood_and_change_his_choices() -> void:
	var fight: Battle = _battle(&"phase_ii")
	var kit: VolkovKit = _kit(fight)
	var darius: Combatant = _member(fight, &"darius")
	var view: VolkovScene = kit.perception.scene()
	var before: float = kit.mind.decision._strike_option(VolkovDecision.EXPLOIT, view.sighting(darius.slot),
			kit.mind.beliefs, 40.0, [])["utility"]
	for i: int in 4:
		_feed(kit.mind, [_obs(O.EVADED, darius.slot, -2, O.TECHNIQUE)])
	var belief: VolkovBelief = kit.mind.beliefs.peek(darius.slot, B.EVASIVE)
	assert_eq(belief.state(), "understood")
	var after: float = kit.mind.decision._strike_option(VolkovDecision.EXPLOIT, view.sighting(darius.slot),
			kit.mind.beliefs, 40.0, [])["utility"]
	assert_true(after < before, "a single strike at Darius is worth less once he believes Darius slips them")


func test_an_observed_but_unsure_evasion_invites_a_test() -> void:
	var fight: Battle = _battle(&"phase_ii")
	var kit: VolkovKit = _kit(fight)
	var darius: Combatant = _member(fight, &"darius")
	_feed(kit.mind, [_obs(O.EVADED, darius.slot, -2, O.TECHNIQUE)])
	var option: Dictionary = kit.mind.decision._strike_option(VolkovDecision.EXPLOIT,
			kit.perception.scene().sighting(darius.slot), kit.mind.beliefs, 40.0, [])
	assert_true(" ".join(option["why"]).contains("test whether that was luck"), "he probes a hypothesis")


func test_contradicting_evidence_is_flagged_and_revises_the_belief() -> void:
	var mind := VolkovMind.new(1)
	for i: int in 3:
		_feed(mind, [_obs(O.EVADED, 2, -2, O.TECHNIQUE)])
	var belief: VolkovBelief = mind.beliefs.peek(2, B.EVASIVE)
	var strong: float = belief.strength()
	var hit: VolkovObservation = _obs(O.CONNECTED, -2, 2, O.TECHNIQUE, {"magnitude": 2})
	_feed(mind, [hit])
	assert_true(hit.contradicted, "a clean hit on someone he thought slippery goes against the belief")
	for i: int in 6:
		_feed(mind, [_obs(O.CONNECTED, -2, 2, O.TECHNIQUE, {"magnitude": 2})])
	assert_true(belief.strength() < strong * 0.6, "he revises it (%.2f -> %.2f)" % [strong, belief.strength()])
	assert_true(belief.against_count == 7 and belief.support_count == 3, "both sides of the evidence are kept")


func test_absence_of_a_move_proves_nothing() -> void:
	var mind := VolkovMind.new(1)
	for i: int in 12:
		_feed(mind, [_obs(O.ACTED, 2, -2, O.STRIKE, {"form": 1}), _obs(O.CONNECTED, 2, -2, O.STRIKE, {"magnitude": 1})])
	assert_eq(mind.beliefs.peek(2, B.EVASIVE), null, "never seeing an evasion makes no 'can't evade' belief")
	assert_eq(mind.beliefs.peek(2, B.HEALER), null, "nor a 'can't heal' one")
	assert_eq(mind.beliefs.peek(2, B.CALLER), null)


func test_beliefs_fade_without_fresh_evidence() -> void:
	var fight: Battle = _battle(&"phase_ii")
	var kit: VolkovKit = _kit(fight)
	_feed(kit.mind, [_obs(O.ACTED, 1, -2, O.ALL_OUT)])
	var w: float = kit.mind.beliefs.weight(1, B.THREAT)
	for i: int in 10:
		kit.mind.decide(kit.perception.scene())
	assert_true(kit.mind.beliefs.weight(1, B.THREAT) < w, "old news counts for less")


# ---- 4. equipment inference, right and wrong ---------------------------------------

## Sergio's TXTR does nothing yet (he has no summons). If help arrives right
## after he works it, Volkov can wrongly credit it, then revise when help
## keeps coming through Alex's ChirpTec instead.
func test_wrong_gear_inference_then_revision() -> void:
	var fight: Battle = _wearing(&"phase_ii", {&"player": TXTR, &"alex": CHIRPTEC})
	var kit: VolkovKit = _kit(fight)
	var sergio: Combatant = _member(fight, &"player")
	var alex: Combatant = _member(fight, &"alex")
	var s: int = sergio.slot
	var a: int = alex.slot
	_feed(kit.mind, [_obs(O.ACTED, s, -1, O.CALL), _obs(O.GEAR_USED, s, -1, &"", {"gear": "TXTR"}),
			_obs(O.REINFORCE_REQUESTED, s), _obs(O.REINFORCE_ARRIVED, s)])
	var txtr: VolkovBelief = kit.mind.beliefs.peek(s, B.GEAR_HELP, "TXTR")
	assert_true(txtr != null and txtr.weight() >= 0.2, "he thinks the TXTR brought help (wrong)")
	var shots: Array[Dictionary] = kit.mind.decision._crack_shots(kit.perception.scene(), kit.mind.beliefs, 34.0)
	assert_true(shots.any(func(c: Dictionary) -> bool: return c["gear"] == "TXTR"), "and would shoot it")
	var wrong: float = txtr.weight()
	for i: int in 4:
		_feed(kit.mind, [_obs(O.ACTED, a, -1, O.CALL), _obs(O.GEAR_USED, a, -1, &"", {"gear": "ChirpTec"}),
				_obs(O.REINFORCE_REQUESTED, a), _obs(O.REINFORCE_ARRIVED, a)])
	assert_true(txtr.weight() < wrong, "help came without it: he revises")
	var chirp: float = kit.mind.beliefs.weight(a, B.GEAR_HELP, "ChirpTec")
	assert_true(chirp > txtr.weight(), "the ChirpTec now looks like the piece that matters")
	shots = kit.mind.decision._crack_shots(kit.perception.scene(), kit.mind.beliefs, 34.0)
	shots.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["utility"]) > float(y["utility"]))
	assert_eq(shots[0]["gear"], "ChirpTec")


func test_no_crack_shot_at_gear_he_has_no_reason_to_think_about() -> void:
	var fight: Battle = _wearing(&"phase_ii", {&"alex": CHIRPTEC})
	var kit: VolkovKit = _kit(fight)
	assert_true(kit.mind.decision._crack_shots(kit.perception.scene(), kit.mind.beliefs, 34.0).is_empty(),
			"seeing a piece isn't knowing what it does")


func test_calling_with_a_worn_device_is_seen_as_gear_used() -> void:
	var fight: Battle = _wearing(&"phase_ii", {&"alex": CHIRPTEC})
	var kit: VolkovKit = _kit(fight)
	var alex: Combatant = _member(fight, &"alex")
	var call := BattleAction.new(BattleAction.Kind.CALL, alex, null)
	var seen: Array[VolkovObservation] = kit.perception.observe(call)
	var kinds: Array = seen.map(func(o: VolkovObservation) -> StringName: return o.kind)
	assert_eq(kinds, [O.ACTED, O.GEAR_USED, O.REINFORCE_REQUESTED, O.REINFORCE_ARRIVED])
	assert_eq(seen[1].gear, "ChirpTec", "the visible name, never what it does")


# ---- 5. combat-rule integrity -------------------------------------------------------

func test_juke_still_evades_however_sure_he_is() -> void:
	var fight: Battle = _battle(&"phase_ii")
	var kit: VolkovKit = _kit(fight)
	var darius: Combatant = _member(fight, &"darius")
	var dk: DariusKit = darius.kit as DariusKit
	for i: int in 6:
		_feed(kit.mind, [_obs(O.EVADED, darius.slot, -2, O.TECHNIQUE)])
	assert_eq(kit.mind.beliefs.peek(darius.slot, B.EVASIVE).state(), "understood")
	assert_true(_until_turn(fight, darius))
	dk.heat = 2
	assert_true(fight.use_signature(1) != null, "Juke readied")
	assert_eq(dk.heat, 1, "it spends one Heat")
	assert_true(_until_boss(fight, GantryBot.new()))
	var seen_before: int = kit.mind.memory.total
	var health: int = darius.state.health
	var action: BattleAction = _volkov_uses(fight, VolkovDecision.EXPLOIT, darius)
	assert_eq(action.target, darius)
	assert_true(action.hits[0].missed and action.hits[0].auto_dodged, "guaranteed evasion is guaranteed")
	assert_eq(darius.state.health, health)
	assert_true(not darius.has_status(&"juked"), "used up")
	var fresh: Array[VolkovObservation] = kit.mind.memory.recent.slice(kit.mind.memory.recent.size()
			- (kit.mind.memory.total - seen_before))
	assert_true(fresh.any(func(o: VolkovObservation) -> bool: return o.kind == O.EVADED and o.who == darius.slot),
			"what he sees: Darius got out of the way")
	for o: VolkovObservation in fresh:
		assert_true(not o.describe().to_lower().contains("heat") and not o.describe().to_lower().contains("juke"),
				"never what it cost or what it's called")


func test_juke_costs_a_turn_and_one_heat() -> void:
	var fight: Battle = _battle(&"phase_ii")
	var darius: Combatant = _member(fight, &"darius")
	var dk: DariusKit = darius.kit as DariusKit
	assert_true(_until_turn(fight, darius))
	dk.heat = 0
	assert_true(not fight.get_signature_options()[1].enabled, "no Heat, no Juke")
	dk.heat = 3
	var option: KitOption = fight.get_signature_options()[1]
	assert_true(option.enabled and not option.free, "a Heat Action that takes the turn (James)")
	var turns: int = fight.turn_count
	var action: BattleAction = fight.use_signature(1)
	assert_eq(action.kind, BattleAction.Kind.SPECIAL)
	assert_eq(dk.heat, 2, "one Heat")
	assert_true(fight.get_current_actor() != darius and fight.turn_count > turns, "his turn is over")
	assert_true(darius.has_status(&"juked"))


func test_juke_is_learned_only_by_watching_it() -> void:
	var fight: Battle = _battle(&"phase_ii")
	var kit: VolkovKit = _kit(fight)
	var darius: Combatant = _member(fight, &"darius")
	assert_true(_until_turn(fight, darius))
	(darius.kit as DariusKit).heat = 2
	var seen_before: int = kit.mind.memory.total
	fight.use_signature(1)
	var fresh: Array[VolkovObservation] = kit.mind.memory.recent.slice(kit.mind.memory.recent.size()
			- (kit.mind.memory.total - seen_before))
	assert_eq(fresh.size(), 1, "he sees Darius spend a turn")
	assert_eq(fresh[0].kind, O.ACTED)
	assert_eq(fresh[0].about, &"", "with nothing to show for it")
	assert_eq(kit.mind.beliefs.peek(darius.slot, B.EVASIVE), null, "and learns nothing about evasion from it")


func test_tina_still_steps_in_however_much_he_expects_it() -> void:
	var fight: Battle = _battle(&"phase_iii")
	var kit: VolkovKit = _kit(fight)
	var tina: Combatant = _member(fight, &"tina")
	var darius: Combatant = _member(fight, &"darius")
	var tk: TinaKit = tina.kit as TinaKit
	for i: int in 5:
		_feed(kit.mind, [_obs(O.INTERVENED, tina.slot, darius.slot)])
	assert_true(kit.mind.decision.keeper(kit.mind.beliefs, tina.slot) > 0.5, "he's sure she steps in")
	assert_true(_until_boss(fight, GantryBot.new()))
	tk.charges = 9
	if not tk.enabled.has(&"emergency_response"):
		tk.enabled.append(&"emergency_response")
	var seen_before: int = kit.mind.memory.total
	var action: BattleAction = null
	for attempt: int in 20:
		darius.state.health = 1
		action = _volkov_uses(fight, VolkovDecision.BREAKTHROUGH, darius)
		if action != null and not action.hits[0].missed:
			break
		assert_true(_until_boss(fight, GantryBot.new()))
	var hit: BattleAction.Hit = action.hits[0]
	assert_true(not hit.missed, "it landed")
	assert_eq(hit.saved_by, tina, "Emergency Response works exactly as written")
	assert_true(not darius.is_out())
	var fresh: Array[VolkovObservation] = kit.mind.memory.recent.slice(kit.mind.memory.recent.size()
			- (kit.mind.memory.total - seen_before))
	assert_true(fresh.any(func(o: VolkovObservation) -> bool: return o.kind == O.INTERVENED and o.who == tina.slot),
			"he sees her intervene, not her charges")


func test_crack_shot_never_misses_hits_lightly_and_disables_the_piece_for_the_fight() -> void:
	var fight: Battle = _wearing(&"phase_ii", {&"alex": CHIRPTEC})
	var kit: VolkovKit = _kit(fight)
	var alex: Combatant = _member(fight, &"alex")
	var chirp: EquipmentData = load(CHIRPTEC)
	var shot: AbilityData = kit.move(&"volkov_crack_shot")
	assert_true(shot.never_misses, "guaranteed (James)")
	assert_true(shot.power_percent > 0 and shot.power_percent < kit.move(&"volkov_exploit").power_percent,
			"low damage")
	for seed: int in [1000, 1001, 1002, 1003, 1004]:
		var f: Battle = _wearing(&"phase_ii", {&"alex": CHIRPTEC}, seed)
		assert_true(_until_boss(f, GantryBot.new()))
		var a: Combatant = _member(f, &"alex")
		var hit: BattleAction.Hit = _volkov_uses(f, VolkovDecision.CRACK_SHOT, a, "ChirpTec").hits[0]
		assert_true(not hit.missed, "never misses (seed %d)" % seed)
		assert_true(hit.damage < a.state.get_max_health() / 4, "light damage (seed %d)" % seed)
		assert_eq(a.state.get_equipped(EquipmentData.Slot.ACCESSORY_2), null, "disabled (seed %d)" % seed)
	assert_true(_until_boss(fight, GantryBot.new()))
	_volkov_uses(fight, VolkovDecision.CRACK_SHOT, alex, "ChirpTec")
	assert_eq(alex.state.get_equipped(EquipmentData.Slot.ACCESSORY_2), null, "the ChirpTec is out")
	assert_true(kit.mind.memory.latest(O.GEAR_DESTROYED, 1).size() == 1, "he saw it go")
	assert_true(_boss(fight).cooldown_left(shot) > 0, "cooldown per the data")
	fight._end(Battle.Outcome.VICTORY)
	assert_eq(alex.state.get_equipped(EquipmentData.Slot.ACCESSORY_2), chirp, "back after the fight")


func test_juke_still_takes_crack_shot() -> void:
	var fight: Battle = _wearing(&"phase_ii", {&"darius": "res://data/equipment/accessories/two_way_pager.tres"})
	var darius: Combatant = _member(fight, &"darius")
	var pager: EquipmentData = load("res://data/equipment/accessories/two_way_pager.tres")
	assert_true(_until_boss(fight, GantryBot.new()))
	darius.add_status((darius.kit as DariusKit).kit().juke_status, darius)
	var action: BattleAction = _volkov_uses(fight, VolkovDecision.CRACK_SHOT, darius, pager.display_name)
	assert_true(action.hits[0].auto_dodged, "Darius's guarantee covers the next attack, whatever it is")
	assert_eq(darius.state.get_equipped(EquipmentData.Slot.ACCESSORY_2), pager)


## James: "it's not a save. it's her usual skillset pre-empting and denying
## crack shot."
func test_tinas_care_already_on_them_denies_crack_shot() -> void:
	var fight: Battle = _wearing(&"phase_ii", {&"alex": CHIRPTEC})
	var kit: VolkovKit = _kit(fight)
	var alex: Combatant = _member(fight, &"alex")
	var tina: Combatant = _member(fight, &"tina")
	var tk: TinaKit = tina.kit as TinaKit
	var chirp: EquipmentData = load(CHIRPTEC)
	assert_true(_until_boss(fight, GantryBot.new()))
	alex.add_status(load("res://data/statuses/kits/scene_safe.tres"), tina)
	var charges: int = tk.charges
	var action: BattleAction = _volkov_uses(fight, VolkovDecision.CRACK_SHOT, alex, "ChirpTec")
	assert_true(not action.hits[0].missed, "the shot still lands")
	assert_eq(alex.state.get_equipped(EquipmentData.Slot.ACCESSORY_2), chirp, "but the piece stays in play")
	assert_eq(tk.charges, charges, "no charges spent: it's her usual work, not a reaction")
	assert_true(" ".join(action.notes).contains("got there first"))
	var denied: Array[VolkovObservation] = kit.mind.memory.latest(O.GEAR_DENIED, 1)
	assert_eq(denied.size(), 1, "he sees it denied")
	assert_eq(denied[0].who, tina.slot, "and by whom")
	assert_true(kit.mind.beliefs.weight(tina.slot, B.GUARDIAN) > 0.0, "it shapes what he thinks of her")


func test_without_her_care_or_with_her_down_crack_shot_takes_the_piece() -> void:
	var fight: Battle = _wearing(&"phase_ii", {&"alex": CHIRPTEC})
	var alex: Combatant = _member(fight, &"alex")
	var tina: Combatant = _member(fight, &"tina")
	assert_true(_until_boss(fight, GantryBot.new()))
	alex.add_status(load("res://data/statuses/kits/scene_safe.tres"), tina)
	tina.state.health = 0
	fight._collect_knockouts(BattleAction.new(BattleAction.Kind.GUARD, tina, tina))
	_volkov_uses(fight, VolkovDecision.CRACK_SHOT, alex, "ChirpTec")
	assert_eq(alex.state.get_equipped(EquipmentData.Slot.ACCESSORY_2), null, "no denial while she's down")


# ---- 6. phases and retries ------------------------------------------------------------

func test_memory_and_beliefs_carry_through_the_handoffs() -> void:
	var fight: Battle = _battle(&"main_story", 1000)
	var kit: VolkovKit = _kit(fight)
	var darius: Combatant = _member(fight, &"darius")
	for i: int in 3:
		_feed(kit.mind, [_obs(O.EVADED, darius.slot, -2, O.TECHNIQUE)])
	var seen: int = kit.mind.memory.total
	var belief: VolkovBelief = kit.mind.beliefs.peek(darius.slot, B.EVASIVE)
	var hp_before: int = 0
	var bot := GantryBot.new()
	for n: int in 400:
		if fight.is_over() or kit.phase != 0:
			break
		_boss(fight).state.health = 1
		if fight.is_player_turn():
			fight.attack(_boss(fight))
		else:
			fight.run_enemy_turn()
	assert_eq(kit.phase, 1, "into II")
	assert_eq(kit.mind.decision.phase, 1)
	assert_true(kit.mind.memory.total >= seen, "nothing forgotten")
	assert_eq(kit.mind.beliefs.peek(darius.slot, B.EVASIVE), belief, "the same belief, carried over")
	assert_true(kit.mind.trace.any(func(e: Dictionary) -> bool: return e["kind"] == "phase"), "the handoff is in the trace")
	assert_eq(_boss(fight).state.health, _boss(fight).state.get_max_health(), "II's bar, not an inflated one")
	assert_eq(hp_before, 0)


func test_a_retry_remembers_nothing() -> void:
	var a: Battle = _battle(&"main_story", 1008)
	var log_a: PackedStringArray = _record(a)
	GantryBot.new().play(a, 2000)
	assert_true(_kit(a).mind.beliefs.size() > 0)
	var b: Battle = _battle(&"main_story", 1008)
	assert_eq(_kit(b).mind.memory.total, 0)
	assert_eq(_kit(b).mind.beliefs.size(), 0)
	assert_true(_kit(b).mind.trace.size() <= 1, "a clean trace (only the opening movement)")
	var log_b: PackedStringArray = _record(b)
	GantryBot.new().play(b, 2000)
	assert_eq(log_b, log_a, "a second attempt plays exactly like a first one: nothing carried over")


# ---- 7. strategy variation -------------------------------------------------------------

## A fresh II or III fight plus a stream of what he "saw".
func _after(preset: StringName, stream: Callable) -> VolkovKit:
	var fight: Battle = _battle(preset)
	var kit: VolkovKit = _kit(fight)
	stream.call(fight, kit)
	return kit


func _first_mark(kit: VolkovKit) -> int:
	return int(kit.mind.decide(kit.perception.scene())["target"])


func test_iii_first_look_follows_the_party_he_watched() -> void:
	var monk: VolkovKit = _after(&"phase_iii", func(f: Battle, k: VolkovKit) -> void:
		var s: int = _member(f, &"player").slot
		for i: int in 5:
			_feed(k.mind, [_obs(O.ACTED, s, -2, O.TECHNIQUE, {"form": 1 + i % 2}),
					_obs(O.CONNECTED, s, -2, O.TECHNIQUE, {"magnitude": 3, "telling": i == 2})]))
	assert_eq(_first_mark(monk), _member(monk.battle, &"player").slot, "a hard-hitting Sergio draws the first look")
	var medic: VolkovKit = _after(&"phase_iii", func(f: Battle, k: VolkovKit) -> void:
		var t: int = _member(f, &"tina").slot
		for i: int in 3:
			_feed(k.mind, [_obs(O.INTERVENED, t, _member(f, &"darius").slot)]))
	assert_eq(_first_mark(medic), _member(medic.battle, &"tina").slot, "Tina's interventions draw it to her")
	var summoner: VolkovKit = _after(&"phase_iii", func(f: Battle, k: VolkovKit) -> void:
		var a: int = _member(f, &"alex").slot
		for i: int in 4:
			_feed(k.mind, [_obs(O.ACTED, a, -1, O.CALL), _obs(O.REINFORCE_REQUESTED, a), _obs(O.REINFORCE_ARRIVED, a)])
			_feed(k.mind, [_obs(O.ACTED, a, -2, O.STRIKE), _obs(O.CONNECTED, a, -2, O.STRIKE, {"magnitude": 1})]))
	assert_eq(_first_mark(summoner), _member(summoner.battle, &"alex").slot, "a calling Alex draws it")
	var marks: Dictionary = {}
	for k: VolkovKit in [monk, medic, summoner]:
		marks[k.mind.decision.keeper_marked] = true
	assert_eq(marks.size(), 3, "three parties, three different first looks")


func test_ii_answers_differ_by_strategy() -> void:
	var evasive: VolkovKit = _after(&"phase_ii", func(f: Battle, k: VolkovKit) -> void:
		var d: int = _member(f, &"darius").slot
		for i: int in 5:
			_feed(k.mind, [_obs(O.EVADED, d, -2, O.TECHNIQUE)]))
	var d: int = _member(evasive.battle, &"darius").slot
	var view: VolkovScene = evasive.perception.scene()
	var plain: VolkovKit = _after(&"phase_ii", func(_f: Battle, _k: VolkovKit) -> void: pass)
	var s_evasive: float = evasive.mind.decision._strike_option(VolkovDecision.EXPLOIT, view.sighting(d),
			evasive.mind.beliefs, 40.0, [])["utility"]
	var s_plain: float = plain.mind.decision._strike_option(VolkovDecision.EXPLOIT, view.sighting(d),
			plain.mind.beliefs, 40.0, [])["utility"]
	assert_true(s_evasive < s_plain, "an evasive Darius makes single strikes at him less attractive")
	var guarded: VolkovKit = _after(&"phase_ii", func(f: Battle, k: VolkovKit) -> void:
		var s: int = _member(f, &"player").slot
		for i: int in 3:
			_feed(k.mind, [_obs(O.ACTED, s, s, O.GUARD)]))
	var options: Array[Dictionary] = guarded.mind.decision._options_ii(guarded.perception.scene(),
			guarded.mind.memory, guarded.mind.beliefs)
	assert_true(options.any(func(o: Dictionary) -> bool: return o["move"] == VolkovDecision.PRESSURE),
			"a turtling Sergio invites Pressure")
	var paired: VolkovKit = _after(&"phase_ii", func(f: Battle, k: VolkovKit) -> void:
		var s: int = _member(f, &"player").slot
		var a: int = _member(f, &"alex").slot
		for i: int in 4:
			_feed(k.mind, [_obs(O.COORDINATED, s, a)]))
	assert_true(paired.mind.beliefs.weight(_member(paired.battle, &"player").slot, B.PARTNER,
			str(_member(paired.battle, &"alex").slot)) > 0.25, "he reads the brothers working together")


func test_hybrid_sergio_reads_as_both_and_stays_uncertain() -> void:
	var kit: VolkovKit = _after(&"phase_ii", func(f: Battle, k: VolkovKit) -> void:
		var s: int = _member(f, &"player").slot
		_feed(k.mind, [_obs(O.ACTED, s, -2, O.TECHNIQUE, {"form": 1}), _obs(O.CONNECTED, s, -2, O.TECHNIQUE, {"magnitude": 2})])
		_feed(k.mind, [_obs(O.ACTED, s, -1, O.CALL), _obs(O.REINFORCE_REQUESTED, s), _obs(O.REINFORCE_ARRIVED, s)]))
	var s: int = _member(kit.battle, &"player").slot
	assert_true(kit.mind.beliefs.weight(s, B.THREAT) > 0.0 and kit.mind.beliefs.weight(s, B.CALLER) > 0.0,
			"a hybrid shows both")
	assert_true(kit.mind.beliefs.peek(s, B.THREAT).state() == "observed"
			and kit.mind.beliefs.peek(s, B.CALLER).state() == "observed", "and he isn't sure of either yet")


func test_a_party_that_switches_styles_shifts_his_read() -> void:
	var fight: Battle = _battle(&"phase_ii")
	var kit: VolkovKit = _kit(fight)
	var s: int = _member(fight, &"player").slot
	var a: int = _member(fight, &"alex").slot
	for i: int in 4:
		_feed(kit.mind, [_obs(O.CONNECTED, s, -2, O.TECHNIQUE, {"magnitude": 3})])
	assert_eq(kit.mind.decision.top_threat(kit.perception.scene(), kit.mind.beliefs), s)
	for i: int in 10:
		_feed(kit.mind, [_obs(O.CONNECTED, a, -2, O.TECHNIQUE, {"magnitude": 3})])
		kit.mind.decide(kit.perception.scene())
	assert_eq(kit.mind.decision.top_threat(kit.perception.scene(), kit.mind.beliefs), a,
			"recent evidence outweighs old: Alex is the threat now")


func test_same_seed_different_party_play_different_fights() -> void:
	var a: Battle = _battle(&"main_story", 1009)
	var log_a: PackedStringArray = _record(a)
	GantryBot.new().play(a, 2000)
	var b: Battle = _battle(&"main_story", 1009)
	var log_b: PackedStringArray = _record(b)
	var bot := GantryBot.new()
	bot.answers = false
	bot.play(b, 2000)
	assert_true(log_a != log_b, "how the party plays changes what he does")


# ---- 8. performance ---------------------------------------------------------------------

func test_decisions_are_fast_and_memory_bounded() -> void:
	var total: int = 0
	var count: int = 0
	var worst: int = 0
	for seed: int in [1000, 1001, 1002]:
		var fight: Battle = _battle(&"all_bonds", seed)
		GantryBot.new().play(fight, 2000)
		var mind: VolkovMind = _kit(fight).mind
		total += mind.total_usec
		count += mind.decisions
		worst = maxi(worst, mind.max_usec)
		assert_true(mind.memory.size() <= VolkovMemory.CAPACITY, "memory bounded")
		assert_true(mind.beliefs.size() <= 4 * VolkovBeliefModel.HYPOTHESES.size() + 16, "beliefs bounded")
		assert_true(mind.trace.size() <= VolkovMind.TRACE_KEEP, "trace bounded")
	var avg: int = total / maxi(count, 1)
	print("  Volkov mind: %d decisions, avg %d us, max %d us" % [count, avg, worst])
	assert_true(count > 20)
	assert_true(avg < 3000, "average decision under 3 ms (%d us)" % avg)
	assert_true(worst < 50000, "worst decision under 50 ms (%d us)" % worst)


# ---- ATB (ADR 0025): repeated interruption is a visible pattern ----------------

func test_he_sees_who_cuts_into_his_windups_and_presses_them_from_ii() -> void:
	var fight: Battle = _battle(&"main_story")
	var boss: Combatant = _boss(fight)
	var darius: Combatant = _member(fight, &"darius")
	var kit: VolkovKit = _kit(fight)
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, darius, boss)
	var hit := BattleAction.Hit.new(boss)
	hit.damage = 5
	hit.interrupted = true
	action.add_hit(hit)
	var seen: Array[VolkovObservation] = kit.perception.observe(action)
	assert_true(seen.any(func(o: VolkovObservation) -> bool: return o.kind == O.CUT_IN), "he saw his move pushed back")
	var h: int = kit.perception.handle_of(darius)
	var mind := VolkovMind.new(7)
	for i: int in 3:
		_feed(mind, [_obs(O.CUT_IN, h, O.SELF)])
	assert_true(mind.beliefs.weight(h, B.CUTS_IN) > 0.0, "a belief built from what he saw")
	var calm := VolkovMind.new(7)
	var view: VolkovScene = kit.perception.scene()
	var s: VolkovScene.Sighting = view.standing().filter(func(x: VolkovScene.Sighting) -> bool: return x.handle == h)[0]
	mind.decision.on_phase(0)
	calm.decision.on_phase(0)
	var calm_i: float = calm.decision._target_value(s, calm.beliefs)
	var before: float = mind.decision._target_value(s, mind.beliefs)
	assert_almost_eq(before, calm_i, 0.001, "in Movement I he only notes it")
	mind.decision.on_phase(1)
	calm.decision.on_phase(1)
	assert_true(mind.decision._target_value(s, mind.beliefs) > before, "from Movement II they are worth more as a target")
	assert_almost_eq(calm.decision._target_value(s, calm.beliefs), calm_i, 0.001, "nobody cut in: nothing changes")


func test_nobody_cutting_in_changes_nothing() -> void:
	var mind := VolkovMind.new(7)
	assert_eq(mind.beliefs.weight(0, B.CUTS_IN), 0.0, "an unseen habit has no belief")
