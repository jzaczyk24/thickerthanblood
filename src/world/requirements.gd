class_name Requirements
extends RefCounted
## Story and progression conditions written as short strings, so neighborhood
## tables, travel destinations and side stories can gate themselves in data
## (ADR 0042). All conditions of a list must hold.
##
## [codeblock]
## some_flag            the flag is set (same as flag:some_flag)
## not_flag:some_flag   the flag is not set
## quest_done:<id>      the side story is finished
## quest_stage:<id>:<n> the side story has reached stage n
## party:<id>           that member is in the party
## level:<n>            Sergio is at least level n
## [/codeblock]

const KINDS: Array[String] = ["flag", "not_flag", "quest_done", "quest_stage", "party", "level"]


static func met(conditions: PackedStringArray) -> bool:
	for condition: String in conditions:
		if not met_one(condition):
			return false
	return true


## One condition. Empty is always met; an unknown kind never is.
static func met_one(condition: String) -> bool:
	if condition == "":
		return true
	var parts: PackedStringArray = condition.split(":")
	if parts.size() == 1:
		return GameState.is_flag_set(StringName(condition))
	match parts[0]:
		"flag":
			return GameState.is_flag_set(StringName(parts[1]))
		"not_flag":
			return not GameState.is_flag_set(StringName(parts[1]))
		"quest_done":
			return Quests.is_done(StringName(parts[1]))
		"quest_stage":
			return parts.size() == 3 and (Quests.is_done(StringName(parts[1]))
					or Quests.stage(StringName(parts[1])) >= int(parts[2]))
		"party":
			return GameState.party.get_member(StringName(parts[1])) != null
		"level":
			return GameState.player.get_level() >= int(parts[1])
	return false


## What is wrong with [param condition]'s spelling, or "".
static func problem(condition: String) -> String:
	var parts: PackedStringArray = condition.split(":")
	if parts.size() == 1:
		return ""
	if not KINDS.has(parts[0]) or parts[1] == "":
		return "unknown condition %s" % condition
	if parts[0] == "quest_stage" and (parts.size() != 3 or not parts[2].is_valid_int()):
		return "quest_stage needs a story and a number: %s" % condition
	if parts[0] == "level" and not parts[1].is_valid_int():
		return "level needs a number: %s" % condition
	if parts[0].begins_with("quest_") and Quests.find(StringName(parts[1])) == null:
		return "unknown story in %s" % condition
	if parts[0] == "party" and not ResourceLoader.exists(GameStateNode.CHARACTER_DIR + parts[1] + ".tres"):
		return "unknown party member in %s" % condition
	return ""
