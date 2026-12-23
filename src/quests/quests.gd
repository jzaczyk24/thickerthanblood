class_name Quests
extends RefCounted
## The quest log over story flags (ADR 0019). Static helpers on
## [code]GameState[/code]; all data comes from data/quests/*.tres.

const DIR: String = "res://data/quests/"
const PREFIX: String = "quest_"

static var _cache: Array[QuestData] = []


static func get_all() -> Array[QuestData]:
	if _cache.is_empty():
		for file: String in DirAccess.get_files_at(DIR):
			var path: String = DIR + file.trim_suffix(".remap")
			if path.ends_with(".tres"):
				var quest: QuestData = load(path) as QuestData
				if quest != null:
					_cache.append(quest)
		_cache.sort_custom(func(a: QuestData, b: QuestData) -> bool: return String(a.id) < String(b.id))
	return _cache


static func find(id: StringName) -> QuestData:
	for quest: QuestData in get_all():
		if quest.id == id:
			return quest
	return null


static func stage_flag(id: StringName) -> StringName:
	return StringName(PREFIX + String(id))


static func done_flag(id: StringName) -> StringName:
	return StringName(PREFIX + String(id) + "_done")


static func fund_flag(id: StringName) -> StringName:
	return StringName(PREFIX + String(id) + "_fund")


static func stage(id: StringName) -> int:
	var value: Variant = GameState.get_flag(stage_flag(id), 0)
	return int(value) if (value is int or value is float) else 0


static func is_started(id: StringName) -> bool:
	return stage(id) > 0 or is_done(id)


static func is_done(id: StringName) -> bool:
	return GameState.is_flag_set(done_flag(id))


static func is_active(id: StringName) -> bool:
	return is_started(id) and not is_done(id)


## Moves to [param new_stage] (never backwards, never once done).
static func advance(id: StringName, new_stage: int) -> void:
	if is_done(id) or new_stage <= stage(id):
		return
	GameState.set_flag(stage_flag(id), new_stage)


## The current objective, "Done" once finished, "" if never started.
static func objective(id: StringName) -> String:
	var quest: QuestData = find(id)
	if quest == null or not is_started(id):
		return ""
	if is_done(id):
		return "Done"
	var at: int = clampi(stage(id), 1, maxi(quest.objectives.size(), 1)) - 1
	return quest.objectives[at] if at < quest.objectives.size() else ""


## The quest's own money still held (its starting fund until it's spent).
static func fund(id: StringName) -> int:
	var quest: QuestData = find(id)
	if quest == null or not is_started(id):
		return 0
	return int(GameState.get_flag(fund_flag(id), quest.fund_cents))


## Spends quest money on the quest; the player's own money is untouched.
static func spend_fund(id: StringName, cents: int) -> bool:
	if cents < 0 or cents > fund(id):
		return false
	GameState.set_flag(fund_flag(id), fund(id) - cents)
	return true


## Finishes the quest and hands over its rewards, once. Returns what changed.
static func complete(id: StringName) -> PackedStringArray:
	var notes := PackedStringArray()
	var quest: QuestData = find(id)
	if quest == null:
		push_error("no quest %s" % id)
		return notes
	if is_done(id):
		return notes
	if stage(id) == 0:
		GameState.set_flag(stage_flag(id), maxi(quest.objectives.size(), 1))
	GameState.set_flag(done_flag(id))
	notes.append("Side story complete · %s" % quest.title)
	if quest.reward_money > 0:
		GameState.add_money(quest.reward_money)
		notes.append("Received $%d.%02d." % [quest.reward_money / 100, quest.reward_money % 100])
	for item: ItemData in quest.reward_items:
		GameState.party.acquire(item)
		notes.append("Received %s." % item.display_name)
	for flag: StringName in quest.set_flags:
		GameState.set_flag(flag)
	if quest.progression_event != &"":
		notes.append_array(GameState.progression_event(quest.progression_event))
	if quest.achievement != &"":
		Achievements.unlock(quest.achievement)
	return notes


## Started quests for the log: active ones first.
static func journal() -> Array[QuestData]:
	var out: Array[QuestData] = []
	for quest: QuestData in get_all():
		if is_active(quest.id):
			out.append(quest)
	for quest: QuestData in get_all():
		if is_done(quest.id):
			out.append(quest)
	return out
