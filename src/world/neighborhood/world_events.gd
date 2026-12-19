class_name WorldEvents
extends RefCounted
## What [code]~ do <event>[/code] means in neighborhood dialogue (ADR 0019).
## [Npc] forwards every event it doesn't handle itself (open_shop) here.
## Events run as the conversation reaches them, so a flag one sets can
## steer the very next line ([code]~ do check_coffee_round[/code] then
## [code][if summit_has_coffee] -> hand_over[/code]).
##
## Returns lines for the player (what they got or gave), shown as
## narration when the conversation ends.

const COFFEE: String = "res://data/items/blue_paper_coffee.tres"
const MISSING_DELIVERY: String = "res://data/items/quest/missing_delivery.tres"
## The lawn chair summit drinks one each.
const SUMMIT_ROUND: int = 3
const SUMMIT_PACKAGE_LOOT: StringName = &"summit_package"
const Q14_COMPLAINTS: int = 3
## Separate visits to the stop before the lift is offered (stands in for
## "one Saturday" until the game has a calendar).
const Q14_VISITS_BEFORE_LIFT: int = 3

## Flags that only code sets, which dialogue may still read. The dialogue
## tests accept these (and any quest_ flag) without a matching ~ set.
const CODE_FLAGS: Array[StringName] = [
	&"summit_has_coffee", &"has_missing_delivery", &"mechanic_training_done",
	&"amb_q14_line", &"amb_q14_visits", &"amb_q14_lift_ready", &"barber_heard_this_visit",
	&"mechanic_lesson_this_visit", &"whitestone_car_parked_east",
]
const CODE_PREFIXES: Array[String] = ["quest_", "training_", "bond_rank_", "looted_", "acquired_"]

const QUEST_DONE: String = "quest_done_"


static func is_code_flag(flag: StringName) -> bool:
	if CODE_FLAGS.has(flag):
		return true
	for prefix: String in CODE_PREFIXES:
		if String(flag).begins_with(prefix):
			return true
	return false


static func handle(event: StringName) -> PackedStringArray:
	var notes := PackedStringArray()
	var name: String = event
	if name.begins_with(QUEST_DONE):
		return Quests.complete(StringName(name.substr(QUEST_DONE.length())))
	var coffee: ItemData = load(COFFEE)
	var package: ItemData = load(MISSING_DELIVERY)
	match name:
		"check_coffee_round":
			GameState.set_flag(&"summit_has_coffee", GameState.inventory.has(coffee, SUMMIT_ROUND))
		"pour_coffee_round":
			if GameState.inventory.remove(coffee, SUMMIT_ROUND):
				notes.append("Handed over %s x%d." % [coffee.display_name, SUMMIT_ROUND])
			GameState.set_flag(&"summit_has_coffee", false)
		"give_missing_delivery":
			notes.append_array(GameState.award_loot(SUMMIT_PACKAGE_LOOT, [package]))
		"check_missing_delivery":
			GameState.set_flag(&"has_missing_delivery", GameState.inventory.has(package))
		"hand_over_missing_delivery":
			if GameState.inventory.remove(package):
				notes.append("Handed over %s." % package.display_name)
			GameState.set_flag(&"has_missing_delivery", false)
		"lesson_whitestone":
			GameState.set_flag(&"mechanic_lesson_this_visit")
			notes.append_array(GameState.progression_event(&"lesson_whitestone"))
			GameState.set_flag(&"mechanic_training_done", GameState.progression.is_trained(&"whitestone"))
		"check_whitestone_training":
			GameState.set_flag(&"mechanic_training_done", GameState.progression.is_trained(&"whitestone"))
		"barber_chapter_heard":
			GameState.set_flag(&"barber_heard_this_visit")
		"q14_complain":
			var line: int = int(GameState.get_flag(&"amb_q14_line", 0)) % Q14_COMPLAINTS + 1
			GameState.set_flag(&"amb_q14_line", line)
		"q14_lift_taken", "q14_lift_declined":
			GameState.set_flag(&"amb_q14_lift_ready", false)
			GameState.set_flag(&"amb_q14_lift_done")
		_:
			push_warning("unknown world event %s" % name)
	return notes
