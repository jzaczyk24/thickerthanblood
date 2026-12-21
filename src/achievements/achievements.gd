class_name Achievements
extends RefCounted
## The achievement list over story flags. [method unlock] works once:
## the flag is the record, so a save and reload never unlocks it again.
## [AchievementToast] announces a flag as it is set.

const DIR: String = "res://data/achievements/"
const PREFIX: String = "achievement_"

static var _cache: Array[AchievementData] = []


static func get_all() -> Array[AchievementData]:
	if _cache.is_empty():
		for file: String in DirAccess.get_files_at(DIR):
			var path: String = DIR + file.trim_suffix(".remap")
			if path.ends_with(".tres"):
				var data: AchievementData = load(path) as AchievementData
				if data != null:
					_cache.append(data)
		_cache.sort_custom(func(a: AchievementData, b: AchievementData) -> bool: return String(a.id) < String(b.id))
	return _cache


static func find(id: StringName) -> AchievementData:
	for data: AchievementData in get_all():
		if data.id == id:
			return data
	return null


static func flag(id: StringName) -> StringName:
	return StringName(PREFIX + String(id))


static func is_unlocked(id: StringName) -> bool:
	return GameState.is_flag_set(flag(id))


## Unlocks [param id]. True only the first time; false if it was already
## unlocked or there is no such achievement.
static func unlock(id: StringName) -> bool:
	if find(id) == null or is_unlocked(id):
		return false
	GameState.set_flag(flag(id))
	return true


static func unlocked_count() -> int:
	var count: int = 0
	for data: AchievementData in get_all():
		if is_unlocked(data.id):
			count += 1
	return count
