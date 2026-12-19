class_name BossKit
extends CombatKit
## A boss with several health bars during one fight (ADR 0021). Battle keeps
## the boss standing when a bar breaks ([method hold_knockout]); the kit then
## hands off to the next movement: excess damage is discarded, the old
## phase's queued moves, bonus actions and boss-only buffs go, the next
## phase's stats and moves come in at full health, and the boss waits a full
## turn so the party gets a decision first. Party HP, SP, knockouts, charges,
## timers and items stay as they are.
##
## The kit also keeps the fight's escalation state (it never resets between
## movements): portrait beats, the longest run of boss actions, knockouts by
## character, heal cycles, and a per-phase log the playtest checklist asks
## for. [VolkovKit] decides the turns.

## Work a held windup costs: he waits, ready, until the party answers.
const HOLD_WORK: float = 50.0

## A new movement started ([member phase] is its index).
signal phase_changed(index: int)
## The portrait beat moved on (frame number on both battle sheets).
signal beat_changed(beat: int)
## The party has made no net progress for the phase's stall cycles.
signal stalled(report: Dictionary)

## Index into [member BossKitData.phases].
var phase: int = 0
## Portrait beat now showing (frame number).
var beat: int = 0
## Boss actions in a row with no party action in between, bonuses included.
var streak: int = 0
## Per-phase records: {"title", "turns", "boss_actions", "party_actions",
## "damage_taken", "recovered", "longest_streak", "cycles": [{damage, recovered}]}.
var phase_log: Array[Dictionary] = []
## Knockouts by party character id, all movements.
var knockouts: Dictionary[StringName, int] = {}
## Party skill ids used this fight (for "unused skills").
var used_skills: Dictionary[StringName, bool] = {}
## Damage each party member dealt the boss recently (halves every boss turn).
var recent_damage: Dictionary[Combatant, int] = {}
## True while a stall report is waiting to be shown.
var stall_report: Dictionary = {}
## Boss actions this phase (windups included, holds not).
var phase_actions: int = 0
## Heal cycles in a row without net progress.
var flat_cycles: int = 0

var _beat_step: int = 0
var _turn_health: int = 0
var _cycle_damage: int = 0
var _cycle_recovered: int = 0
var _cycle_start_health: int = -1
## Lines for the next action's presentation (handoffs, beats).
var _queued_lines: PackedStringArray = []
var _holding: bool = false
var _turn_phase: int = 0


func boss() -> BossKitData:
	return data as BossKitData


func phase_data() -> BossPhaseData:
	return boss().phases[phase]


func phase_count() -> int:
	return boss().phases.size()


func is_last_phase() -> bool:
	return phase >= phase_count() - 1


func health_percent() -> int:
	return owner.state.health * 100 / maxi(owner.state.get_max_health(), 1)


func on_battle_start() -> void:
	var start: int = clampi(boss().start_phase, 0, phase_count() - 1)
	_enter(start, null)
	if boss().start_health_percent < 100:
		owner.state.health = maxi(owner.state.get_max_health() * boss().start_health_percent / 100, 1)
		_update_beat(null)


func on_turn_start() -> void:
	_turn_health = owner.state.health
	_turn_phase = phase
	_holding = false
	for who: Combatant in recent_damage.keys():
		if battle.get_current_actor() == owner:
			recent_damage[who] = recent_damage[who] / 2


# ---- the handoff ------------------------------------------------------------

func hold_knockout(action: BattleAction) -> bool:
	if is_last_phase():
		return false
	_close_phase(action)
	_enter(phase + 1, action)
	return true


## Starts movement [param index]. With [param action] (a bar just broke),
## its lines go to that action's presentation.
func _enter(index: int, action: BattleAction) -> void:
	phase = index
	var next: BossPhaseData = phase_data()
	owner.state.data = next.character
	owner.state.health = owner.state.get_max_health()
	owner.state.stamina = owner.state.get_max_stamina()
	owner.commitment = {}
	owner.plan = {}
	owner.bonus_pending = false
	owner.next_is_bonus = false
	owner.staggered = false
	owner.cooldowns.clear()
	# Boss-only patterns go (regeneration, Initiative...); what the party put
	# on him stays.
	owner.clear_statuses(false)
	streak = 0
	phase_actions = 0
	flat_cycles = 0
	_cycle_start_health = -1
	_cycle_damage = 0
	_cycle_recovered = 0
	stall_report = {}
	phase_log.append({"title": next.title, "turns": 0, "boss_actions": 0, "party_actions": 0,
			"damage_taken": 0, "recovered": 0, "longest_streak": 0, "cycles": [] as Array[Dictionary],
			"started_turn": battle.turn_count})
	_beat_step = 0
	if action != null and battle.timeline.has(owner):
		# A visible party decision before the next movement's first move.
		battle.shift_turn(owner, TurnTimeline.MAX_WORK)
	_lines(next.opening_lines, action)
	_set_beat(next.beats[0] if not next.beats.is_empty() else beat, action)
	on_phase_start(action)
	phase_changed.emit(phase)


## Records the movement that just ended and plays its closing lines.
func _close_phase(action: BattleAction) -> void:
	var log: Dictionary = phase_log.back()
	log["turns"] = battle.turn_count - int(log["started_turn"])
	_lines(phase_data().closing_lines, action)
	on_phase_end(action)


## Hook: a movement just started ([param action] is the winning action, or
## null at the start of the fight).
func on_phase_start(_action: BattleAction) -> void:
	pass


## Hook: the party just broke this movement's bar.
func on_phase_end(_action: BattleAction) -> void:
	pass


# ---- portraits and lines ----------------------------------------------------

func _update_beat(action: BattleAction) -> void:
	var p: BossPhaseData = phase_data()
	while _beat_step < p.beat_below_percent.size() and health_percent() < p.beat_below_percent[_beat_step] \
			and _beat_step + 1 < p.beats.size():
		_beat_step += 1
		_set_beat(p.beats[_beat_step], action)


func _set_beat(value: int, action: BattleAction) -> void:
	if value == beat and phase_log.size() > 1:
		return
	beat = value
	var lines: PackedStringArray = phase_data().beat_lines.get(value, PackedStringArray())
	_lines(lines, action)
	beat_changed.emit(beat)


## Adds [param lines] to [param action]'s cut-ins (or keeps them for the
## next action when there is none yet).
func _lines(lines: PackedStringArray, action: BattleAction) -> void:
	for line: String in lines:
		if action == null:
			_queued_lines.append(line)
		else:
			action.cut_ins.append(staging_line(line))


## Lines waiting for the start of the fight (the first movement's opening).
func take_queued_lines() -> PackedStringArray:
	var lines: PackedStringArray = _queued_lines
	_queued_lines = PackedStringArray()
	return lines


## A cut-in for "SPEAKER: text" or plain narration.
static func staging_line(line: String) -> Dictionary:
	var colon: int = line.find(": ")
	var speaker: String = ""
	var text: String = line
	if colon > 0 and line.substr(0, colon).to_upper() == line.substr(0, colon) and not line.begins_with("PLACEHOLDER"):
		speaker = line.substr(0, colon)
		text = line.substr(colon + 2)
	return cut_in(speaker, null, text)


# ---- bookkeeping ------------------------------------------------------------

func on_action(action: BattleAction) -> void:
	var log: Dictionary = phase_log.back()
	var taken: int = 0
	for hit: BattleAction.Hit in action.hits:
		if hit.target == owner and hit.damage > 0:
			taken += hit.damage
			var from: Combatant = hit.source(action)
			if from != null and from.is_party():
				recent_damage[from] = int(recent_damage.get(from, 0)) + hit.damage
	log["damage_taken"] = int(log["damage_taken"]) + taken
	_cycle_damage += taken
	for fallen: Combatant in action.knocked_out:
		if fallen.is_party():
			knockouts[fallen.state.data.id] = int(knockouts.get(fallen.state.data.id, 0)) + 1
	if action.actor.is_party() and action.ability != null:
		used_skills[action.ability.id] = true
	if action.actor == owner and action.is_normal():
		if not _holding:
			streak += 1
			phase_actions += 1
			log["boss_actions"] = int(log["boss_actions"]) + 1
			log["longest_streak"] = maxi(int(log["longest_streak"]), streak)
		# What he got back on his own turn: heals and end-of-turn regeneration.
		var back: int = owner.state.health - _turn_health + taken
		if back > 0 and not owner.is_out() and _turn_phase == phase:
			log["recovered"] = int(log["recovered"]) + back
			_cycle_recovered += back
		_cap_streak(action)
	elif action.actor.is_party() and action.is_normal():
		streak = 0
		log["party_actions"] = int(log["party_actions"]) + 1
	if not owner.is_out():
		_update_beat(action)


## II's cap: after the most actions in a row, the soonest party member
## comes forward and any bonus expires.
func _cap_streak(action: BattleAction) -> void:
	var cap: int = phase_data().max_streak
	if cap <= 0 or streak < cap or owner.is_out():
		return
	owner.bonus_pending = false
	owner.next_is_bonus = false
	var soonest: Combatant = soonest_party()
	if soonest != null:
		battle.shift_turn(soonest, -TurnTimeline.MAX_WORK)
		action.notes.append("%s gets a turn in." % soonest.get_display_name())


## The living party member whose turn comes first.
func soonest_party() -> Combatant:
	for who: Combatant in battle.get_turn_order():
		if who.is_party() and not who.is_out():
			return who
	var living: Array[Combatant] = battle.get_living_party()
	return living[0] if not living.is_empty() else null


## A heal cycle ended (the boss just healed): compare it with the last one.
## Two (the phase's [member BossPhaseData.stall_cycles]) with no net
## progress raise the stall report.
func end_cycle() -> void:
	var cycles: Array = phase_log.back()["cycles"]
	cycles.append({"damage": _cycle_damage, "recovered": _cycle_recovered, "health": owner.state.health})
	if _cycle_start_health >= 0 and owner.state.health >= _cycle_start_health:
		flat_cycles += 1
	else:
		flat_cycles = 0
	_cycle_start_health = owner.state.health
	_cycle_damage = 0
	_cycle_recovered = 0
	var need: int = phase_data().stall_cycles
	if need > 0 and flat_cycles > 0 and flat_cycles % need == 0:
		var dealt: int = 0
		var healed: int = 0
		for i: int in range(maxi(cycles.size() - need, 0), cycles.size()):
			dealt += int(cycles[i]["damage"])
			healed += int(cycles[i]["recovered"])
		stall_report = {"cycles": flat_cycles, "damage": dealt, "recovered": healed,
				"phase": phase_data().title}
		stalled.emit(stall_report)


## Everything the playtest checklist asks to record.
func report() -> Dictionary:
	var unused: PackedStringArray = []
	for member: Combatant in battle.party:
		for skill: AbilityData in member.get_skills():
			if not used_skills.has(skill.id):
				unused.append(String(skill.id))
	phase_log.back()["turns"] = battle.turn_count - int(phase_log.back()["started_turn"])
	return {"phases": phase_log, "knockouts": knockouts, "unused_skills": unused,
			"longest_streak": phase_log.map(func(l: Dictionary) -> int: return int(l["longest_streak"])).max()}


# ---- telegraphs -------------------------------------------------------------

## Announces [param skill] on [param target] (null: everyone, or the
## [param marks] list). It lands on a later turn, once the party has made
## [param need] decisions; the target stays locked.
func telegraph(skill: AbilityData, target: Combatant, notes: PackedStringArray,
		marks: Array[Combatant] = [], need: int = 1, recovery: float = TurnTimeline.QUICK) -> BattleAction:
	var marked: Array[Combatant] = marks.duplicate()
	if marked.is_empty() and target != null:
		marked.append(target)
	owner.commitment = {"ability": skill, "target": target, "at": battle.firearms.party_decisions,
			"need": need, "marks": marked}
	var on: String = "everyone"
	if not marked.is_empty():
		on = " and ".join(marked.map(func(c: Combatant) -> String: return c.get_display_name()))
	notes.insert(0, "%s winds up: %s at %s." % [owner.get_display_name(), skill.display_name, on])
	var action := BattleAction.new(BattleAction.Kind.WINDUP, owner, target)
	action.ability = skill
	action.notes.append_array(notes)
	return battle.finish(action, recovery)


## Who a telegraphed move is aimed at (empty: nothing announced, or
## everyone for an area move).
func marked() -> Array[Combatant]:
	var marks: Array[Combatant] = []
	if not owner.commitment.is_empty():
		marks.assign(owner.commitment.get("marks", []))
	return marks


## The announced move, once it can land: held (a full turn) while the party
## hasn't answered, else [method land]. Null if there's nothing announced.
func follow_through() -> BattleAction:
	if owner.commitment.is_empty():
		return null
	var skill: AbilityData = owner.commitment["ability"]
	var need: int = int(owner.commitment.get("need", 1))
	if battle.firearms.party_decisions < int(owner.commitment["at"]) + need:
		_holding = true
		var hold := BattleAction.new(BattleAction.Kind.WINDUP, owner, owner.commitment.get("target") as Combatant)
		hold.ability = skill
		hold.notes.append("%s holds %s." % [owner.get_display_name(), skill.display_name])
		return battle.finish(hold, HOLD_WORK)
	var commit: Dictionary = owner.commitment
	owner.commitment = {}
	return land(skill, commit.get("target") as Combatant, commit.get("marks", []) as Array)


## Hook: the announced [param skill] lands now on its locked [param target]
## ([param marks]: everyone it named).
func land(skill: AbilityData, target: Combatant, _marks: Array) -> BattleAction:
	return battle.enemy_act(owner, skill, target)


func intent_text() -> String:
	if owner.commitment.is_empty():
		return ""
	var skill: AbilityData = owner.commitment["ability"]
	var marks: Array[Combatant] = marked()
	var on: String = "everyone" if marks.is_empty() else " and ".join(
			marks.map(func(c: Combatant) -> String: return c.get_display_name()))
	return "Winding up %s on %s" % [skill.display_name, on]


func meter_text() -> String:
	return phase_data().title
