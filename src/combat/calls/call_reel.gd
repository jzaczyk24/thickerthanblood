class_name CallReel
extends RefCounted
## The running order for one presentation of a call: shot frames, spoken
## lines and (for Everybody Eats) one contact after another, ready for
## [CallStage]. Every reel ends on an empty step.
##
## A step is a [CallShot] frame plus "shot", "beat" (one skip goes to the
## next beat), "caption" (message line), "line" (a cut-in) and "unread"
## (that line hasn't been shown yet this fight: no skip jumps over it).

const CONVOY: StringName = &"convoy"

var steps: Array[Dictionary] = []

var _beat: int = 0


## Adds [param frames] of [param shot]. [param chained]: one contact among
## several, so its own impact and clear carry no event and it is a beat.
func add_frames(shot: CallShot, frames: Array[Dictionary], chained: bool = false, caption: String = "") -> void:
	if chained:
		_beat += 1
	for frame: Dictionary in frames:
		var step: Dictionary = _step(frame["ms"] as int, &"" if chained else frame["event"] as StringName)
		step["ops"] = frame["ops"]
		step["target_offset"] = Vector2.ZERO if chained else frame["target_offset"]
		step["shot"] = shot
		step["caption"] = caption
		steps.append(step)


## Adds a cut-in, held for [param seconds] with the phone still up.
func add_line(line: Dictionary, seconds: float, unread: bool) -> void:
	if unread:
		_beat += 1
	var step: Dictionary = _step(roundi(seconds * 1000.0))
	step["line"] = line
	step["unread"] = unread
	if not steps.is_empty() and steps[-1]["shot"] != null:
		step["shot"] = steps[-1]["shot"]
		step["ops"] = (steps[-1]["ops"] as Array[Dictionary]).filter(func(op: Dictionary) -> bool:
				return String(op["key"] as StringName).begins_with("phone"))
	steps.append(step)
	if unread:
		_beat += 1


## Everybody Eats: the convoy closes the street and the one combined result
## lands.
func add_convoy() -> void:
	_beat += 1
	steps.append(_step(450, CONVOY))
	steps.append(_step(500, CallShot.IMPACT))
	steps.append(_step(400))


## Closes the reel on an empty step, long enough that the message stays up
## for [param message_seconds]: from the impact, or from the start of a reel
## without one (a phone request).
func close(message_seconds: float) -> void:
	if steps.is_empty() or steps[-1]["event"] != CallShot.CLEAR:
		steps.append(_step(0, CallShot.CLEAR))
	var after: int = 0
	for i: int in range(steps.size() - 2, -1, -1):
		after += steps[i]["ms"] as int
		if steps[i]["event"] == CallShot.IMPACT:
			break
	var last: Dictionary = steps[-1]
	last["ms"] = maxi(last["ms"] as int, roundi(message_seconds * 1000.0) - after)


## Milliseconds from the first step to the end.
func get_length() -> int:
	var total: int = 0
	for step: Dictionary in steps:
		total += step["ms"] as int
	return total


func _step(ms: int, event: StringName = &"") -> Dictionary:
	return {"ms": ms, "event": event, "ops": [] as Array[Dictionary], "target_offset": Vector2.ZERO,
			"shot": null, "beat": _beat, "caption": "", "line": {}, "unread": false}
