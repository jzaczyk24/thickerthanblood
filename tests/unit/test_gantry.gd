extends TestCase
## Viktor Volkov at Gantry Plaza (ADR 0021, docs/GANTRY.md): the three
## movements, the handoff, his decisions, Sergio's composure, the portraits,
## the score, the staging, the dev selector and presets, and the Gantry rows
## of the playtest checklist in docs/COMBAT_DESIGN.md (docs/GANTRY.md maps
## each row to a test here).

const GENTLEMAN: EquipmentData = preload("res://data/equipment/holster/the_gentlemans_45.tres")
const GLOVES: EquipmentData = preload("res://data/equipment/weapons/grails/the_golden_gloves.tres")
const D: String = "res://data/dialogue/"


func before_each() -> void:
	GameState.reset()


func after_each() -> void:
	MusicManager.clear_section_loop()
	MusicManager.cancel_jump()
	MusicManager.cancel_transition()
	MusicManager.stop(0.0)
	GameState.reset()


# ---- helpers ------------------------------------------------------------------

func _setup(id_: StringName, phase: int = -1, health: int = -1) -> GantrySetup:
	return GantrySetup.build(GantrySetup.load_preset(id_), phase, health)


func _battle(id_: StringName, seed: int = 1000, phase: int = -1, health: int = -1) -> Battle:
	var fight: Battle = _setup(id_, phase, health).make_battle(seed)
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


## One action: the bot's on a party turn, Volkov's on his.
func _step(fight: Battle, bot: GantryBot) -> void:
	if fight.is_player_turn():
		bot.act(fight)
	else:
		fight.run_enemy_turn()


## Plays until it's [param who]'s turn (or the fight ends). True if it is.
func _until_turn(fight: Battle, bot: GantryBot, who: Combatant, limit: int = 400) -> bool:
	for i: int in limit:
		if fight.is_over():
			return false
		if fight.get_current_actor() == who:
			return true
		_step(fight, bot)
	return false


## Plays until Volkov's turn.
func _until_boss(fight: Battle, bot: GantryBot, limit: int = 400) -> bool:
	return _until_turn(fight, bot, _boss(fight), limit)


## A full fight with the bot; returns the battle.
func _play(id_: StringName, seed: int, bot: GantryBot = null) -> Battle:
	var fight: Battle = _battle(id_, seed)
	(bot if bot != null else GantryBot.new()).play(fight, 2000)
	return fight


## A full fight played by one of the sim policies (tests/support/gantry_policy.gd).
func _play_as(id_: StringName, seed: int, policy: String) -> Battle:
	var fight: Battle = _battle(id_, seed)
	GantryPolicy.named(policy).play(fight)
	return fight


## Volkov's decisions in a fight, one line per action.
func _record(fight: Battle) -> PackedStringArray:
	var log := PackedStringArray()
	fight.action_resolved.connect(func(a: BattleAction) -> void:
		if a.actor == _boss(fight) and a.is_normal():
			log.append("%d %s %s" % [fight.turn_count, a.ability.id if a.ability != null else &"attack",
					a.target.get_display_name() if a.target != null else "-"]))
	return log


## Party member [param who] keeps attacking Volkov on their turns until the
## bar breaks or [param limit] actions pass. Returns phase_changed emissions.
func _break_bar(fight: Battle, who: Combatant, skill: AbilityData = null, limit: int = 60) -> int:
	var changes: Array[int] = []
	_kit(fight).phase_changed.connect(func(i: int) -> void: changes.append(i))
	var start: int = _kit(fight).phase
	var bot := GantryBot.new()
	for i: int in limit:
		if fight.is_over() or _kit(fight).phase != start:
			break
		if not _until_turn(fight, bot, who) or _kit(fight).phase != start:
			break
		_boss(fight).state.health = 1
		if skill != null and fight.why_not(skill) == "":
			fight.use_skill(skill, _boss(fight))
		else:
			fight.attack(_boss(fight))
	return changes.size()


# ---- data and the encounter ------------------------------------------------------

func test_three_movements_with_their_own_bars_and_grades() -> void:
	var kit: VolkovKitData = (load(GantrySetup.VOLKOV) as CharacterData).kit as VolkovKitData
	assert_eq(kit.phases.size(), 3)
	assert_eq(kit.phases.map(func(p: BossPhaseData) -> String: return p.title),
			["I · Just Business", "II · Collateral Damage", "III · His Father's Son"])
	var i: StatBlock = kit.phases[0].character.base_stats
	var ii: StatBlock = kit.phases[1].character.base_stats
	var iii: StatBlock = kit.phases[2].character.base_stats
	# I: ATK C, DEF S, SPD B, TEC S+. II: B B S+ S. III: S+ B A A.
	assert_true(i.defense > ii.defense and i.technique > ii.technique and i.attack < ii.attack, "I defends")
	assert_true(ii.speed > i.speed and ii.speed > iii.speed, "II is fastest")
	assert_true(iii.attack > ii.attack and iii.attack > i.attack, "III hits hardest")
	for p: BossPhaseData in kit.phases:
		assert_true(p.character.is_boss and p.character.ignores_morale, "%s boss, ignores morale" % p.id)
		assert_eq(p.character.intelligence_tier, 6)
		assert_true(p.character.traits.has(&"never_surrenders"))
	var encounter: EncounterData = load(GantrySetup.ENCOUNTER)
	assert_true(not encounter.terms_possible, "Volkov refuses terms")
	assert_true(not encounter.restore_music_after, "the score isn't replaced by exploration music")
	assert_eq(encounter.music_cue, &"thicker_than_blood_i_just_business")


func test_volkov_refuses_terms_and_never_surrenders() -> void:
	var fight: Battle = _battle(&"all_bonds")
	assert_true(not fight.can_negotiate(), "no Sit-Down terms at Gantry")
	assert_true(not fight.can_escape, "no ordinary escape: the finale offers the pre-fight save")


func test_presets_load_and_main_story_wears_only_ordinary_gear() -> void:
	var presets: Array[GantryPreset] = GantrySetup.get_presets()
	assert_eq(presets.size(), GantrySetup.ORDER.size(), "every preset loads")
	var setup: GantrySetup = _setup(&"main_story")
	assert_eq(setup.members.size(), 4)
	assert_true(setup.progression == null, "no relationships on the main-story preset")
	for state: CharacterState in setup.members:
		assert_true(state.get_handgun() == null, "%s: empty holster" % state.data.id)
		for item: EquipmentData in state.get_worn():
			assert_true(not item.unique, "%s wears no heirloom, grail or personal weapon (%s)" % [state.data.id, item.id])
	assert_true(setup.members[0].is_unarmed(), "Sergio is bare-handed")


func test_bonds_change_the_party_never_volkov() -> void:
	var plain: GantrySetup = _setup(&"main_story")
	var bonded: GantrySetup = _setup(&"all_bonds")
	assert_true(bonded.progression != null and bonded.progression.all_complete(), "all six bonds complete")
	var a: VolkovKitData = plain.volkov.kit as VolkovKitData
	var b: VolkovKitData = bonded.volkov.kit as VolkovKitData
	for n: int in 3:
		assert_eq(a.phases[n].character.base_stats, b.phases[n].character.base_stats, "identical phase %d" % n)
	assert_eq(a.moves, b.moves)


# ---- winnability ------------------------------------------------------------------

func test_main_story_party_with_ordinary_gear_wins() -> void:
	# A party that answers what Volkov shows (the coordinated policy) wins
	# with ordinary gear. Seeds picked from a run; the rates live in
	# docs/GANTRY_BALANCE.md, not here. Re-picked for the ATB clock (ADR 0037):
	# coordinated play won 15 of seeds 1000-1015.
	for seed: int in [1002, 1004, 1005]:
		var fight: Battle = _play_as(&"main_story", seed, "coordinated")
		assert_eq(fight.outcome, Battle.Outcome.VICTORY, "seed %d" % seed)
		assert_eq(_kit(fight).phase, 2, "won in III")


func test_all_bonds_party_wins_and_has_more_ways_to_answer() -> void:
	var fight: Battle = _play_as(&"all_bonds", 1000, "optimized")
	assert_eq(fight.outcome, Battle.Outcome.VICTORY)


func test_knowing_the_party_beats_mashing_attack_on_the_same_seeds() -> void:
	# Same seeds, same gear: only the decisions differ. Mashing Attack and
	# healing when low loses most of these; answering what he shows wins
	# most of them. Nobody answering means people go down.
	var mashing: int = 0
	var answering: int = 0
	var lost_people: int = 0
	for seed: int in range(1000, 1012):
		var basic: Battle = _play_as(&"main_story", seed, "basic")
		if basic.outcome == Battle.Outcome.VICTORY:
			mashing += 1
		lost_people += _kit(basic).knockouts.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
		GameState.reset()
		if _play_as(&"main_story", seed, "coordinated").outcome == Battle.Outcome.VICTORY:
			answering += 1
		GameState.reset()
	assert_true(answering >= mashing + 6, "answering %d vs mashing %d of 12" % [answering, mashing])
	assert_true(mashing < 6, "mashing Attack mostly loses (%d of 12)" % mashing)
	assert_true(lost_people > 0, "people go down when nobody answers him")


func test_gentlemans_45_in_the_holster_gives_no_passive_benefit() -> void:
	var plain: Battle = _battle(&"main_story", 1002)
	var log_plain: PackedStringArray = _record(plain)
	GantryPolicy.named("coordinated").play(plain)
	GameState.reset()
	var setup: GantrySetup = _setup(&"main_story")
	setup.party.acquire(GENTLEMAN)
	setup.party.equip(setup.members[0], GENTLEMAN, EquipmentData.Slot.HOLSTER)
	var armed: Battle = setup.make_battle(1002)
	armed.start()
	var log_armed: PackedStringArray = _record(armed)
	GantryPolicy.named("coordinated").play(armed)
	assert_eq(armed.outcome, Battle.Outcome.VICTORY, "unarmed and holstered, still a win")
	assert_eq(armed.turn_count, plain.turn_count, "same fight, never drawn")
	assert_eq(log_armed, log_plain, "Volkov's decisions match")


func test_golden_gloves_clear_and_give_one_defense_bypass() -> void:
	var setup: GantrySetup = _setup(&"main_story")
	setup.party.acquire(GLOVES)
	setup.party.equip(setup.members[0], GLOVES)
	assert_true(setup.members[0].get_defense_bypass() > 0, "the gloves are the one source of defense bypass")
	var fight: Battle = setup.make_battle(1002)
	fight.start()
	GantryPolicy.named("coordinated").play(fight)
	assert_eq(fight.outcome, Battle.Outcome.VICTORY)
	setup.party.unequip(setup.members[0], EquipmentData.Slot.WEAPON)
	assert_true(setup.members[0].is_unarmed(), "removed again")


func test_watch_on_either_brother_still_wins() -> void:
	# Seed re-picked for the ATB clock (ADR 0037): 14 of 1000-1015 win.
	var fight: Battle = _play_as(&"main_story_watch", 1002, "coordinated")
	assert_eq(fight.outcome, Battle.Outcome.VICTORY)
	assert_true(fight.get_watch_wearer() != null, "someone wears Ettore's Watch")


func test_legitimate_short_win_stays_possible() -> void:
	# Regression: a three-turn boss win (III at a sliver) is never blocked.
	var fight: Battle = _battle(&"phase_iii", 1000, 2, 1)
	var bot := GantryBot.new()
	var party_turns: int = 0
	while not fight.is_over() and party_turns < 6:
		if fight.is_player_turn():
			party_turns += 1
		_step(fight, bot)
	assert_eq(fight.outcome, Battle.Outcome.VICTORY)
	assert_true(party_turns <= 3, "won in %d party turns" % party_turns)


# ---- the handoff -------------------------------------------------------------------

func test_breaking_a_bar_hands_off_once_and_keeps_the_party() -> void:
	var fight: Battle = _battle(&"main_story")
	var kit: VolkovKit = _kit(fight)
	var bot := GantryBot.new()
	_until_turn(fight, bot, _member(fight, &"darius"))
	var darius: Combatant = _member(fight, &"darius")
	darius.state.health = 30
	var hp: Dictionary = {}
	for c: Combatant in fight.party:
		hp[c] = c.state.stamina
	_boss(fight).add_status(load("res://data/statuses/gantry/volkov_second_opinion.tres"), _boss(fight))
	_boss(fight).bonus_pending = true
	var changes: int = _break_bar(fight, darius)
	assert_eq(changes, 1, "one transition")
	assert_eq(kit.phase, 1)
	var boss: Combatant = _boss(fight)
	assert_eq(boss.state.health, boss.state.get_max_health(), "excess damage discarded, full new bar")
	assert_eq(boss.state.get_max_health(), kit.boss().phases[1].character.base_stats.max_health)
	assert_true(boss.get_buffs().is_empty(), "regeneration and boss buffs cleared")
	assert_true(not boss.bonus_pending and not boss.next_is_bonus, "queued bonus actions cleared")
	assert_true(boss.commitment.is_empty(), "nothing queued from the old phase")
	assert_eq(darius.state.health, 30, "party HP kept")
	assert_true(fight.get_turn_order()[0].is_party(), "a party decision comes before his next move")


func test_a_counter_can_cross_a_bar_once() -> void:
	var fight: Battle = _battle(&"main_story")
	var kit: VolkovKit = _kit(fight)
	var darius: Combatant = _member(fight, &"darius")
	darius.add_status(load("res://data/statuses/kits/you_missed.tres"), darius)
	var changes: Array[int] = []
	kit.phase_changed.connect(func(i: int) -> void: changes.append(i))
	var bot := GantryBot.new()
	for n: int in 40:
		if kit.phase > 0:
			break
		_until_boss(fight, bot)
		_boss(fight).state.health = 1
		darius.add_status(load("res://data/statuses/kits/you_missed.tres"), darius)
		_boss(fight).forced_target = darius
		fight.run_enemy_turn()
	assert_eq(changes.size(), 1, "one transition from a counter on his own turn")
	assert_true(not _boss(fight).is_out(), "still in the fight")


func test_multi_hit_crosses_one_bar_only() -> void:
	var fight: Battle = _battle(&"main_story")
	var sergio: Combatant = _member(fight, &"player")
	var one_two: AbilityData = GantryBot._skill(sergio, &"sergio_one_two")
	assert_eq(_break_bar(fight, sergio, one_two), 1)
	assert_eq(_kit(fight).phase, 1, "II, never skipped to III")


func test_ultimate_crosses_a_bar_once() -> void:
	var fight: Battle = _battle(&"main_story")
	var sergio: Combatant = _member(fight, &"player")
	var changes: Array[int] = []
	_kit(fight).phase_changed.connect(func(i: int) -> void: changes.append(i))
	_until_turn(fight, GantryBot.new(), sergio)
	var skit: SergioKit = sergio.kit as SergioKit
	skit.marks = skit.kit().marks_needed
	_boss(fight).state.health = 1
	if fight.why_no_ultimate() == "":
		fight.use_ultimate(_boss(fight))
		assert_eq(changes.size(), 1, "one transition")
	else:
		fail("ultimate not ready: %s" % fight.why_no_ultimate())


# ---- I · Just Business ---------------------------------------------------------------

func test_i_never_knocks_anyone_out() -> void:
	var fight: Battle = _battle(&"main_story")
	for c: Combatant in fight.party:
		c.state.health = 1
	var bot := GantryBot.new()
	bot.heals = false
	for n: int in 60:
		_step(fight, bot)
		_boss(fight).state.health = _boss(fight).state.get_max_health()
	assert_true(fight.get_living_party().size() == 4, "nobody went down in I")
	assert_eq(_kit(fight).phase, 0)


func test_darius_alex_and_sergio_can_each_clear_i() -> void:
	for id_: StringName in [&"darius", &"alex", &"player"]:
		var fight: Battle = _battle(&"main_story", 1000)
		assert_eq(_break_bar(fight, _member(fight, id_)), 1, "%s broke the first bar" % id_)
		assert_eq(_kit(fight).phase, 1, "%s took it into II" % id_)


func test_contingency_plan_every_third_action_shown_one_ahead() -> void:
	var fight: Battle = _battle(&"main_story")
	var kit: VolkovKit = _kit(fight)
	var log: PackedStringArray = _record(fight)
	var bot := GantryBot.new()
	# Lambdas capture locals by value: keep shared state in a dictionary.
	var seen: Dictionary = {"announced": true, "intent": ""}
	fight.turn_started.connect(func(c: Combatant) -> void:
		if c == _boss(fight):
			seen["intent"] = kit.intent_text())
	fight.action_resolved.connect(func(a: BattleAction) -> void:
		if a.actor == _boss(fight) and a.ability != null and a.ability.id == &"volkov_contingency_plan" \
				and seen["intent"] != "Contingency Plan next":
			seen["announced"] = false)
	while kit.phase == 0 and log.size() < 9 and not fight.is_over():
		_step(fight, bot)
	var heals: Array[int] = []
	for n: int in log.size():
		if log[n].contains("contingency_plan"):
			heals.append(n + 1)
	assert_true(not heals.is_empty(), "he heals when injured")
	for h: int in heals:
		assert_eq(h % 3, 0, "heals on his third, sixth, ninth action")
	assert_true(seen["announced"], "the heal shows one action ahead")


func test_no_back_to_back_cleanses_and_priorities() -> void:
	var fight: Battle = _battle(&"main_story")
	var log: PackedStringArray = _record(fight)
	var bot := GantryBot.new()
	var slowed: StatusData = load("res://data/statuses/kits/slowed.tres")
	while log.size() < 12 and not fight.is_over() and _kit(fight).phase == 0:
		if not fight.is_player_turn():
			_boss(fight).add_status(slowed, fight.party[0])
		_step(fight, bot)
	for n: int in range(1, log.size()):
		assert_true(not (log[n].contains("courtesy") and log[n - 1].contains("courtesy")), "no back-to-back cleanse")
	assert_true(log[0].contains("courtesy") or log[0].contains("posture"), "missing defense first")


func test_underleveled_party_stalls_ten_cycles_without_a_knockout() -> void:
	var fight: Battle = _battle(&"underleveled")
	var kit: VolkovKit = _kit(fight)
	var reports: Array[Dictionary] = []
	kit.stalled.connect(func(r: Dictionary) -> void: reports.append(r))
	var bot := GantryBot.new()
	bot.basic_only = true
	var guard: int = 0
	while (kit.phase_log.back()["cycles"] as Array).size() < 10 and guard < 3000 and not fight.is_over():
		_step(fight, bot)
		guard += 1
	assert_true((kit.phase_log.back()["cycles"] as Array).size() >= 10, "ten heal cycles")
	assert_eq(kit.knockouts.size(), 0, "no knockouts")
	assert_true(not fight.is_over(), "no technically unwinnable loss either")
	assert_true(reports.size() >= 2, "the stall report showed (every two flat cycles)")
	assert_true(int(reports[0]["recovered"]) >= int(reports[0]["damage"]), "damage against recovery")


# ---- II · Collateral Damage --------------------------------------------------------------

func test_ii_untreated_runs_three_or_four_never_five() -> void:
	var longest: int = 0
	for seed: int in [1000, 1001, 1002, 1003]:
		var bot := GantryBot.new()
		bot.answers = false
		var fight: Battle = _battle(&"phase_ii", seed)
		while not fight.is_over() and _kit(fight).phase == 1:
			_step(fight, bot)
		var streak: int = int(_kit(fight).phase_log[0]["longest_streak"])
		assert_true(streak <= 4, "never five (seed %d: %d)" % [seed, streak])
		longest = maxi(longest, streak)
	assert_true(longest >= 3, "three or four in a row untreated (%d)" % longest)


func test_initiative_shows_its_queue_and_stealing_it_changes_the_preview() -> void:
	var fight: Battle = _battle(&"phase_ii")
	var kit: VolkovKit = _kit(fight)
	var bot := GantryBot.new()
	bot.answers = false
	_until_boss(fight, bot)
	var windup: BattleAction = fight.run_enemy_turn()
	assert_eq(windup.kind, BattleAction.Kind.WINDUP, "Initiative is announced first")
	assert_true(" ".join(windup.notes).contains("If it lands:"), "with its projected queue")
	var boss: Combatant = _boss(fight)
	var before: int = fight.get_turn_order().count(boss)
	boss.add_status(load("res://data/statuses/gantry/volkov_initiative.tres"), boss)
	var with_it: int = fight.get_turn_order().count(boss)
	assert_true(with_it > before, "the forecast shows him taking the time")
	boss.remove_status(boss.get_status(&"volkov_initiative"))
	assert_eq(fight.get_turn_order().count(boss), before, "removing the penalty changes the preview back")


func test_follow_through_only_on_debuffed_targets_and_cap_clears_bonus() -> void:
	var fight: Battle = _battle(&"phase_ii", 1001)
	var bot := GantryBot.new()
	bot.answers = false
	var seen: Dictionary = {"bonus_on_clean": false}
	fight.action_resolved.connect(func(a: BattleAction) -> void:
		if a.actor == _boss(fight) and a.ability != null and a.ability.id == &"volkov_follow_through":
			# A knockout clears statuses, so only a target still standing shows
			# whether it was debuffed.
			if a.target != null and not a.target.is_out() \
					and not a.target.statuses.any(func(e: StatusEffect) -> bool: return e.data.harmful) \
					and _boss(fight).next_is_bonus:
				seen["bonus_on_clean"] = true)
	while not fight.is_over() and _kit(fight).phase == 1 and fight.turn_count < 300:
		_step(fight, bot)
		assert_true(_kit(fight).streak <= 4, "never more than four in a row")
	assert_true(not seen["bonus_on_clean"], "no bonus strike on a clean target")


func test_no_time_skips_with_one_party_member_left() -> void:
	var fight: Battle = _battle(&"phase_ii")
	var kit: VolkovKit = _kit(fight)
	for c: Combatant in fight.party.slice(1):
		c.state.health = 0
	fight._collect_knockouts(BattleAction.new(BattleAction.Kind.GUARD, fight.party[0], fight.party[0]))
	fight.party[0].bonus_pending = true
	var log: PackedStringArray = _record(fight)
	var bot := GantryBot.new()
	for n: int in 30:
		if fight.is_over():
			break
		_step(fight, bot)
	assert_true(not "\n".join(log).contains("no_time"), "never cancels the only remaining response window")


# ---- III · His Father's Son -------------------------------------------------------------

## Tina visibly patches [param who] up (what he would have seen earlier).
func _tina_treats(fight: Battle, who: Combatant) -> void:
	var tina: Combatant = _member(fight, &"tina")
	who.state.health = maxi(who.state.health - who.state.get_max_health() / 2, 1)
	_kit(fight)._saw(BattleAction.new(BattleAction.Kind.GUARD, who, who))
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, tina, who)
	action.ability = _skill_of(tina)
	var hit := BattleAction.Hit.new(who)
	hit.healed = fight.heal(who, who.state.get_max_health() / 2)
	action.add_hit(hit)
	_kit(fight)._saw(action)


func _skill_of(c: Combatant) -> AbilityData:
	for skill: AbilityData in c.get_skills():
		if not skill.is_offensive():
			return skill
	return c.get_skills()[0]


func test_iii_marks_who_he_saw_keeping_them_going_and_i_got_you_takes_it() -> void:
	var fight: Battle = _battle(&"phase_iii")
	var kit: VolkovKit = _kit(fight)
	var tina: Combatant = _member(fight, &"tina")
	var sergio: Combatant = _member(fight, &"player")
	var bot := GantryBot.new()
	_tina_treats(fight, _member(fight, &"darius"))
	_tina_treats(fight, _member(fight, &"alex"))
	_until_boss(fight, bot)
	fight.run_enemy_turn()
	assert_true(kit.marked().has(tina), "his first look is at the one he saw patching people up")
	assert_eq(kit.mind.decision.keeper_marked, tina.slot)
	# Alex pulls Sergio forward in the queue; Sergio steps in front of her.
	fight.shift_turn(sergio, -TurnTimeline.MAX_WORK)
	_until_turn(fight, bot, sergio)
	var hits: Array[BattleAction.Hit] = []
	fight.action_resolved.connect(func(a: BattleAction) -> void:
		if a.actor == _boss(fight) and a.ability != null and a.ability.id == &"volkov_neutralize":
			hits.append_array(a.hits))
	for n: int in 40:
		if not hits.is_empty() or fight.is_over():
			break
		_step(fight, bot)
	assert_true(not hits.is_empty(), "Neutralize landed")
	assert_eq(hits[0].target, sergio, "Sergio stepped in")
	assert_eq(hits[0].intercepted_for, tina)


func test_iii_with_nothing_seen_he_has_no_reason_to_single_out_tina() -> void:
	var fight: Battle = _battle(&"phase_iii")
	var kit: VolkovKit = _kit(fight)
	var bot := GantryBot.new()
	bot.heals = false
	_until_boss(fight, bot)
	var tina: Combatant = _member(fight, &"tina")
	var seen_tina_help: bool = kit.mind.beliefs.weight(tina.slot, VolkovBeliefModel.HEALER) > 0.0 \
			or kit.mind.beliefs.weight(tina.slot, VolkovBeliefModel.GUARDIAN) > 0.0
	fight.run_enemy_turn()
	if not seen_tina_help:
		assert_true(not kit.marked().has(tina) or kit.mind.decision.top_threat(kit.perception.scene(),
				kit.mind.beliefs) == tina.slot, "no counter to a capability he hasn't seen")


func test_iii_notices_tina_back_up() -> void:
	var fight: Battle = _battle(&"phase_iii")
	var kit: VolkovKit = _kit(fight)
	var tina: Combatant = _member(fight, &"tina")
	var bot := GantryBot.new()
	bot.answers = false
	kit.mind.decision.keeper_marked = tina.slot
	tina.state.health = 0
	fight._collect_knockouts(BattleAction.new(BattleAction.Kind.GUARD, tina, tina))
	kit._saw(BattleAction.new(BattleAction.Kind.GUARD, tina, tina))
	var hit := BattleAction.Hit.new(tina)
	fight.revive(tina, 40)
	hit.revived = true
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, fight.party[0], tina)
	action.add_hit(hit)
	kit._saw(action)
	_until_boss(fight, bot)
	var next: BattleAction = fight.run_enemy_turn()
	assert_true(kit.marked().has(tina) or next.target == tina, "he reconsiders Tina as soon as she returns")
	assert_true(" ".join(next.notes).contains("notices Tina is back up"), "and it shows")


func test_iii_targets_follow_beliefs_and_leave_out_the_fallen() -> void:
	var fight: Battle = _battle(&"phase_iii")
	var kit: VolkovKit = _kit(fight)
	_tina_treats(fight, _member(fight, &"darius"))
	var view: VolkovScene = kit.perception.scene()
	var tina: Combatant = _member(fight, &"tina")
	assert_eq(kit.mind.decision._best_target(view, kit.mind.beliefs), tina.slot, "the one keeping them going")
	tina.state.health = 0
	fight._collect_knockouts(BattleAction.new(BattleAction.Kind.GUARD, fight.party[0], fight.party[0]))
	view = kit.perception.scene()
	assert_true(not view.standing().any(func(s: VolkovScene.Sighting) -> bool: return s.handle == tina.slot),
			"fallen targets are left out")
	assert_true(kit.mind.decision._best_target(view, kit.mind.beliefs) != tina.slot)


func test_iii_never_heals_never_two_area_moves_and_leaves_recovery() -> void:
	var fight: Battle = _battle(&"phase_iii", 1002)
	var bot := GantryBot.new()
	var moves: Array[AbilityData] = []
	fight.action_resolved.connect(func(a: BattleAction) -> void:
		if a.actor == _boss(fight) and a.ability != null and a.kind != BattleAction.Kind.WINDUP:
			moves.append(a.ability))
	bot.play(fight, 2000)
	for m: AbilityData in moves:
		assert_true(m.target != AbilityData.Target.SELF, "no healing or buffs in III (%s)" % m.id)
	for n: int in range(1, moves.size()):
		assert_true(not (moves[n].target == AbilityData.Target.ALL_ENEMIES and moves[n - 1].target == AbilityData.Target.ALL_ENEMIES),
				"no two area attacks in a row")


func test_last_resort_waits_for_every_living_member() -> void:
	var fight: Battle = _battle(&"phase_iii", 1000, 2, 30)
	var kit: VolkovKit = _kit(fight)
	var bot := GantryBot.new()
	kit.mind.decision.keeper_marked = 0
	_until_boss(fight, bot)
	var windup: BattleAction = fight.run_enemy_turn()
	assert_eq(windup.ability.id, &"volkov_last_resort", "a full visible preparation")
	var decisions: int = fight.firearms.party_decisions
	var living: int = fight.get_living_party().size()
	var seen: Dictionary = {"landed_at": -1}
	fight.action_resolved.connect(func(a: BattleAction) -> void:
		if a.actor == _boss(fight) and a.kind != BattleAction.Kind.WINDUP and a.ability != null \
				and a.ability.id == &"volkov_last_resort":
			seen["landed_at"] = fight.firearms.party_decisions)
	for n: int in 60:
		if int(seen["landed_at"]) >= 0 or fight.is_over():
			break
		_boss(fight).state.health = _boss(fight).state.get_max_health() * 30 / 100
		_step(fight, bot)
	assert_true(int(seen["landed_at"]) >= 0, "Last Resort landed")
	if int(seen["landed_at"]) >= 0:
		assert_true(int(seen["landed_at"]) - decisions >= living, "every living member got a decision first")


func test_composure_in_iii() -> void:
	var fight: Battle = _battle(&"phase_iii")
	var kit: VolkovKit = _kit(fight)
	var sergio: Combatant = _member(fight, &"player")
	assert_true(kit.is_composed(sergio), "His Father's Son in III")
	assert_true(sergio.get_points(&"accuracy") > 0, "more accurate")
	assert_true(sergio.why_immune(load("res://data/statuses/kits/intimidated.tres")) != "", "intimidation bounces off")
	var effect: StatusEffect = sergio.get_status(&"his_fathers_son")
	var turns: int = effect.turns_left
	sergio.tick_statuses()
	assert_eq(sergio.get_status(&"his_fathers_son").turns_left, turns, "never wears off")
	var neutralize: AbilityData = kit.move(&"volkov_neutralize")
	assert_true(kit.strike_percent(sergio, neutralize, {"intercepted": true}) < 0, "stronger interception")
	assert_eq(kit.strike_percent(_member(fight, &"alex"), neutralize, {"intercepted": true}), 0)


func test_composure_pays_sp_for_a_committed_style_change_once_a_turn() -> void:
	var fight: Battle = _battle(&"phase_iii")
	var sergio: Combatant = _member(fight, &"player")
	_until_turn(fight, GantryBot.new(), sergio)
	sergio.state.stamina = 0
	var skit: SergioKit = sergio.kit as SergioKit
	fight.use_signature((skit.style + 1) % skit.kit().styles.size())
	var action: BattleAction = fight.guard()
	assert_true(sergio.state.stamina >= (fight.enemies[0].kit as VolkovKit).vk().composure_sp, "SP back after committing")
	assert_true(" ".join(action.notes).contains("steadies"))


func test_composure_not_before_iii() -> void:
	var fight: Battle = _battle(&"main_story")
	assert_true(not _member(fight, &"player").has_status(&"his_fathers_son"))


func test_every_member_can_land_the_last_hit() -> void:
	for id_: StringName in [&"player", &"alex", &"darius", &"tina"]:
		var fight: Battle = _battle(&"phase_iii", 1000, 2, 1)
		var who: Combatant = _member(fight, id_)
		var bot := GantryBot.new()
		for n: int in 30:
			if fight.is_over():
				break
			_boss(fight).state.health = 1
			if not _until_turn(fight, bot, who):
				break
			_boss(fight).state.health = 1
			fight.attack(_boss(fight))
		assert_eq(fight.outcome, Battle.Outcome.VICTORY, "%s finished it" % id_)
		assert_eq(_boss(fight).state.health, 0, "never reset to 1 HP for a scripted hit")


func test_tina_alone_can_end_it_on_a_counter() -> void:
	var fight: Battle = _battle(&"tina_alone_iii", 1000)
	var tina: Combatant = fight.party[0]
	var knock: AbilityData = GantryBot._skill(tina, &"tina_knock_it_off")
	# His handgun was taken earlier (a disarm): with one foe left he would
	# otherwise draw ("decisive"), and a shot can't be countered.
	_boss(fight).gun_lost = true
	var seen: Dictionary = {"counter": false}
	fight.action_resolved.connect(func(a: BattleAction) -> void:
		if _boss(fight).is_out() and a.actor == _boss(fight):
			seen["counter"] = a.hits.any(func(h: BattleAction.Hit) -> bool: return h.counter))
	for n: int in 60:
		if fight.is_over():
			break
		_boss(fight).state.health = 1
		tina.state.health = tina.state.get_max_health()
		# Her own Golden Hour keeps her up through the swing.
		tina.add_status(load("res://data/statuses/kits/golden_hour.tres"), tina)
		if fight.is_player_turn():
			fight.use_skill(knock) if fight.why_not(knock) == "" else fight.guard()
		else:
			fight.run_enemy_turn()
	assert_eq(fight.outcome, Battle.Outcome.VICTORY)
	assert_true(seen["counter"], "Knock It Off's counter ended the fight")


func test_drawing_first_in_iii_gets_the_quiet_line() -> void:
	var setup: GantrySetup = _setup(&"phase_iii")
	setup.party.acquire(GENTLEMAN)
	setup.party.equip(setup.members[0], GENTLEMAN, EquipmentData.Slot.HOLSTER)
	var fight: Battle = setup.make_battle(1000)
	fight.start()
	var sergio: Combatant = _member(fight, &"player")
	_until_turn(fight, GantryBot.new(), sergio)
	var draw: BattleAction = fight.use_holster(&"draw")
	assert_true(draw != null, "Sergio can draw")
	var lines: Array = draw.cut_ins.map(func(c: Dictionary) -> String: return "%s: %s" % [c["speaker"], c["text"]])
	assert_true(lines.has("VOLKOV: Are you going to use it?"), str(lines))


# ---- escalation and the record ------------------------------------------------------------

func test_escalation_state_persists_across_movements() -> void:
	var fight: Battle = _battle(&"main_story")
	var kit: VolkovKit = _kit(fight)
	var before: int = fight.firearms.state
	var darius: Combatant = _member(fight, &"darius")
	_break_bar(fight, darius)
	_break_bar(fight, darius)
	assert_eq(kit.phase, 2)
	assert_eq(kit.phase_log.size(), 3, "each movement recorded")
	assert_eq(fight.firearms.state, before, "the handoff never rolls escalation")
	assert_eq(kit.beat, 5, "portrait beats run on in order")


func test_report_has_everything_the_checklist_records() -> void:
	var fight: Battle = _play(&"main_story", 1000)
	var report: Dictionary = _kit(fight).report()
	for key: String in ["phases", "knockouts", "unused_skills", "longest_streak"]:
		assert_true(report.has(key), key)
	var first: Dictionary = (report["phases"] as Array)[0]
	for key: String in ["turns", "damage_taken", "recovered", "longest_streak", "cycles"]:
		assert_true(first.has(key), key)
	assert_true(int(first["turns"]) > 0)


func test_same_seed_same_decisions_whatever_the_cursor_or_bag() -> void:
	var a: Battle = _battle(&"main_story", 1004)
	var log_a: PackedStringArray = _record(a)
	GantryBot.new().play(a, 2000)
	var setup: GantrySetup = _setup(&"main_story")
	setup.bag.add(load("res://data/items/chips.tres"), 5)  # unseen inventory
	var b: Battle = setup.make_battle(1004)
	b.start()
	var log_b: PackedStringArray = _record(b)
	var bot := GantryBot.new()
	while not b.is_over() and b.turn_count < 2000:
		if b.is_player_turn():
			# Cursor hovers: previews read no random numbers.
			for skill: AbilityData in b.get_current_actor().get_skills():
				b.preview_turn_order(skill.get_recovery(), skill, _boss(b))
			bot.act(b)
		else:
			b.run_enemy_turn()
	assert_eq(log_b, log_a, "Volkov decides the same")


func test_retry_starts_fresh() -> void:
	var a: Battle = _battle(&"main_story")
	var bot := GantryBot.new()
	for n: int in 40:
		_step(a, bot)
	var b: Battle = _battle(&"main_story")
	assert_eq(_kit(b).phase_actions, 0, "a retry clears the history")
	assert_eq(_kit(b).mind.memory.total, 0, "no memory of the last attempt")
	assert_eq(_kit(b).mind.beliefs.size(), 0, "no beliefs from the last attempt")
	assert_eq(_boss(b).state.health, _boss(b).state.get_max_health())


# ---- portraits, staging and the HUD -------------------------------------------------------

func test_eight_beats_in_order_with_the_right_frames() -> void:
	var kit: VolkovKitData = (load(GantrySetup.VOLKOV) as CharacterData).kit as VolkovKitData
	var beats: Array[int] = []
	for p: BossPhaseData in kit.phases:
		beats.append_array(p.beats)
	assert_eq(beats, [0, 1, 2, 3, 4, 5, 6, 7])
	assert_eq(kit.left_frames.size(), 8)
	assert_true(kit.left_frames[3].ends_with("sergio_battle_03_alex.png"))
	assert_true(kit.right_frames[7].ends_with("volkov_battle_07_desperate.png"))
	for path: String in kit.left_frames + kit.right_frames:
		assert_true(ResourceLoader.exists(path), path)


func test_beats_follow_his_health() -> void:
	var fight: Battle = _battle(&"main_story")
	var kit: VolkovKit = _kit(fight)
	assert_eq(kit.beat, 0, "Composed")
	var boss: Combatant = _boss(fight)
	boss.state.health = boss.state.get_max_health() / 2
	kit.on_action(BattleAction.new(BattleAction.Kind.GUARD, fight.party[0], fight.party[0]))
	assert_eq(kit.beat, 1, "Amused below two thirds")
	boss.state.health = boss.state.get_max_health() / 5
	kit.on_action(BattleAction.new(BattleAction.Kind.GUARD, fight.party[0], fight.party[0]))
	assert_eq(kit.beat, 2, "Irritation below a third")


func test_staging_lines_play_at_the_handoffs() -> void:
	var fight: Battle = _battle(&"main_story")
	var lines: Array[String] = []
	fight.action_resolved.connect(func(a: BattleAction) -> void:
		for c: Dictionary in a.cut_ins:
			lines.append(("%s: %s" % [c["speaker"], c["text"]]) if c["speaker"] != "" else String(c["text"])))
	var darius: Combatant = _member(fight, &"darius")
	_break_bar(fight, darius)
	assert_true(lines.has("Volkov checks the blood on his hand, wipes it off and straightens his tie."), str(lines))
	assert_true(lines.has("ALEX: Sergio."), "Alex calls his name as II starts")
	_break_bar(fight, darius)
	assert_true(lines.has("His eyes stay on her."), "with Tina in the party")


func test_pre_fight_dialogue_is_the_bibles_exchange() -> void:
	for file: String in ["gantry_finale.txt", "gantry_after.txt"]:
		var dialogue: DialogueScript = DialogueScript.load_file(D + file)
		assert_true(dialogue.is_valid(), "\n".join(dialogue.errors))
	var text: String = FileAccess.get_file_as_string(D + "gantry_finale.txt")
	for line: String in ["VOLKOV: Your father had nothing to do with it.", "SERGIO: What was he eating?",
			"VOLKOV (veal): Veal. I believe it was veal.", "SERGIO: Yeah. He liked veal."]:
		assert_true(text.contains(line), line)
	assert_true(ResourceLoader.exists(GantryFinale.ALIASES + "volkov_2002_veal.tres"), "the veal portrait")


func test_hud_shows_bars_portraits_and_targets_in_words() -> void:
	var finale: GantryFinale = load("res://src/levels/gantry/gantry_finale.tscn").instantiate()
	finale.preset = GantrySetup.load_preset(&"phase_iii")
	finale.skip_dialogue = true
	finale.turn_delay = 0.0
	scratch.add_child(finale)
	for n: int in 120:
		if finale.combat != null and finale.combat.boss_hud != null:
			break
		await tree.process_frame
	var hud: BossHud = finale.combat.boss_hud
	assert_true(hud != null, "the Gantry overlay is up")
	hud.drive_music = false
	var portraits: Array[Texture2D] = hud.get_portraits()
	assert_true(portraits[1] != null and portraits[1].resource_path.ends_with("volkov_battle_05_snarl.png"), "III opens on the snarl")
	assert_true(hud._sergio_face.position.x < hud._viktor_face.position.x, "Sergio left, Viktor right (James, GP01)")
	assert_eq(hud._bars.size(), 3, "three health bars")
	assert_eq(hud._bars[0].value, 0.0, "broken bars empty")
	for n: int in 200:
		if not hud.kit.marked().is_empty():
			break
		await tree.process_frame
	hud.refresh()
	var tina: Combatant = _member(finale.combat.battle, &"tina")
	if hud.kit.marked().has(tina):
		assert_true(hud._marks[tina].visible and hud._marks[tina].text == "TARGET", "the warning is a word, not just a color")
		assert_true(hud._intent.text.contains("Neutralize"), hud._intent.text)
	finale.queue_free()


func test_stall_report_offers_a_way_out() -> void:
	var finale: GantryFinale = load("res://src/levels/gantry/gantry_finale.tscn").instantiate()
	finale.preset = GantrySetup.load_preset(&"underleveled")
	finale.skip_dialogue = true
	finale.turn_delay = 0.0
	var results: Array[StringName] = []
	finale.done.connect(func(r: StringName) -> void: results.append(r))
	scratch.add_child(finale)
	for n: int in 120:
		if finale.combat != null and finale.combat.boss_hud != null:
			break
		await tree.process_frame
	var hud: BossHud = finale.combat.boss_hud
	hud.drive_music = false
	await tree.process_frame
	hud._on_stalled({"phase": "I · Just Business", "cycles": 2, "damage": 30, "recovered": 60})
	assert_true(hud.is_stall_showing())
	assert_true(finale.combat.held, "the fight waits")
	assert_true(hud._stall_text.text.contains("30") and hud._stall_text.text.contains("60"), "damage against recovery")
	hud.choose_stall(2)
	assert_eq(results, [&"left"] as Array[StringName], "back to Queens")
	finale.queue_free()


func test_retry_restores_the_pre_fight_state() -> void:
	var finale := GantryFinale.new()
	var state := CharacterState.new(load("res://data/characters/player.tres"))
	state.health = 80
	var bag := Inventory.new()
	var slice: ItemData = load("res://data/items/pizza_slice.tres")
	bag.add(slice, 2)
	finale._take_snapshot([state] as Array[CharacterState], bag)
	state.health = 3
	bag.remove(slice, 2)
	finale.restore_snapshot(bag)
	assert_eq(state.health, 80)
	assert_eq(bag.get_count(slice), 2)
	finale.free()


# ---- score ------------------------------------------------------------------------------

func _music() -> MusicManagerNode:
	var music := MusicManagerNode.new()
	music.settings_path = ""
	scratch.add_child(music)
	music.set_process(false)
	return music


func test_section_loop_holds_a_long_movement() -> void:
	var music: MusicManagerNode = _music()
	music.play(&"thicker_than_blood_iii_his_fathers_son", 0.0)
	var bar: float = music.get_current_cue().get_bar_seconds()
	music.set_section_loop(17, 24)
	for n: int in 600:
		music.advance(0.25)
	assert_true(music.is_playing(&"thicker_than_blood_iii_his_fathers_son"), "never runs out while the phase lasts")
	assert_true(music.get_bar() >= 17 and music.get_bar() <= 24, "inside the hold (bar %d)" % music.get_bar())
	music.jump_to_bar(25)
	music.advance(bar + 0.05)
	assert_true(music.get_bar() >= 25, "victory: the cadence from bar 25")
	assert_true(not music.has_section_loop())


func test_one_leads_into_two_through_its_last_four_bars() -> void:
	var music: MusicManagerNode = _music()
	music.play(&"thicker_than_blood_i_just_business", 0.0)
	music.set_section_loop(5, 12)
	for n: int in 200:
		music.advance(0.25)
	assert_true(music.get_bar() <= 12, "held before the last four bars")
	music.jump_to_bar(13)
	var bar: float = music.get_current_cue().get_bar_seconds()
	music.advance(bar + 0.05)
	assert_true(music.get_bar() >= 13)
	for n: int in 80:
		music.advance(0.25)
	assert_eq(music.get_current_key(), &"thicker_than_blood_ii_collateral_damage", "II follows")


func test_hud_music_follows_the_phases_and_defeat_cancels() -> void:
	MusicManager.set_process(false)
	var finale: GantryFinale = load("res://src/levels/gantry/gantry_finale.tscn").instantiate()
	finale.preset = GantrySetup.load_preset(&"main_story")
	finale.skip_dialogue = true
	finale.turn_delay = 0.0
	scratch.add_child(finale)
	for n: int in 120:
		if finale.combat != null and finale.combat.boss_hud != null:
			break
		await tree.process_frame
	var hud: BossHud = finale.combat.boss_hud
	assert_true(MusicManager.is_playing(&"thicker_than_blood_i_just_business"), "I opens the fight")
	hud._process(0.0)
	assert_true(MusicManager.has_section_loop(), "I's hold is on")
	hud._phase_music(1)
	assert_true(MusicManager.has_pending_jump() or MusicManager.get_bar() >= 13, "I's lead into II from the next bar line")
	hud._on_ended(Battle.Outcome.DEFEAT)
	assert_true(not MusicManager.has_pending_transition() and not MusicManager.has_pending_jump(), "defeat leaves nothing queued")
	finale.queue_free()
	MusicManager.set_process(true)


# ---- development tools ------------------------------------------------------------------

func test_title_has_the_gantry_lab_in_debug_builds() -> void:
	var slices: Script = load("res://src/dev/dev_slices.gd")
	assert_eq((slices.get_script_constant_map()["LABS"] as Dictionary)[&"gantry"], "res://src/debug/gantry_lab.tscn")
	assert_true(ResourceLoader.exists("res://src/debug/gantry_lab.tscn"))


func test_lab_selects_phase_and_preset_reproducibly() -> void:
	var lab: GantryLab = load("res://src/debug/gantry_lab.tscn").instantiate()
	scratch.add_child(lab)
	assert_true(lab.get_rows()[0].begins_with("Preset: Main story"))
	lab.step(1, 3)  # III
	lab.step(0, 1)  # the next preset
	assert_true(lab.get_rows()[1].contains("III"))
	var seed: int = lab.get_seed()
	var finale: GantryFinale = lab.start(0.0)
	assert_eq(finale.preset.seed, seed, "the fight uses the shown seed")
	assert_eq(finale.start_phase, 2)
	for n: int in 120:
		if finale.combat != null and finale.combat.boss_hud != null:
			break
		await tree.process_frame
	assert_eq(finale.combat.boss_hud.kit.phase, 2, "started in III")
	finale.queue_free()
	lab.queue_free()


## The longest lines seen in simulated Gantry fights wrap to three rows, which
## used to run into the movement title (PT08-QA-03).
func test_a_long_action_log_stays_above_the_boss_overlay() -> void:
	var finale: GantryFinale = load("res://src/levels/gantry/gantry_finale.tscn").instantiate()
	finale.preset = GantrySetup.load_preset(&"phase_iii")
	finale.skip_dialogue = true
	finale.turn_delay = 0.0
	scratch.add_child(finale)
	for n: int in 120:
		if finale.combat != null and finale.combat.boss_hud != null:
			break
		await tree.process_frame
	finale.combat.boss_hud.drive_music = false
	var message: Label = finale.combat._message
	var longest: String = "Volkov uses Last Resort. Sergio takes 85 damage. Alex takes 47 damage (critical). Darius takes 50 damage (critical). Tina takes 73 damage. Tina holds on at 1 HP (Rosary). Darius is down. Heat 0. Volkov overcommits: he's open, and his next turn comes later. Tina was ready for it: her turn comes sooner. Emergency Response: Alex holds on at 1 HP."
	var longer: String = "Bonus action. " + longest + " Sergio is down. Alex is down. Tina is down. Golden Hour 5/5."
	for text: String in ["Sergio guards.", longest, longer]:
		finale.combat._show_message(text)
		await tree.process_frame
		assert_eq(message.text, text, "nothing is cut")
		assert_true(message.get_line_count() == message.get_visible_line_count(), "every row shows")
		var bottom: float = message.position.y + message.size.y
		assert_true(bottom <= BossHud.TOP, "%d characters end at %s" % [text.length(), bottom])
	finale.combat._show_message("Sergio guards.")
	assert_eq(message.get_theme_font_size(&"font_size"), 10, "short lines keep the usual size")


## The break's banners sit over the portraits: Alex has to still be there when
## they clear (PT08 closeout).
func test_the_cut_to_alex_waits_for_the_banners() -> void:
	var finale: GantryFinale = load("res://src/levels/gantry/gantry_finale.tscn").instantiate()
	finale.preset = GantrySetup.load_preset(&"phase_ii")
	finale.skip_dialogue = true
	finale.turn_delay = 0.0
	scratch.add_child(finale)
	for n: int in 120:
		if finale.combat != null and finale.combat.boss_hud != null:
			break
		await tree.process_frame
	var hud: BossHud = finale.combat.boss_hud
	hud.drive_music = false
	var sergio: Texture2D = hud.get_portraits()[0]
	finale.combat._show_cut_in({"portrait": null, "speaker": "", "text": "banner"})
	hud._on_phase_changed(2)
	var alex: Texture2D = hud.get_portraits()[0]
	assert_true(alex != sergio, "cut to Alex")
	hud._process(BossHud.ALEX_CUT * 3.0)
	assert_eq(hud.get_portraits()[0], alex, "still Alex behind the banner")
	finale.combat._hide_cut_in()
	hud._process(BossHud.ALEX_CUT + 0.1)
	assert_true(hud.get_portraits()[0] != alex, "then back to Sergio")
