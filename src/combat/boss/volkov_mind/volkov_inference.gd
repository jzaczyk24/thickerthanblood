class_name VolkovInference
extends RefCounted
## Turns what Volkov saw into evidence for and against his hypotheses (ADR
## 0023). Each rule reads one observation and the bounded memory, never the
## fight. A single sighting gives a belief, never an understanding; things
## that happen together count as weak evidence that they're linked, and
## counterexamples take it back.

const O = preload("res://src/combat/boss/volkov_mind/volkov_observation.gd")
const B = preload("res://src/combat/boss/volkov_mind/volkov_belief_model.gd")

## What he can't learn by watching, by hypothesis (developer view).
const UNKNOWNS: Dictionary = {
	&"evasive": ["what it costs", "how often", "how long it lasts", "what sets it off"],
	&"guardian": ["how many more times", "what it costs", "what makes her step in"],
	&"healer": ["how much is left in the tank", "how much it takes"],
	&"caller": ["who answers", "how long between calls"],
	&"gear_help": ["what the piece actually does"],
	&"braces": ["whether they can do it every time", "what it costs them"],
}
const ALTERNATIVES: Dictionary = {
	&"evasive": ["a trained reflex", "a trick he pays for", "he's reading my windup", "luck"],
	&"guardian": ["standing orders", "instinct", "she was simply close"],
	&"gear_help": ["coincidence", "the person, not the piece"],
	&"threat": ["a lucky one"],
}

## Changes made by the last observation, for the developer trace:
## "who hypothesis +0.80 (why)".
var changes: PackedStringArray = []


## Applies [param seen] to [param model]; marks it contradicted when it
## went against a held belief.
func infer(seen: VolkovObservation, memory: VolkovMemory, model: VolkovBeliefModel) -> void:
	changes.clear()
	match seen.kind:
		O.ACTED:
			_turn(seen, memory, model)
		O.CONNECTED:
			if seen.on == O.SELF:
				_add(model, seen, seen.who, B.THREAT, 0.4 + 0.4 * seen.magnitude + (0.5 if seen.telling else 0.0), "landed on me")
				_add(model, seen, seen.who, B.SUPPORT_ROLE, 0.3 * seen.magnitude, "hits like a lead", false)
			elif seen.who == O.SELF:
				# Only a counterexample to something he already suspects: a hit
				# landing never builds a "can't evade" belief on its own.
				var slippery: VolkovBelief = model.peek(seen.on, B.EVASIVE)
				if slippery != null and slippery.support_count > 0:
					_add(model, seen, seen.on, B.EVASIVE, 0.5, "I caught them clean", false)
				if seen.magnitude <= 1:
					_add(model, seen, seen.on, B.STURDY, 0.3, "took it well")
				elif seen.magnitude >= 3:
					_add(model, seen, seen.on, B.STURDY, 0.4, "it hurt them", false)
					var bracing: VolkovBelief = model.peek(seen.on, B.BRACES)
					if bracing != null and bracing.support_count > 0:
						_add(model, seen, seen.on, B.BRACES, 0.4, "caught them open", false)
		O.MISSED:
			if seen.on == O.SELF:
				_add(model, seen, seen.who, B.THREAT, 0.15, "swung and missed", false)
			elif seen.who == O.SELF:
				_add(model, seen, seen.on, B.EVASIVE, 0.25, "my blow went wide")
		O.EVADED:
			_add(model, seen, seen.who, B.EVASIVE, 1.0, "got out of the way on purpose")
		O.BLOCKED:
			_add(model, seen, seen.who, B.STURDY, 0.6, "took it on the guard")
			_add(model, seen, seen.who, B.BRACES, 1.0, "braced for it")
		O.CUT_IN:
			_add(model, seen, seen.who, B.CUTS_IN, 1.0, "cut into my windup")
			_add(model, seen, seen.who, B.THREAT, 0.2, "disrupts me", false)
		O.RESISTED:
			_add(model, seen, seen.who, B.DISRUPTABLE, 1.0, "shook it off", false)
		O.IMPAIRED:
			if seen.who == O.SELF:
				_add(model, seen, seen.on, B.DISRUPTABLE, 0.5, "it took")
		O.COVERED:
			_add(model, seen, seen.who, B.GUARDIAN, 0.9, "stepped in front of it")
			_add(model, seen, seen.who, B.PARTNER, 0.5, "covers them", true, str(seen.on))
		O.INTERVENED:
			_add(model, seen, seen.who, B.GUARDIAN, 1.2, "acted out of turn to stop it")
			_add(model, seen, seen.who, B.HEALER, 0.4, "kept someone up")
		O.RECOVERED:
			if seen.who >= 0:
				_add(model, seen, seen.who, B.HEALER, 0.5 + 0.3 * seen.magnitude, "patched someone up")
				_add(model, seen, seen.who, B.SUPPORT_ROLE, 0.4, "tends to the others")
		O.BACK_UP:
			if seen.who >= 0:
				_add(model, seen, seen.who, B.HEALER, 1.5, "got someone back on their feet")
				_add(model, seen, seen.who, B.SUPPORT_ROLE, 0.5, "tends to the others")
		O.REINFORCE_REQUESTED:
			_add(model, seen, seen.who, B.CALLER, 1.0, "called for help")
			_add(model, seen, seen.who, B.SUPPORT_ROLE, 0.5, "sends others in")
		O.REINFORCE_ARRIVED:
			_arrival(seen, memory, model)
		O.GEAR_USED:
			pass
		O.GEAR_DESTROYED:
			for b: VolkovBelief in model.all_of(seen.on, B.GEAR_HELP):
				if b.detail == seen.gear:
					b.unknowns = PackedStringArray(["whether it mattered: it's out of the fight"])
		O.GEAR_DENIED:
			_add(model, seen, seen.who, B.GUARDIAN, 0.9, "her care got there before my shot")
			_add(model, seen, seen.who, B.PARTNER, 0.4, "looks after them", true, str(seen.on))
		O.COORDINATED:
			_add(model, seen, seen.who, B.PARTNER, 1.0, "worked a move together", true, str(seen.on))
			_add(model, seen, seen.on, B.PARTNER, 0.6, "worked a move together", true, str(seen.who))


func _turn(seen: VolkovObservation, memory: VolkovMemory, model: VolkovBeliefModel) -> void:
	var who: int = seen.who
	match seen.about:
		O.STRIKE, O.TECHNIQUE, O.AREA:
			_add(model, seen, who, B.SUPPORT_ROLE, 0.35, "went on the attack", false)
		O.TREATMENT:
			_add(model, seen, who, B.SUPPORT_ROLE, 0.8, "treated someone")
		O.SUPPORT:
			_add(model, seen, who, B.SUPPORT_ROLE, 0.6, "set someone up")
		O.GUARD:
			_add(model, seen, who, B.STURDY, 0.25, "guards")
		O.COVER:
			_add(model, seen, who, B.GUARDIAN, 0.7, "stands in front of someone")
		O.ALL_OUT:
			_add(model, seen, who, B.THREAT, 1.0, "went all out")
			_add(model, seen, who, B.SPENDING, 1.5, "spent something big")
		O.ITEM:
			_add(model, seen, who, B.SPENDING, 0.4, "used something up")
		O.CALL:
			_add(model, seen, who, B.SPENDING, 0.5, "spent a favor")
		O.GUN:
			_add(model, seen, who, B.THREAT, 1.5, "went for a gun")
	# The same move again, or something new.
	if seen.form > 0:
		var before: Array[VolkovObservation] = []
		for i: int in range(memory.recent.size() - 2, -1, -1):
			var o: VolkovObservation = memory.recent[i]
			if o.kind == O.ACTED and o.who == who:
				before.append(o)
				break
		if not before.is_empty() and before[0].form > 0:
			if before[0].form == seen.form:
				_add(model, seen, who, B.PREDICTABLE, 0.7, "the same thing again")
			else:
				_add(model, seen, who, B.PREDICTABLE, 0.4, "switched it up", false)


## Help arrived. Whoever called gets the credit; a piece visibly used just
## before gets some, and so does any piece used nearby (correlation, which
## later arrivals can take back).
func _arrival(seen: VolkovObservation, memory: VolkovMemory, model: VolkovBeliefModel) -> void:
	var used: Array[VolkovObservation] = []
	for i: int in range(memory.recent.size() - 1, maxi(memory.recent.size() - 6, -1), -1):
		var o: VolkovObservation = memory.recent[i]
		if o.kind == O.GEAR_USED and o.seq != seen.seq:
			used.append(o)
	for o: VolkovObservation in used:
		_add(model, seen, o.who, B.GEAR_HELP, 1.0 if o.who == seen.who else 0.6,
				"used it, then help came", true, o.gear)
	# Pieces he credited before but weren't used this time.
	for b: VolkovBelief in model.every():
		if b.hypothesis != B.GEAR_HELP or b.support <= 0.0:
			continue
		if not used.any(func(o: VolkovObservation) -> bool: return o.who == b.subject and o.gear == b.detail):
			_add(model, seen, b.subject, B.GEAR_HELP, 0.6, "help came without it", false, b.detail)


func _add(model: VolkovBeliefModel, seen: VolkovObservation, who: int, what: StringName, amount: float, why: String, supports: bool = true,
		detail: String = "") -> void:
	if who < 0 or amount <= 0.0:
		return
	var b: VolkovBelief = model.touch(who, what, detail)
	if b.unknowns.is_empty() and UNKNOWNS.has(what):
		b.unknowns = PackedStringArray(UNKNOWNS[what])
	if b.alternatives.is_empty() and ALTERNATIVES.has(what):
		b.alternatives = PackedStringArray(ALTERNATIVES[what])
	var before: float = b.confidence()
	if b.add(amount, seen.seq, supports):
		seen.contradicted = true
	changes.append("p%d %s%s %s%.2f (%s) conf %.2f->%.2f" % [who, what, ("[%s]" % detail) if detail != "" else "",
			"+" if supports else "-", amount, why, before, b.confidence()])
