class_name LevelCurve
extends Resource
## How much XP each level takes (ADR 0038): one curve for everybody, in
## data/progression/level_curve.tres. Read-only at runtime. Where the list
## ends is where the authored data ends, not an approved level cap.

const PATH: String = "res://data/progression/level_curve.tres"

## Total XP that reaches level 2, 3, 4 and so on, each higher than the last.
## Anything from the first entry that breaks that order on is ignored.
@export var thresholds: Array[int] = []:
	set(value):
		thresholds = value
		_steps = _ordered(value)

## The usable part of [member thresholds].
var _steps: Array[int] = []

static var _default: LevelCurve


## The game's curve; an empty one (everybody stays at level 1) if the file
## is missing.
static func get_default() -> LevelCurve:
	if _default == null:
		_default = load(PATH) as LevelCurve if ResourceLoader.exists(PATH) else null
		if _default == null:
			_default = LevelCurve.new()
	return _default


func get_max_level() -> int:
	return _steps.size() + 1


## The level [param xp] total XP is worth, 1 to [method get_max_level].
func get_level(xp: int) -> int:
	return _steps.bsearch(xp, false) + 1


## Total XP that reaches [param level] (0 for level 1; the last threshold for
## anything past the end).
func get_xp_for(level: int) -> int:
	var index: int = mini(level - 2, _steps.size() - 1)
	return _steps[index] if index >= 0 else 0


## XP still missing for the next level, or 0 at the last one.
func get_xp_to_next(xp: int) -> int:
	var level: int = get_level(xp)
	return 0 if level >= get_max_level() else get_xp_for(level + 1) - maxi(xp, 0)


## How far [param xp] is through its level, 0 to 1 (1 at the last one).
func get_progress(xp: int) -> float:
	var level: int = get_level(xp)
	if level >= get_max_level():
		return 1.0
	var from: int = get_xp_for(level)
	return clampf(float(xp - from) / float(get_xp_for(level + 1) - from), 0.0, 1.0)


static func _ordered(values: Array[int]) -> Array[int]:
	var out: Array[int] = []
	var last: int = 0
	for value: int in values:
		if value <= last:
			push_warning("level curve: threshold %d is out of order; it and the rest are ignored" % value)
			break
		out.append(value)
		last = value
	return out
