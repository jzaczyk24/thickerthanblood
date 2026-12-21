class_name VolkovDecision
extends RefCounted
## Volkov's decision engine (ADR 0023): scores every move he could make now
## against what he sees and believes, under the current movement's
## priorities, and picks one. It returns an intent (a move id and handles);
## the executor in [VolkovKit] makes it happen through the combat rules.
##
## A few things are the movement's fixed shape, from COMBAT_DESIGN.md, and
## read only his own condition: I's Contingency Plan every third action
## while hurt, II keeping Initiative up and its one Field Dressing, III's
## Last Resort once below a third and never two area moves in a row.
## Everything about the four of them comes from beliefs and what's visible.
## Near-equal options are broken with his own seeded generator.

const B = preload("res://src/combat/boss/volkov_mind/volkov_belief_model.gd")

# His moves, by id.
const COURTESY: StringName = &"volkov_professional_courtesy"
const POSTURE: StringName = &"volkov_defensive_posture"
const SECOND_OPINION: StringName = &"volkov_second_opinion"
const SUPPRESSION: StringName = &"volkov_suppression"
const DIVIDE: StringName = &"volkov_divide_and_conquer"
const ASSESSMENT: StringName = &"volkov_assessment"
const CALCULATED_RISK: StringName = &"volkov_calculated_risk"
const DISMISSAL: StringName = &"volkov_dismissal"
const CONTINGENCY: StringName = &"volkov_contingency_plan"
const INITIATIVE: StringName = &"volkov_initiative"
const FIELD_DRESSING: StringName = &"volkov_field_dressing"
const DISORIENTATION: StringName = &"volkov_disorientation"
const INTERRUPTION: StringName = &"volkov_interruption"
const ISOLATION: StringName = &"volkov_isolation"
const NO_TIME: StringName = &"volkov_no_time"
const EXPLOIT: StringName = &"volkov_exploit"
const FOLLOW_THROUGH: StringName = &"volkov_follow_through"
const PRESSURE: StringName = &"volkov_pressure"
const CRACK_SHOT: StringName = &"volkov_crack_shot"
const NEUTRALIZE: StringName = &"volkov_neutralize"
const KILL_ZONE: StringName = &"volkov_kill_zone"
const LAST_RESORT: StringName = &"volkov_last_resort"
const FOLLOW_UP: StringName = &"volkov_follow_up"
const CROSSFIRE: StringName = &"volkov_crossfire"
const BREAKTHROUGH: StringName = &"volkov_breakthrough"
const AREA_MOVES: Array[StringName] = [KILL_ZONE, LAST_RESORT, ISOLATION]

## III's marks are quick: a look, then the swing (work for the windup).
const MARK_WORK: float = 40.0
## Options within this many points of the best are a fair choice.
const NEAR: float = 6.0
## Last Resort below this percent of his bar (III).
const LAST_RESORT_BELOW: int = 34
## Field Dressing below this percent (II, once).
const DRESSING_BELOW: int = 50
## II: how much more a strike on an opening is worth while his Initiative
## runs (he presses the tempo he has).
const PRESS_WITH_TEMPO: float = 10.0
## III: respect for someone he has watched brace for his blows.
const BRACE_RESPECT: float = 60.0
## Phase risk appetite: how much he discounts a single strike at someone he
## believes slips them (I cautious, III committed).
const EVASION_RESPECT: Array[float] = [30.0, 25.0, 12.0]

## Contingency Plan every this many of his actions in I, while hurt (his
## own routine, from his data).
var contingency_every: int = 3
## Crossfire after he's watched this many covers.
var crossfire_after: int = 2
## Actions this movement.
var acts: int = 0
var last_move: StringName = &""
var last_area: bool = false
var dressed: bool = false
var last_resort_used: bool = false
var keeper_marked: int = -1
## Someone he marked in III got back up: reconsider them next.
var back_up: int = -1
## Target value per unit of belief that someone cuts into his windups (II, III).
const CUT_IN_PRESSURE: float = 3.0

var phase: int = 0
## The last decision's full scoring, for the developer view.
var last_candidates: Array[Dictionary] = []


func on_phase(index: int) -> void:
	phase = index
	acts = 0
	last_move = &""
	last_area = false
	dressed = false
	keeper_marked = -1


## True when his next action in I is the heal (shown one action ahead).
func heal_next(me: VolkovScene.Myself) -> bool:
	return phase == 0 and (acts + 1) % contingency_every == 0 and me.health_percent < 100


## The intent for this turn: {"move", "mode", "target", "marks", "work",
## "need", "notes", "utility", "why"}.
func decide(view: VolkovScene, memory: VolkovMemory, model: VolkovBeliefModel, rng: RandomNumberGenerator) -> Dictionary:
	acts += 1
	last_candidates = []
	var forced: Dictionary
	match phase:
		0:
			forced = _rules_i(view)
		1:
			forced = _rules_ii(view)
		_:
			forced = _rules_iii(view, model)
	var chosen: Dictionary = forced
	if chosen.is_empty():
		var options: Array[Dictionary] = []
		match phase:
			0:
				options = _options_i(view, memory, model)
			1:
				options = _options_ii(view, memory, model)
			_:
				options = _options_iii(view, memory, model)
		chosen = _pick(options, rng)
	else:
		last_candidates = [chosen]
	if chosen.is_empty():
		chosen = _intent(DISMISSAL, "act", _anyone(view), 0.0, ["nothing better"])
	last_move = chosen["move"]
	last_area = AREA_MOVES.has(last_move) or chosen["mode"] == "area"
	if phase == 0 and heal_next(view.me):
		(chosen["notes"] as PackedStringArray).append("Next: Contingency Plan.")
	return chosen


## The executor couldn't do it (not legal now): the next best, if any.
func next_best(rejected: Dictionary) -> Dictionary:
	for c: Dictionary in last_candidates:
		if c != rejected and c["move"] != rejected["move"]:
			return c
	return {}


## A new target when the one he locked onto is gone (III's marks).
func repick(view: VolkovScene, model: VolkovBeliefModel, rng: RandomNumberGenerator) -> int:
	return _weighted_target(view, model, rng)


# ---- shared reading of the room ----------------------------------------------

func threat(model: VolkovBeliefModel, h: int) -> float:
	return model.weight(h, B.THREAT)


func keeper(model: VolkovBeliefModel, h: int) -> float:
	return maxf(model.weight(h, B.HEALER), model.weight(h, B.GUARDIAN))


func slips(model: VolkovBeliefModel, h: int) -> float:
	return model.weight(h, B.EVASIVE)


## The person he believes hurts him most (ties: the line-up order).
func top_threat(view: VolkovScene, model: VolkovBeliefModel, exclude: int = -99) -> int:
	var best: int = -1
	var score: float = -1.0
	for s: VolkovScene.Sighting in view.standing():
		if s.handle == exclude:
			continue
		var w: float = threat(model, s.handle)
		if w > score:
			best = s.handle
			score = w
	return best


## Who he expects to move right after him, from the order he's watched.
func expected_next(view: VolkovScene, memory: VolkovMemory) -> Dictionary:
	var counts: Dictionary[int, int] = {}
	var seen: PackedInt32Array = memory.next_after_me.slice(maxi(memory.next_after_me.size() - 4, 0))
	for h: int in seen:
		var s: VolkovScene.Sighting = view.sighting(h)
		if s != null and s.standing:
			counts[h] = int(counts.get(h, 0)) + 1
	var best: int = -1
	for h: int in counts:
		if best < 0 or counts[h] > counts[best]:
			best = h
	return {"who": best, "sure": float(counts.get(best, 0)) / maxf(float(seen.size()), 1.0)}


## Uncertainty: how little he knows about them so far (0 a lot .. 1 nothing).
func doubt(view: VolkovScene, model: VolkovBeliefModel) -> float:
	var total: float = 0.0
	var n: int = 0
	for s: VolkovScene.Sighting in view.standing():
		for what: StringName in [B.THREAT, B.HEALER, B.GUARDIAN]:
			total += 1.0 - model.confidence(s.handle, what)
			n += 1
	return total / maxf(float(n), 1.0)


func _anyone(view: VolkovScene) -> int:
	var living: Array[VolkovScene.Sighting] = view.standing()
	return living[0].handle if not living.is_empty() else -1


# ---- I · Just Business ---------------------------------------------------------

func _rules_i(view: VolkovScene) -> Dictionary:
	if acts % contingency_every == 0 and view.me.health_percent < 100 and view.me.can(CONTINGENCY):
		return _intent(CONTINGENCY, "contingency", -2, 100.0, ["every third action while hurt"])
	return {}


func _options_i(view: VolkovScene, memory: VolkovMemory, model: VolkovBeliefModel) -> Array[Dictionary]:
	var me: VolkovScene.Myself = view.me
	var out: Array[Dictionary] = []
	if me.harmed and last_move != COURTESY:
		out.append(_intent(COURTESY, "act", -2, 80.0, ["clear what they put on me"]))
	if not me.has(&"volkov_posture"):
		out.append(_intent(POSTURE, "act", -2, 70.0, ["my guard is down"]))
	if not me.has(&"volkov_second_opinion"):
		out.append(_intent(SECOND_OPINION, "act", -2, 60.0, ["no regeneration running"]))
	for s: VolkovScene.Sighting in view.standing():
		var t: float = threat(model, s.handle)
		if s.exhaustion < 2 and last_move != SUPPRESSION:
			out.append(_intent(SUPPRESSION, "suppression", s.handle, 38.0 + 30.0 * t,
					["threat %.2f" % t, "not spent (looks %s)" % ["fresh", "winded", "spent"][s.exhaustion]]))
		out.append(_strike_option(DISMISSAL, s, model, 18.0 + 12.0 * t, ["threat %.2f" % t]))
	var first: int = top_threat(view, model)
	var second: int = top_threat(view, model, first)
	if first >= 0 and second >= 0 and last_move != DIVIDE:
		var a: VolkovScene.Sighting = view.sighting(first)
		var b: VolkovScene.Sighting = view.sighting(second)
		if not (a.has_mine(&"volkov_divided") and b.has_mine(&"volkov_divided")):
			var both: float = threat(model, first) + threat(model, second)
			var d: Dictionary = _intent(DIVIDE, "divide", first, 32.0 + 15.0 * both, ["top two threats %.2f" % both])
			d["marks"] = PackedInt32Array([first, second])
			out.append(d)
	if not view.standing().any(func(s: VolkovScene.Sighting) -> bool: return s.has_mine(&"volkov_assessed")) \
			and last_move != ASSESSMENT:
		var unsure: float = doubt(view, model)
		out.append(_intent(ASSESSMENT, "act", -1, 25.0 + 25.0 * unsure, ["what I don't know: %.2f" % unsure]))
	if memory.blows_since_stance >= 2 and not me.has(CALCULATED_RISK) and last_move != CALCULATED_RISK:
		var stance: Dictionary = _intent(CALCULATED_RISK, "stance", -2, 45.0,
				["%d blows since my last stance" % memory.blows_since_stance])
		out.append(stance)
	return _ready(out, me)


# ---- II · Collateral Damage ----------------------------------------------------

func _rules_ii(view: VolkovScene) -> Dictionary:
	var me: VolkovScene.Myself = view.me
	if not me.has(&"volkov_initiative") and me.can(INITIATIVE):
		return _intent(INITIATIVE, "initiative", -1, 100.0, ["keep the initiative"])
	if not dressed and me.health_percent < DRESSING_BELOW and me.can(FIELD_DRESSING):
		dressed = true
		return _intent(FIELD_DRESSING, "field_dressing", -2, 100.0, ["once, below half"])
	return {}


func _options_ii(view: VolkovScene, memory: VolkovMemory, model: VolkovBeliefModel) -> Array[Dictionary]:
	var me: VolkovScene.Myself = view.me
	var out: Array[Dictionary] = []
	var next: Dictionary = expected_next(view, memory)
	var who: int = int(next["who"])
	var sure: float = float(next["sure"])
	if who < 0:
		who = top_threat(view, model)
		sure = 0.25
	var target: VolkovScene.Sighting = view.sighting(who)
	if target != null and target.standing:
		if not target.has_mine(&"volkov_disoriented") and last_move != DISORIENTATION:
			out.append(_intent(DISORIENTATION, "act", who, 45.0 + 25.0 * sure,
					["expect %s next (%.0f%%)" % [target.name, sure * 100.0]]))
		if last_move != INTERRUPTION:
			var shakes: float = model.weight(who, B.DISRUPTABLE)
			var resist: float = 0.0
			var b: VolkovBelief = model.peek(who, B.DISRUPTABLE)
			if b != null:
				resist = b.against / (b.support + b.against + 1.0)
			out.append(_intent(INTERRUPTION, "act", who, 40.0 + 20.0 * sure + 10.0 * shakes - 35.0 * resist,
					["expect %s next" % target.name, "shook it off before %.2f" % resist]))
	var together: float = 0.0
	for s: VolkovScene.Sighting in view.standing():
		for p: VolkovBelief in model.all_of(s.handle, B.PARTNER):
			together = maxf(together, p.weight())
	if together > 0.25 and last_move != ISOLATION and acts % 4 == 0:
		out.append(_intent(ISOLATION, "isolation", -1, 45.0 + 30.0 * together, ["they work together %.2f" % together]))
	# With the tempo his, he cashes in what he set up (balance pass,
	# 2026-12-20): an opening left alone gets hit, hard.
	var pressing: float = PRESS_WITH_TEMPO if me.has(&"volkov_initiative") else 0.0
	for s: VolkovScene.Sighting in view.standing():
		var h: int = s.handle
		var k: float = keeper(model, h)
		if (s.set_up or s.boosts > 0) and view.standing().size() > 1 and last_move != NO_TIME:
			out.append(_intent(NO_TIME, "no_time", h, 50.0, ["visibly set up"]))
		if s.harmed() >= 2:
			out.append(_strike_option(EXPLOIT, s, model, 62.0 + 8.0 * s.harmed() + 10.0 * k + pressing,
					["%d things on them" % s.harmed(), "keeps others going %.2f" % k]))
		if s.harmed() >= 1 and last_move != FOLLOW_THROUGH:
			out.append(_strike_option(FOLLOW_THROUGH, s, model, 56.0 + 8.0 * k + pressing,
					["%d thing(s) on them" % s.harmed()]))
		if memory.count(h, "acted:guard") >= 2 and not s.has_mine(&"volkov_pressured"):
			out.append(_intent(PRESSURE, "act", h, 42.0, ["guards a lot (%d)" % memory.count(h, "acted:guard")]))
		out.append(_strike_option(EXPLOIT, s, model, 20.0 + 10.0 * threat(model, h), ["fallback"]))
	out.append_array(_crack_shots(view, model, 34.0))
	return _ready(out, me)


# ---- III · His Father's Son ----------------------------------------------------

func _rules_iii(view: VolkovScene, model: VolkovBeliefModel) -> Dictionary:
	var me: VolkovScene.Myself = view.me
	var living: Array[VolkovScene.Sighting] = view.standing()
	if keeper_marked < 0 and not living.is_empty():
		var mark: int = _keeper(view, model)
		keeper_marked = mark
		var who: VolkovScene.Sighting = view.sighting(mark)
		return _intent(NEUTRALIZE, "telegraph", mark, 100.0,
				["first mark: who keeps them going (%.2f)" % keeper(model, mark) if keeper(model, mark) > 0.0
				else "first mark: biggest threat (no keeper seen)", who.name], MARK_WORK)
	if back_up >= 0:
		var up: VolkovScene.Sighting = view.sighting(back_up)
		var h: int = back_up
		back_up = -1
		if up != null and up.standing:
			var again: Dictionary = _intent(NEUTRALIZE, "telegraph", h, 100.0, ["they're back up"], MARK_WORK)
			again["line"] = "notices %s is back up." % up.name.get_slice(" ", 0)
			return again
	if not last_resort_used and me.health_percent < LAST_RESORT_BELOW and not last_area and me.can(LAST_RESORT):
		last_resort_used = true
		var lr: Dictionary = _intent(LAST_RESORT, "telegraph", -1, 100.0, ["below a third"])
		lr["need"] = living.size()
		return lr
	return {}


func _options_iii(view: VolkovScene, memory: VolkovMemory, model: VolkovBeliefModel) -> Array[Dictionary]:
	var me: VolkovScene.Myself = view.me
	var out: Array[Dictionary] = []
	var living: Array[VolkovScene.Sighting] = view.standing()
	for s: VolkovScene.Sighting in living:
		if memory.critical_since.has(s.handle) and int(memory.critical_since[s.handle]) < memory.total:
			out.append(_strike_option(FOLLOW_UP, s, model, 62.0, ["looked critical"]))
		if s.guarding:
			out.append(_strike_option(BREAKTHROUGH, s, model, 50.0 + 10.0 * keeper(model, s.handle), ["guarding"]))
	if memory.covers >= crossfire_after and living.size() >= 2 and last_move != CROSSFIRE:
		var first: int = _best_target(view, model)
		var second: int = -1
		var score: float = -1.0
		for s: VolkovScene.Sighting in living:
			var v: float = _target_value(s, model)
			if s.handle != first and v > score:
				second = s.handle
				score = v
		var cf: Dictionary = _intent(CROSSFIRE, "crossfire", first, 58.0, ["%d covers seen" % memory.covers], MARK_WORK)
		cf["marks"] = PackedInt32Array([first, second])
		out.append(cf)
	if not last_area and living.size() >= 2 and acts % 2 == 0:
		out.append(_intent(KILL_ZONE, "telegraph_area", -1, 50.0, ["alternate with a wide swing"], MARK_WORK))
	var pick: int = _best_target(view, model)
	if pick >= 0 and last_move != NEUTRALIZE:
		var s: VolkovScene.Sighting = view.sighting(pick)
		out.append(_intent(NEUTRALIZE, "telegraph", pick, 45.0 + 4.0 * _target_value(s, model) - _respect(model, pick)
				- _brace(model, pick), ["value %.1f" % _target_value(s, model), "braces %.2f" % model.weight(pick, B.BRACES)],
				MARK_WORK))
	for s: VolkovScene.Sighting in living:
		out.append(_strike_option(BREAKTHROUGH, s, model, 22.0 + 3.0 * _target_value(s, model), ["fallback"]))
	out.append_array(_crack_shots(view, model, 30.0))
	return _ready(out, me)


## Who keeps them going, by what he's seen; with nothing seen, the threat.
func _keeper(view: VolkovScene, model: VolkovBeliefModel) -> int:
	var best: int = -1
	var score: float = 0.0
	for s: VolkovScene.Sighting in view.standing():
		var k: float = keeper(model, s.handle)
		if k > score:
			best = s.handle
			score = k
	return best if best >= 0 else top_threat(view, model)


## What dropping someone is worth to him now.
func _target_value(s: VolkovScene.Sighting, model: VolkovBeliefModel) -> float:
	var h: int = s.handle
	var value: float = 1.0 + 6.0 * keeper(model, h) + 3.0 * threat(model, h) + 2.0 * model.weight(h, B.CALLER)
	if s.injury >= 3:
		value += 4.0
	if s.exposed:
		value += 3.0
	# From Movement II he goes after whoever keeps cutting into his windups
	# (ADR 0025): repeated interruption becomes a pattern he answers.
	if phase >= 1:
		value += CUT_IN_PRESSURE * model.weight(h, B.CUTS_IN)
	return value


func _best_target(view: VolkovScene, model: VolkovBeliefModel) -> int:
	var best: int = -1
	var score: float = -999.0
	for s: VolkovScene.Sighting in view.standing():
		var v: float = _target_value(s, model) - _respect(model, s.handle) / 10.0 - _brace(model, s.handle) / 2.0
		if v > score:
			best = s.handle
			score = v
	return best


func _weighted_target(view: VolkovScene, model: VolkovBeliefModel, rng: RandomNumberGenerator) -> int:
	var who: Array[int] = []
	var total: float = 0.0
	var values: Array[float] = []
	for s: VolkovScene.Sighting in view.standing():
		who.append(s.handle)
		var v: float = maxf(_target_value(s, model) - _respect(model, s.handle) / 10.0, 0.5)
		values.append(v)
		total += v
	if who.is_empty():
		return -1
	var roll: float = rng.randf() * total
	for i: int in who.size():
		roll -= values[i]
		if roll <= 0.0:
			return who[i]
	return who.back()


## How much a single strike at [param h] is worth less because he believes
## they slip them (respect for an observed evasion, by phase).
func _respect(model: VolkovBeliefModel, h: int) -> float:
	var b: VolkovBelief = model.peek(h, B.EVASIVE)
	if b == null:
		return 0.0
	return EVASION_RESPECT[mini(phase, 2)] * b.weight()


## III: how much a marked blow at [param h] is worth less because he has
## watched them take his blows on the guard (balance pass, 2026-12-20: he
## stops feeding a wall and goes where the answers aren't).
func _brace(model: VolkovBeliefModel, h: int) -> float:
	return BRACE_RESPECT * model.weight(h, B.BRACES) if phase >= 2 else 0.0


## A single-target move at [param s], marked down if he believes they slip
## blows; while he's still unsure, a cheap one doubles as a test.
func _strike_option(id_: StringName, s: VolkovScene.Sighting, model: VolkovBeliefModel, base: float, why: Array) -> Dictionary:
	var reasons: Array = why.duplicate()
	var score: float = base
	var b: VolkovBelief = model.peek(s.handle, B.EVASIVE)
	if b != null:
		var respect: float = _respect(model, s.handle)
		score -= respect
		reasons.append("expects them to slip it -%.1f" % respect)
		if b.state() == "observed" and id_ in [DISMISSAL, EXPLOIT, BREAKTHROUGH]:
			score += 8.0
			reasons.append("test whether that was luck +8")
	if s.injury >= 3:
		score += 6.0
		reasons.append("looks badly hurt +6")
	return _intent(id_, "act", s.handle, score, reasons)


## Crack Shot at a worn piece he believes matters (never one he has no
## reason to think about).
func _crack_shots(view: VolkovScene, model: VolkovBeliefModel, base: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: VolkovScene.Sighting in view.standing():
		for piece: String in s.gear:
			var b: VolkovBelief = model.peek(s.handle, B.GEAR_HELP, piece)
			if b == null or b.weight() < 0.2:
				continue
			var shot: Dictionary = _intent(CRACK_SHOT, "crack_shot", s.handle, base + 55.0 * b.weight()
					- _respect(model, s.handle), ["%s seems to matter %.2f (%s)" % [piece, b.weight(), b.state()]])
			shot["gear"] = piece
			out.append(shot)
	return out


func _ready(options: Array[Dictionary], me: VolkovScene.Myself) -> Array[Dictionary]:
	return options.filter(func(o: Dictionary) -> bool:
		var info: Dictionary = me.move_info(o["move"])
		return not info.is_empty() and bool(info["ready"]))


## Best first; among the near-best, his own generator decides.
func _pick(options: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	if options.is_empty():
		return {}
	options.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(float(a["utility"]), float(b["utility"])):
			return float(a["utility"]) > float(b["utility"])
		return String(a["move"]) + str(a["target"]) < String(b["move"]) + str(b["target"]))
	last_candidates = options
	var best: float = float(options[0]["utility"])
	var near: Array[Dictionary] = options.filter(func(o: Dictionary) -> bool: return float(o["utility"]) >= best - NEAR)
	if near.size() == 1:
		return near[0]
	var chosen: Dictionary = near[rng.randi_range(0, near.size() - 1)]
	(chosen["why"] as PackedStringArray).append("one of %d near-equal options" % near.size())
	return chosen


func _intent(move: StringName, mode: String, target: int, utility: float, why: Array, work: float = -1.0) -> Dictionary:
	var reasons := PackedStringArray()
	for r: Variant in why:
		reasons.append(str(r))
	return {"move": move, "mode": mode, "target": target, "marks": PackedInt32Array(), "work": work,
			"need": 1, "notes": PackedStringArray(), "line": "", "gear": "", "utility": utility, "why": reasons}
