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
const MECHANIC_BENCH_LOOT: StringName = &"whitestone_mechanic_bench"
const MECHANIC_BENCH_TOOL: String = "res://data/equipment/weapons/ordinary/steering_wheel_lock.tres"
const Q14_COMPLAINTS: int = 3
## Separate visits to the stop before the lift is offered (stands in for
## "one Saturday" until the game has a calendar).
const Q14_VISITS_BEFORE_LIFT: int = 3

## Flags that only code sets, which dialogue may still read. The dialogue
## tests accept these (and any quest_ flag) without a matching ~ set.
const CODE_FLAGS: Array[StringName] = [
	&"summit_has_coffee", &"has_missing_delivery", &"has_darius_stock",
	&"amb_q14_line", &"amb_q14_visits", &"amb_q14_lift_ready", &"barber_heard_this_visit",
	&"whitestone_car_parked_east", &"whitestone_car_stop", QuestEvents.OVERNIGHT, TUNA_WAIVED,
]
const CODE_PREFIXES: Array[String] = ["quest_", "training_", "bond_rank_", "looted_", "acquired_",
	"challenge_", "lesson_today_", "lessons_done_", "mastered_", "completed_", "completion_",
	"walking_stick_move_", "has_item_", "moved_", "hood_", "encounter_"]

## Teachers (ADR 0020): [code]~ do lesson_<tree>[/code] teaches one lesson a
## visit, up to the tree's last step; the last step is only won in that
## neighborhood's mastery bout ([code]~ do challenge_<tree>_mastery[/code]).
## [code]~ do check_training_<tree>[/code] refreshes lessons_done_<tree> and
## mastered_<tree> for the dialogue to branch on.
const LESSON: String = "lesson_"
const CHECK_TRAINING: String = "check_training_"
## [code]~ do challenge_<id>[/code] starts that challenge after the talk, or
## says why it can't.
const CHALLENGE: String = "challenge_"
## [code]~ do check_challenge_<id>[/code] sets challenge_<id>_open (it can
## start now) for the dialogue to branch on.
const CHECK_CHALLENGE: String = "check_challenge_"

const QUEST_DONE: String = "quest_done_"
## Generic inventory steps for side stories (ADR 0031), by item id:
## [code]~ do check_item_<id>[/code] sets has_item_<id> to branch on,
## [code]~ do give_item_<id>[/code] hands one over once ever, and
## [code]~ do take_item_<id>[/code] takes one if carried. And
## [code]~ do check_quest_<id>[/code] sets quest_<id>_open (it can start).
const CHECK_ITEM: String = "check_item_"
const GIVE_ITEM: String = "give_item_"
const TAKE_ITEM: String = "take_item_"
const CHECK_QUEST: String = "check_quest_"
## [code]~ do fight_<encounter>[/code] starts data/encounters/<encounter>.tres
## (or a dev one in a debug build) once the talking is done, unless it has
## already been won. [code]~ do meal[/code] is a meal shared to end a story:
## everyone's HP and SP come back.
const FIGHT: String = "fight_"
const ENCOUNTERS: String = "res://data/encounters/"
const MEAL: String = "meal"

## Substory #01, Pinche Gato (Milestone 0.1, Task 19).
const CAN_OF_TUNA: String = "res://data/items/quest/can_of_tuna.tres"
const TUNA_LOOT: StringName = &"pinche_gato_tuna"
## The clerk's price, in cents. Someone who can't cover all of it pays nothing
## (never part) and gets the can anyway: [constant TUNA_WAIVED] is set.
const TUNA_PRICE: int = 100
const TUNA_WAIVED: StringName = &"pg_tuna_waived"
const PINCHE_GATO: StringName = &"substory_01_pinche_gato"
const TOUGH_GUYS: String = "res://data/encounters/pinche_gato_tough_guys.tres"

## A fight a conversation asked for with [code]~ do pinche_gato_fight[/code]:
## it starts once the talking is done ([method begin_requested_fight]).
static var requested_fight: EncounterData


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
	if name.begins_with(CHECK_QUEST):
		var id := StringName(name.substr(CHECK_QUEST.length()))
		GameState.set_flag(StringName("quest_%s_open" % id), Quests.is_available(id) and not Quests.is_done(id))
		return notes
	if name.begins_with(CHECK_ITEM) or name.begins_with(GIVE_ITEM) or name.begins_with(TAKE_ITEM):
		return _item_event(name)
	if name.begins_with(FIGHT):
		request_fight(name.substr(FIGHT.length()))
		return notes
	if name == MEAL:
		share_meal()
		return notes
	if name.begins_with(CHECK_TRAINING):
		check_training(StringName(name.substr(CHECK_TRAINING.length())))
		return notes
	if name.begins_with(LESSON) and Progression.find_training(StringName(name.substr(LESSON.length()))) != null:
		return lesson(StringName(name.substr(LESSON.length())))
	if name.begins_with(CHECK_CHALLENGE):
		var checked: StringName = StringName(name.substr(CHECK_CHALLENGE.length()))
		GameState.set_flag(StringName(CHALLENGE + String(checked) + "_open"), Challenges.can_start(checked))
		return notes
	if name.begins_with(CHALLENGE):
		return request_challenge(StringName(name.substr(CHALLENGE.length())))
	if QuestEvents.handles(name):
		return QuestEvents.handle(name)
	var coffee: ItemData = load(COFFEE)
	var package: ItemData = load(MISSING_DELIVERY)
	match name:
		"pinche_gato_fight":
			_ask_for(load(TOUGH_GUYS) as EncounterData)
		"give_can_of_tuna":
			notes.append_array(sell_tuna())
		"pinche_gato_handoff":
			# Pippo is in Mrs. Russo's arms: he shows beside her from here on.
			GameState.set_flag(&"pg_pippo_home")
		"pg_old_man_walks_over":
			pass # His WalkOnEvent node does it.
		"pg_man_points", "pg_sergio_walks_off":
			pass # His PizzaWalkOff node does it.
		"use_can_of_tuna":
			GameState.inventory.remove(load(CAN_OF_TUNA) as ItemData)
		"pinche_gato_lunch":
			# Mrs. Russo's lunch: everyone back to full health and stamina. No cash.
			share_meal()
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
		"mechanic_bench":
			# Something improvised for his mastery bout, once (ADR 0020).
			notes.append_array(GameState.award_loot(MECHANIC_BENCH_LOOT, [load(MECHANIC_BENCH_TOOL) as ItemData]))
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


## The bodega sale (Substory #01, Scene 5): payment, can and stage 4 to 5 in
## one step, once. Anywhere but stage 4 it does nothing.
static func sell_tuna() -> PackedStringArray:
	var notes := PackedStringArray()
	if Quests.stage(PINCHE_GATO) != 4:
		return notes
	var tuna: ItemData = load(CAN_OF_TUNA)
	if not GameState.is_looted(TUNA_LOOT):
		var paid: bool = GameState.spend_money(TUNA_PRICE)
		GameState.set_flag(TUNA_WAIVED, not paid)
		notes.append_array(GameState.award_loot(TUNA_LOOT, [tuna]))
		if paid:
			notes.append("Paid %s." % ShopData.format_money(TUNA_PRICE))
	elif not GameState.inventory.has(tuna):
		# Already paid for once but not carried: hand it back, no charge.
		GameState.inventory.add(tuna)
	Quests.advance(PINCHE_GATO, 5)
	return notes


static func share_meal() -> void:
	for member: CharacterState in GameState.party.members:
		member.heal(member.get_max_health())
		member.restore_stamina(member.get_max_stamina())


static func request_fight(id: String) -> void:
	for path: String in [ENCOUNTERS + id + ".tres", ENCOUNTERS + "dev/" + id + ".tres"]:
		if ResourceLoader.exists(path) and (not path.contains("/dev/") or OS.is_debug_build()):
			_ask_for(load(path) as EncounterData)
			return
	push_warning("unknown encounter %s" % id)


static func _ask_for(fight: EncounterData) -> void:
	if fight != null and not GameState.is_flag_set(fight.get_won_flag()):
		requested_fight = fight


static func _item_event(name: String) -> PackedStringArray:
	var notes := PackedStringArray()
	var verb: String = name.get_slice("_", 0)
	var id := StringName(name.substr((verb + "_item_").length()))
	var item: ItemData = ItemCatalog.find(id)
	if item == null:
		push_warning("unknown item in world event %s" % name)
		return notes
	match verb:
		"check":
			GameState.set_flag(StringName("has_item_" + String(id)), GameState.inventory.has(item))
		"give":
			return GameState.award_loot(StringName("gift_" + String(id)), [item])
		"take":
			if GameState.inventory.remove(item):
				notes.append("Handed over %s." % item.display_name)
				GameState.set_flag(StringName("has_item_" + String(id)), GameState.inventory.has(item))
	return notes


## Starts the fight a conversation asked for, from [param player]'s spot.
## True if a fight began (the scene is changing).
static func begin_requested_fight(tree: SceneTree, player: Node2D) -> bool:
	var fight: EncounterData = requested_fight
	requested_fight = null
	if fight == null or player == null or GameState.is_flag_set(fight.get_won_flag()):
		return false
	var facing: Vector2 = Vector2.DOWN
	var value: Variant = player.get(&"facing")
	if value is Vector2:
		facing = value
	if player.has_method(&"lock_controls"):
		player.call(&"lock_controls", &"encounter")
	GameState.start_encounter(fight, player.global_position, facing)
	tree.change_scene_to_file.call_deferred(GameState.COMBAT_SCENE)
	return true


static func lesson_today_flag(tree_id: StringName) -> StringName:
	return StringName("lesson_today_" + String(tree_id))


## Talking lessons a teacher can give: every step but the last.
static func talk_lessons(tree_id: StringName) -> int:
	var tree: TrainingData = Progression.find_training(tree_id)
	return maxi(tree.steps - 1, 0) if tree != null else 0


static func check_training(tree_id: StringName) -> void:
	var progression: Progression = GameState.progression
	GameState.set_flag(StringName("lessons_done_" + String(tree_id)),
			progression.training_steps(tree_id) >= talk_lessons(tree_id))
	GameState.set_flag(StringName("mastered_" + String(tree_id)), progression.is_trained(tree_id))


## One lesson a visit until only the mastery bout is left.
static func lesson(tree_id: StringName) -> PackedStringArray:
	var notes := PackedStringArray()
	var progression: Progression = GameState.progression
	if not GameState.is_flag_set(lesson_today_flag(tree_id)) \
			and progression.training_steps(tree_id) < talk_lessons(tree_id):
		GameState.set_flag(lesson_today_flag(tree_id))
		notes.append_array(GameState.progression_event(StringName(LESSON + String(tree_id))))
	check_training(tree_id)
	return notes


static func request_challenge(id: StringName) -> PackedStringArray:
	var notes := PackedStringArray()
	if Challenges.find(id) == null:
		push_warning("unknown challenge %s" % id)
		return notes
	var why: String = Challenges.why_locked(id)
	if why == "":
		why = Challenges.why_not_ready(id)
	if why != "":
		notes.append(why)
		return notes
	Challenges.requested = id
	return notes
