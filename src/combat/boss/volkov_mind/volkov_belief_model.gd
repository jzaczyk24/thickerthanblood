class_name VolkovBeliefModel
extends RefCounted
## Everything Volkov currently believes about the four of them (ADR 0023):
## a set of [VolkovBelief]s by person and hypothesis, created the first time
## evidence touches them. An unobserved capability has no belief at all, so
## nothing can be countered before it's been seen.

# Hypotheses about a person.
## Hurts him: hits that land, hard or telling.
const THREAT: StringName = &"threat"
## Takes blows well: guards, shrugs things off.
const STURDY: StringName = &"sturdy"
## Keeps others going: heals, gets people up.
const HEALER: StringName = &"healer"
## Brings help.
const CALLER: StringName = &"caller"
## Steps in for others, on their turn or not.
const GUARDIAN: StringName = &"guardian"
## Gets out of the way on purpose.
const EVASIVE: StringName = &"evasive"
## Does the same thing again.
const PREDICTABLE: StringName = &"predictable"
## Burning through something: big moves, items.
const SPENDING: StringName = &"spending"
## Can be thrown off: his hindrances take.
const DISRUPTABLE: StringName = &"disruptable"
## Plays a supporting part rather than leading the damage.
const SUPPORT_ROLE: StringName = &"support_role"
## A worn piece matters to how they help (detail: its visible name).
const GEAR_HELP: StringName = &"gear_help"
## Works with a partner (detail: the partner's handle).
const PARTNER: StringName = &"partner"
## Braces for his blows: takes them on the guard instead of eating them.
const BRACES: StringName = &"braces"
## Cuts into his windups (ADR 0037): repeated interruption.
const CUTS_IN: StringName = &"cuts_in"

const HYPOTHESES: Array[StringName] = [THREAT, STURDY, HEALER, CALLER, GUARDIAN, EVASIVE, PREDICTABLE,
		SPENDING, DISRUPTABLE, SUPPORT_ROLE, GEAR_HELP, PARTNER, BRACES, CUTS_IN]

## How much older evidence still counts after each of his turns.
const FADE: float = 0.94

var _beliefs: Dictionary[String, VolkovBelief] = {}


## The belief, made if it doesn't exist yet (for adding evidence).
func touch(subject: int, hypothesis: StringName, detail: String = "") -> VolkovBelief:
	var k: String = _key(subject, hypothesis, detail)
	if not _beliefs.has(k):
		_beliefs[k] = VolkovBelief.new(subject, hypothesis, detail)
	return _beliefs[k]


## The belief, or null if nothing has ever touched it.
func peek(subject: int, hypothesis: StringName, detail: String = "") -> VolkovBelief:
	return _beliefs.get(_key(subject, hypothesis, detail)) as VolkovBelief


## What he acts on, 0 when he has never seen anything of the kind.
func weight(subject: int, hypothesis: StringName, detail: String = "") -> float:
	var b: VolkovBelief = peek(subject, hypothesis, detail)
	return b.weight() if b != null else 0.0


func confidence(subject: int, hypothesis: StringName, detail: String = "") -> float:
	var b: VolkovBelief = peek(subject, hypothesis, detail)
	return b.confidence() if b != null else 0.0


## Every belief about [param subject] with [param hypothesis] (any detail).
func all_of(subject: int, hypothesis: StringName) -> Array[VolkovBelief]:
	var found: Array[VolkovBelief] = []
	for b: VolkovBelief in _beliefs.values():
		if b.subject == subject and b.hypothesis == hypothesis:
			found.append(b)
	return found


func every() -> Array[VolkovBelief]:
	var found: Array[VolkovBelief] = []
	found.assign(_beliefs.values())
	return found


func fade_all() -> void:
	for b: VolkovBelief in _beliefs.values():
		b.fade(FADE)


func size() -> int:
	return _beliefs.size()


func _key(subject: int, hypothesis: StringName, detail: String) -> String:
	return "%d|%s|%s" % [subject, hypothesis, detail]
