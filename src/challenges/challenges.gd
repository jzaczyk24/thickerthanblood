class_name Challenges
extends RefCounted
## The record of optional challenges (ADR 0020), kept in story flags:
##   challenge_<id>_wins     every win, counted or not
##   challenge_<id>_losses   every loss
##   challenge_<id>_done     the first win that met the rules (rewards paid)
## Static helpers over [code]GameState[/code]; data from data/challenges/.

const DIR: String = "res://data/challenges/"
const PREFIX: String = "challenge_"
const COMBAT_SCENE: String = "res://src/combat/combat_scene.tscn"
## The Stag Lodge ring bell, struck once as a card bout opens (STAG_LODGE.md).
const BELL: AudioStream = preload("res://assets/audio/stag_lodge/bell.wav")
const BELL_CUE: StringName = &"stag_lodge_bell"
const BELL_PREFIX: String = "wrestling_"

static var _cache: Array[ChallengeData] = []
## Lines to play when the level loads after a challenge fight.
static var pending := PackedStringArray()
## Set by [code]~ do challenge_<id>[/code]; the NPC starts the fight once
## the conversation closes.
static var requested: StringName = &""


static func get_all() -> Array[ChallengeData]:
	if _cache.is_empty():
		for file: String in DirAccess.get_files_at(DIR):
			var path: String = DIR + file.trim_suffix(".remap")
			if path.ends_with(".tres"):
				var challenge: ChallengeData = load(path) as ChallengeData
				if challenge != null:
					_cache.append(challenge)
		_cache.sort_custom(func(a: ChallengeData, b: ChallengeData) -> bool: return String(a.id) < String(b.id))
	return _cache


static func find(id: StringName) -> ChallengeData:
	for challenge: ChallengeData in get_all():
		if challenge.id == id:
			return challenge
	return null


static func for_encounter(fight: EncounterData) -> ChallengeData:
	if fight == null:
		return null
	for challenge: ChallengeData in get_all():
		if challenge.encounter != null and challenge.encounter.id == fight.id:
			return challenge
	return null


static func wins_flag(id: StringName) -> StringName:
	return StringName(PREFIX + String(id) + "_wins")


static func losses_flag(id: StringName) -> StringName:
	return StringName(PREFIX + String(id) + "_losses")


static func done_flag(id: StringName) -> StringName:
	return StringName(PREFIX + String(id) + "_done")


static func wins(id: StringName) -> int:
	return int(GameState.get_flag(wins_flag(id), 0))


static func losses(id: StringName) -> int:
	return int(GameState.get_flag(losses_flag(id), 0))


static func is_done(id: StringName) -> bool:
	return GameState.is_flag_set(done_flag(id))


## Why it can't be fought yet ("" when it's open). Story requirements only;
## see [method why_not_ready] for what Sergio is carrying.
static func why_locked(id: StringName) -> String:
	var challenge: ChallengeData = find(id)
	if challenge == null:
		return "No such challenge."
	var progression: Progression = GameState.progression
	for tree_id: StringName in challenge.requires_lessons:
		var tree: TrainingData = Progression.find_training(tree_id)
		if tree != null and progression.training_steps(tree_id) < tree.steps - 1:
			return "Finish the %s lessons first." % tree.neighborhood
	for tree_id: StringName in challenge.requires_mastered:
		var tree: TrainingData = Progression.find_training(tree_id)
		if tree != null and not progression.is_trained(tree_id):
			return "Master the %s discipline first." % tree.neighborhood
	for other: StringName in challenge.requires_challenges:
		if not is_done(other):
			var before: ChallengeData = find(other)
			return "Win %s first." % (before.title if before != null else String(other))
	for flag: StringName in challenge.requires_flags:
		if not GameState.is_flag_set(flag):
			return "Not yet."
	if is_done(id) and not challenge.rematch:
		return "Already won."
	return ""


## Why Sergio can't step in as he is ("" when he can): the bout's rules
## about his weapon.
static func why_not_ready(id: StringName) -> String:
	var challenge: ChallengeData = find(id)
	if challenge == null:
		return "No such challenge."
	var weapon: EquipmentData = GameState.player.get_equipped(EquipmentData.Slot.WEAPON)
	if challenge.bare_hands and weapon != null:
		return "Bare hands only: take off the %s." % weapon.display_name
	if challenge.required_family >= 0:
		var family: EquipmentData.Family = challenge.required_family as EquipmentData.Family
		if weapon == null or weapon.family != family:
			return "%s only: equip one first." % EquipmentData.family_name(family)
	return ""


static func can_start(id: StringName) -> bool:
	return why_locked(id) == "" and why_not_ready(id) == ""


## Starts the fight from where the player stands. Returns false (and
## changes nothing) if it can't start. The caller changes the scene.
static func begin(id: StringName, at: Vector2, facing: Vector2) -> bool:
	if not can_start(id):
		return false
	GameState.start_encounter(find(id).encounter, at, facing)
	return true


## Starts the fight a conversation asked for, from [param player]'s spot.
static func begin_requested(tree: SceneTree, player: Node2D) -> bool:
	var id: StringName = requested
	requested = &""
	if id == &"" or player == null:
		return false
	var facing: Vector2 = Vector2.DOWN
	var value: Variant = player.get(&"facing")
	if value is Vector2:
		facing = value
	if not begin(id, player.global_position, facing):
		return false
	if String(id).begins_with(BELL_PREFIX):
		Sfx.play_stream(tree, BELL, BELL_CUE)
	tree.change_scene_to_file.call_deferred(COMBAT_SCENE)
	return true


## Records the result of a challenge fight (from GameState.finish_encounter)
## and pays the first counted win once. [param stats] holds the fight's
## items_used and counters. Lines for the player go to [member pending].
static func on_encounter_finished(fight: EncounterData, won: bool, stats: Dictionary) -> PackedStringArray:
	var notes := PackedStringArray()
	var challenge: ChallengeData = for_encounter(fight)
	if challenge == null:
		return notes
	var id: StringName = challenge.id
	if not won:
		GameState.set_flag(losses_flag(id), losses(id) + 1)
		notes.append("%s · lost." % challenge.title)
		pending = notes
		return notes
	GameState.set_flag(wins_flag(id), wins(id) + 1)
	var broken: String = broken_rule(challenge, stats)
	if broken != "":
		notes.append("%s · the win doesn't count: %s" % [challenge.title, broken])
	elif not is_done(id):
		notes.append_array(challenge.win_lines)
		notes.append_array(_reward(challenge))
	else:
		notes.append("%s · rematch won." % challenge.title)
		if challenge.rematch_money > 0:
			GameState.add_money(challenge.rematch_money)
			notes.append(_money_line(challenge.rematch_money))
	pending = notes
	return notes


## The rule a won fight broke ("" if none): the counts only the fight knows.
static func broken_rule(challenge: ChallengeData, stats: Dictionary) -> String:
	var used: int = int(stats.get("items_used", 0))
	var counters: int = int(stats.get("counters", 0))
	if challenge.encounter != null and challenge.encounter.no_items and used > 0:
		return "no items."
	if used < challenge.min_items_used:
		return "use at least %d item%s." % [challenge.min_items_used, "" if challenge.min_items_used == 1 else "s"]
	if counters < challenge.min_counters:
		return "land at least %d counters." % challenge.min_counters
	return ""


static func _reward(challenge: ChallengeData) -> PackedStringArray:
	var notes := PackedStringArray()
	GameState.set_flag(done_flag(challenge.id))
	notes.append("Challenge complete · %s" % challenge.title)
	for tree_id: StringName in challenge.training:
		notes.append_array(GameState.progression.add_training(tree_id, 1))
	GameState.record_unlocks(notes)
	if challenge.reward_money > 0:
		GameState.add_money(challenge.reward_money)
		notes.append(_money_line(challenge.reward_money))
	GameState.award_xp(GameState.get_encounter_fighters(challenge.encounter), challenge.reward_xp)
	for item: ItemData in challenge.reward_items:
		GameState.award_item(item)
		notes.append("Received %s." % item.display_name)
	for flag: StringName in challenge.set_flags:
		GameState.set_flag(flag)
	if challenge.progression_event != &"":
		var event_notes: PackedStringArray = GameState.progression_event(challenge.progression_event)
		GameState.record_unlocks(event_notes)
		notes.append_array(event_notes)
	return notes


static func _money_line(cents: int) -> String:
	return "Received $%d.%02d." % [cents / 100, cents % 100]


## The lines waiting after a challenge fight, once.
static func take_pending() -> PackedStringArray:
	var out: PackedStringArray = pending
	pending = PackedStringArray()
	return out


static func done_count() -> int:
	var count: int = 0
	for challenge: ChallengeData in get_all():
		if is_done(challenge.id):
			count += 1
	return count


## One line per challenge for the log: title, where, record and state.
static func journal() -> PackedStringArray:
	var out := PackedStringArray()
	for challenge: ChallengeData in get_all():
		var state: String
		if is_done(challenge.id):
			state = "Won" + (" · rematch open" if challenge.rematch else "")
		else:
			var locked: String = why_locked(challenge.id)
			state = "Open" if locked == "" else "Locked"
		var record: String = "%d-%d" % [wins(challenge.id), losses(challenge.id)]
		out.append("%s (%s) · %s · %s" % [challenge.title, challenge.neighborhood, record, state])
	return out
