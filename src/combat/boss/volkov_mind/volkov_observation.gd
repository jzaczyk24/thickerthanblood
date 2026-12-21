class_name VolkovObservation
extends RefCounted
## One thing Viktor Volkov saw happen (ADR 0023, docs/VOLKOV_MIND.md). Made
## only by [VolkovPerception], the observation gateway. Plain values: who
## (a party handle, never a fighter), what kind of thing, how it went in
## coarse visible terms. No ability ids, numbers from the damage formula,
## resource values, hidden equipment effects or RNG.

## Who: a party handle (their place in the line-up, 0-3), [constant SELF]
## for Volkov, [constant UNSEEN] when nobody visibly caused it.
const SELF: int = -2
const UNSEEN: int = -1

# What kind of thing he saw.
## A party member took their turn ([member about] says what it looked like).
const ACTED: StringName = &"acted"
## A blow landed: theirs on him, or his on them.
const CONNECTED: StringName = &"connected"
## A blow went wide.
const MISSED: StringName = &"missed"
## A blow was deliberately avoided (they saw it coming and weren't there).
const EVADED: StringName = &"evaded"
## A blow landed into a guard.
const BLOCKED: StringName = &"blocked"
## Something meant to hinder them didn't take.
const RESISTED: StringName = &"resisted"
## Someone stepped in front of a blow meant for someone else.
const COVERED: StringName = &"covered"
## Someone acted outside their turn to change what was happening.
const INTERVENED: StringName = &"intervened"
## Someone called for help.
const REINFORCE_REQUESTED: StringName = &"reinforce_requested"
## Help arrived.
const REINFORCE_ARRIVED: StringName = &"reinforce_arrived"
## A worn piece was visibly put to use ([member gear] names it).
const GEAR_USED: StringName = &"gear_used"
## A worn piece was knocked out of the fight.
const GEAR_DESTROYED: StringName = &"gear_destroyed"
## A piece he went for stayed in play: someone's care got there first.
const GEAR_DENIED: StringName = &"gear_denied"
## How badly hurt someone looks changed ([member injury_before] -> [member injury]).
const INJURY: StringName = &"injury"
## Someone was visibly hindered ([member label] names how it looks).
const IMPAIRED: StringName = &"impaired"
## A visible hindrance went away.
const IMPAIRMENT_REMOVED: StringName = &"impairment_removed"
## Someone got health back.
const RECOVERED: StringName = &"recovered"
## Someone went down.
const DOWN: StringName = &"down"
## Someone got back up.
const BACK_UP: StringName = &"back_up"
## Two of them acted together ([member on] is the partner).
const COORDINATED: StringName = &"coordinated"

## Someone cut in and pushed back a move he was holding (ADR 0025).
const CUT_IN: StringName = &"cut_in"

## The whole vocabulary: the gateway emits nothing else.
const KINDS: Array[StringName] = [ACTED, CONNECTED, MISSED, EVADED, BLOCKED, RESISTED, COVERED, INTERVENED,
		REINFORCE_REQUESTED, REINFORCE_ARRIVED, GEAR_USED, GEAR_DESTROYED, GEAR_DENIED, INJURY, IMPAIRED,
		IMPAIRMENT_REMOVED, RECOVERED, DOWN, BACK_UP, COORDINATED, CUT_IN]

# What a turn looked like ([member about] for ACTED).
const STRIKE: StringName = &"strike"
const TECHNIQUE: StringName = &"technique"
const AREA: StringName = &"area"
const TREATMENT: StringName = &"treatment"
const SUPPORT: StringName = &"support"
const HINDER: StringName = &"hinder"
const GUARD: StringName = &"guard"
const COVER: StringName = &"cover"
const ITEM: StringName = &"item"
const CALL: StringName = &"call"
const GUN: StringName = &"gun"
const ALL_OUT: StringName = &"all_out"
const ABOUTS: Array[StringName] = [STRIKE, TECHNIQUE, AREA, TREATMENT, SUPPORT, HINDER, GUARD, COVER, ITEM,
		CALL, GUN, ALL_OUT, &""]

## Order seen in this encounter (1, 2, 3...).
var seq: int = 0
## Turns he has watched go by when it happened.
var turn: int = 0
var kind: StringName = &""
var who: int = UNSEEN
## Who it happened to (a handle, SELF, or UNSEEN).
var on: int = UNSEEN
## What the turn looked like (ACTED), or the move kind for a blow.
var about: StringName = &""
## Same move seen again: a number given the first time a move was seen in
## this encounter (1, 2...); 0 for none. Says "that one again", nothing more.
var form: int = 0
## A worn piece's visible name ("" for none).
var gear: String = ""
## A visible hindrance's look ("Disoriented"), for IMPAIRED and its removal.
var label: String = ""
## Apparent injury, 0 unhurt .. 4 critical, 5 down ([method VolkovPerception.injury_band]).
var injury: int = -1
var injury_before: int = -1
## How big it looked: 0 none, 1 light, 2 solid, 3 heavy.
var magnitude: int = 0
## A clean, telling hit (a critical) - visible as one.
var telling: bool = false
## The observation this one belongs with (a blow's ACTED turn), or 0.
var related: int = 0
## Set by his inference: it went against something he believed.
var contradicted: bool = false


## One line for the developer trace.
func describe() -> String:
	var parts := PackedStringArray(["#%d t%d %s" % [seq, turn, kind]])
	parts.append("who=%s" % _handle(who))
	if on != UNSEEN:
		parts.append("on=%s" % _handle(on))
	if about != &"":
		parts.append(String(about))
	if form > 0:
		parts.append("form%d" % form)
	if gear != "":
		parts.append("gear=" + gear)
	if label != "":
		parts.append("look=" + label)
	if injury >= 0:
		parts.append("injury %d->%d" % [injury_before, injury])
	if magnitude > 0:
		parts.append("size %d" % magnitude)
	if telling:
		parts.append("telling")
	if contradicted:
		parts.append("CONTRADICTS")
	return " ".join(parts)


static func _handle(h: int) -> String:
	return "Volkov" if h == SELF else ("?" if h == UNSEEN else "p%d" % h)
