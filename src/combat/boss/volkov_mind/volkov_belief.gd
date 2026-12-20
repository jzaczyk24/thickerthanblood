class_name VolkovBelief
extends RefCounted
## One uncertain assessment Volkov holds about one opponent (ADR 0023):
## "Darius has a deliberate evasive technique", "the ChirpTec brings help".
## Evidence for and against, weighted and fading with time, gives a
## strength (how much it's true) and a confidence (how sure he is). Neither
## ever reaches certainty, and neither says how the thing works.

## Evidence it takes to feel sure: confidence = weight / (weight + this).
const SURE_AT: float = 3.0
## Confidence at which he treats it as understood (acts on it with intent).
const UNDERSTOOD: float = 0.45
## Seqs of evidence kept, each way.
const KEEP: int = 6

var subject: int = 0
var hypothesis: StringName = &""
## What it's about, when the hypothesis has an object (a worn piece, a partner).
var detail: String = ""
var support: float = 0.0
var against: float = 0.0
var support_seqs: PackedInt32Array = []
var against_seqs: PackedInt32Array = []
var support_count: int = 0
var against_count: int = 0
var last_seq: int = 0
## Other ways to explain what he saw (for the developer view).
var alternatives: PackedStringArray = []
## What he can't know from watching.
var unknowns: PackedStringArray = []


func _init(who: int, what: StringName, about: String = "") -> void:
	subject = who
	hypothesis = what
	detail = about


## 0..1: how true it looks from the evidence (0 with none).
func strength() -> float:
	return support / (support + against + 1.0)


## 0..1, never 1: how settled the evidence is.
func confidence() -> float:
	var weight: float = support + against
	if weight <= 0.0:
		return 0.0
	return weight / (weight + SURE_AT) * absf(support - against) / weight


## What he acts on: strength, discounted by doubt.
func weight() -> float:
	return strength() * (0.5 + 0.5 * confidence())


## "unobserved", "observed" or "understood".
func state() -> String:
	if support_count + against_count == 0:
		return "unobserved"
	return "understood" if confidence() >= UNDERSTOOD else "observed"


## Adds [param amount] of evidence for (or against) it, seen at [param seq].
## Returns true if this went against a belief he already held.
func add(amount: float, seq: int, supports: bool = true) -> bool:
	var held: bool = strength() >= 0.3 and confidence() >= 0.2
	last_seq = seq
	if supports:
		support += amount
		support_count += 1
		support_seqs.append(seq)
		if support_seqs.size() > KEEP:
			support_seqs = support_seqs.slice(support_seqs.size() - KEEP)
		return false
	against += amount
	against_count += 1
	against_seqs.append(seq)
	if against_seqs.size() > KEEP:
		against_seqs = against_seqs.slice(against_seqs.size() - KEEP)
	return held


## Older evidence counts for less.
func fade(factor: float) -> void:
	support *= factor
	against *= factor


func key() -> String:
	return "%s|%s" % [hypothesis, detail]


func describe(names: Dictionary) -> String:
	var who: String = String(names.get(subject, "p%d" % subject))
	var what: String = String(hypothesis) + (" (%s)" % detail if detail != "" else "")
	var text: String = "%s: %s  strength %.2f, confidence %.2f [%s]  for %d %s, against %d %s" % [
			who, what, strength(), confidence(), state(), support_count, str(support_seqs), against_count,
			str(against_seqs)]
	if not alternatives.is_empty():
		text += "  or: " + "; ".join(alternatives)
	if not unknowns.is_empty():
		text += "  unknown: " + ", ".join(unknowns)
	return text
