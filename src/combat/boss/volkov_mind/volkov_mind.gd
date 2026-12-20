class_name VolkovMind
extends RefCounted
## Viktor Volkov's intelligence (ADR 0023, docs/VOLKOV_MIND.md): memory,
## inference, beliefs and decisions, fed only [VolkovObservation]s and
## [VolkovScene]s by the gateway ([VolkovPerception]) and answered with
## intents the executor ([VolkovKit]) carries out. Holds no reference to the
## fight, a fighter, the party's states, the bag or any singleton.
##
## The developer trace records what it saw, what it came to believe, every
## option it weighed and why it chose. Recording never changes a decision.

## Decisions kept in the trace.
const TRACE_KEEP: int = 300

var memory: VolkovMemory = VolkovMemory.new()
var beliefs: VolkovBeliefModel = VolkovBeliefModel.new()
var inference: VolkovInference = VolkovInference.new()
var decision: VolkovDecision = VolkovDecision.new()
## His own generator for near-equal choices (seeded per encounter).
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Display names by handle (for the trace).
var names: Dictionary[int, String] = {}
## Developer trace: one entry per observation batch and decision:
## {"kind": "saw"|"chose"|"rejected"|"phase", ...}.
var trace: Array[Dictionary] = []
## Microseconds spent on the last decision and the most so far.
var last_usec: int = 0
var max_usec: int = 0
var total_usec: int = 0
var decisions: int = 0


func _init(seed_value: int) -> void:
	rng.seed = seed_value


## The gateway's report of one resolved action.
func observe(seen: Array[VolkovObservation]) -> void:
	if seen.is_empty():
		return
	var lines := PackedStringArray()
	var changed := PackedStringArray()
	for o: VolkovObservation in seen:
		memory.remember(o)
		inference.infer(o, memory, beliefs)
		changed.append_array(inference.changes)
		lines.append(o.describe())
	_log({"kind": "saw", "lines": lines, "changes": changed})


## A new movement: same memory, same beliefs, new priorities.
func on_phase(index: int) -> void:
	decision.on_phase(index)
	_log({"kind": "phase", "phase": index, "memory": memory.size(), "beliefs": beliefs.size()})


## His turn: an intent for the executor.
func decide(view: VolkovScene) -> Dictionary:
	var start: int = Time.get_ticks_usec()
	for s: VolkovScene.Sighting in view.opponents:
		names[s.handle] = s.name
	var intent: Dictionary = decision.decide(view, memory, beliefs, rng)
	memory.my_turn_ended()
	beliefs.fade_all()
	last_usec = Time.get_ticks_usec() - start
	max_usec = maxi(max_usec, last_usec)
	total_usec += last_usec
	decisions += 1
	var options := PackedStringArray()
	for c: Dictionary in decision.last_candidates.slice(0, 8):
		options.append("%6.1f %s -> %s: %s" % [c["utility"], c["move"], _name(int(c["target"])), ", ".join(c["why"])])
	_log({"kind": "chose", "phase": decision.phase, "move": intent["move"], "target": _name(int(intent["target"])),
			"why": ", ".join(intent["why"]), "options": options, "usec": last_usec, "memory": memory.size(),
			"beliefs": beliefs.size()})
	return intent


## The executor couldn't carry it out: the next best (or empty).
func rejected(intent: Dictionary) -> Dictionary:
	_log({"kind": "rejected", "move": intent["move"], "target": _name(int(intent["target"]))})
	return decision.next_best(intent)


func heal_next(view: VolkovScene) -> bool:
	return decision.heal_next(view.me)


func repick(view: VolkovScene) -> int:
	return decision.repick(view, beliefs, rng)


## Someone he marked in III got back up.
func noticed_back_up(handle: int) -> void:
	if decision.phase == 2 and decision.keeper_marked == handle:
		decision.back_up = handle


## Is there a decisive advantage in what he sees (one left, or every one of
## them looking badly hurt)? The gun is only ever a thought, never a reflex.
func sees_decisive_advantage(view: VolkovScene) -> bool:
	var living: Array[VolkovScene.Sighting] = view.standing()
	if living.is_empty():
		return false
	return living.size() == 1 or living.all(func(s: VolkovScene.Sighting) -> bool: return s.injury >= 3)


# ---- developer view -------------------------------------------------------------

## Current beliefs, strongest first.
func belief_lines() -> PackedStringArray:
	var all: Array[VolkovBelief] = beliefs.every()
	all.sort_custom(func(a: VolkovBelief, b: VolkovBelief) -> bool: return a.weight() > b.weight())
	var lines := PackedStringArray()
	for b: VolkovBelief in all:
		lines.append(b.describe(names))
	return lines


## The whole trace as text (reproducible: same seed, same actions, same text
## apart from the timings).
func trace_text(with_timing: bool = false) -> String:
	var lines := PackedStringArray()
	for e: Dictionary in trace:
		match String(e["kind"]):
			"saw":
				for l: String in e["lines"]:
					lines.append("  saw " + l)
				for c: String in e["changes"]:
					lines.append("      " + c)
			"phase":
				lines.append("== movement %d (memory %d, beliefs %d)" % [int(e["phase"]) + 1, e["memory"], e["beliefs"]])
			"chose":
				lines.append("> %s -> %s  (%s)%s" % [e["move"], e["target"], e["why"],
						("  %d us" % e["usec"]) if with_timing else ""])
				for o: String in e["options"]:
					lines.append("    " + o)
			"rejected":
				lines.append("  x %s -> %s not possible" % [e["move"], e["target"]])
	return "\n".join(lines)


func _name(h: int) -> String:
	if h == -2:
		return "himself"
	if h < 0:
		return "-"
	return names.get(h, "p%d" % h)


func _log(entry: Dictionary) -> void:
	trace.append(entry)
	if trace.size() > TRACE_KEEP:
		trace.pop_front()
