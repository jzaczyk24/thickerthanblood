class_name VolkovMemory
extends RefCounted
## Volkov's memory of this encounter (ADR 0023): the most recent
## observations, bounded, plus a running summary per person so nothing ever
## rescans a growing log. Lasts through all three movements; a new attempt
## is a new Battle, so a new memory.

## Recent observations kept whole.
const CAPACITY: int = 64

var recent: Array[VolkovObservation] = []
## Observations ever seen (including ones that rolled out of [member recent]).
var total: int = 0
## Per subject handle: "kind" and "kind:about" -> count, plus "last:<kind>"
## -> the seq it was last seen.
var summary: Dictionary[int, Dictionary] = {}
## Who acted first after each of his turns, most recent last (the turn
## order he has watched, nothing forecast).
var next_after_me: PackedInt32Array = []
## When he last saw each person look critical (seq), cleared when they don't.
var critical_since: Dictionary[int, int] = {}
## Blows he took from single strikes or techniques since he last took his
## counter stance.
var blows_since_stance: int = 0
## Times he saw each person cover someone from his attacks this movement.
var covers: int = 0
var _waiting_for_next: bool = false


func remember(seen: VolkovObservation) -> void:
	recent.append(seen)
	total += 1
	if recent.size() > CAPACITY:
		recent.pop_front()
	_count(seen.who, String(seen.kind))
	if seen.about != &"":
		_count(seen.who, "%s:%s" % [seen.kind, seen.about])
	match seen.kind:
		VolkovObservation.ACTED:
			if _waiting_for_next:
				_waiting_for_next = false
				next_after_me.append(seen.who)
				if next_after_me.size() > 6:
					next_after_me = next_after_me.slice(next_after_me.size() - 6)
		VolkovObservation.CONNECTED, VolkovObservation.MISSED:
			if seen.on == VolkovObservation.SELF and seen.about != VolkovObservation.AREA:
				blows_since_stance += 1
		VolkovObservation.COVERED:
			covers += 1
		VolkovObservation.INJURY:
			if seen.injury == 4:
				critical_since[seen.on] = seen.seq
			else:
				critical_since.erase(seen.on)
		VolkovObservation.DOWN:
			critical_since.erase(seen.on)


## His own turn just ended: the next party member to act gets noted.
func my_turn_ended() -> void:
	_waiting_for_next = true


func count(handle: int, key: String) -> int:
	return int(summary.get(handle, {}).get(key, 0))


func last_seen(handle: int, kind: StringName) -> int:
	return int(summary.get(handle, {}).get("last:" + String(kind), 0))


## The most recent observations of [param kind] (newest first), up to [param limit].
func latest(kind: StringName, limit: int = 4) -> Array[VolkovObservation]:
	var found: Array[VolkovObservation] = []
	for i: int in range(recent.size() - 1, -1, -1):
		if recent[i].kind == kind:
			found.append(recent[i])
			if found.size() >= limit:
				break
	return found


func size() -> int:
	return recent.size()


func _count(handle: int, key: String) -> void:
	var row: Dictionary = summary.get(handle, {})
	row[key] = int(row.get(key, 0)) + 1
	summary[handle] = row
	if not key.contains(":"):
		row["last:" + key] = total
