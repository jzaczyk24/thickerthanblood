extends SceneTree
## Writes relationship and progression data (docs/COMBAT_DESIGN.md, "What
## the player learns over dinner", "Relationships", the kits; ADR 0017):
## the six pairwise arcs and their rewards, the six pair attacks, Sergio's
## six neighborhood training trees, and reusable progression events (meals,
## favors, side stories, lessons) for quests to fire.
##
##   godot --headless --path . -s res://tools/build_combat_lab_data.gd
##   godot --headless --path . -s res://tools/build_kits_data.gd
##   godot --headless --path . -s res://tools/build_equipment_data.gd
##   godot --headless --path . -s res://tools/build_weapons_data.gd
##   godot --headless --path . -s res://tools/build_firearms_data.gd
##   godot --headless --path . -s res://tools/build_ai_data.gd
##   godot --headless --path . -s res://tools/build_progression_data.gd
##
## Pair attack names and payoffs, teachers and kit hooks are the design's.
## Point thresholds, numbers, which rank grants what and every other text are
## PLACEHOLDER for James.

const BONDS: String = "res://data/progression/bonds/"
const TRAINING: String = "res://data/progression/training/"
const EVENTS: String = "res://data/progression/events/"
const DUOS: String = "res://data/abilities/duos/"
const WHOLESALE: String = "res://data/equipment/wholesale/"
const T := AbilityData.Target
const W := AbilityData.Weight


func _initialize() -> void:
	for dir: String in [BONDS, TRAINING, EVENTS, DUOS, WHOLESALE]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var stunned: StatusData = load("res://data/statuses/kits/stunned.tres")
	var duo := {
		"since_90": _duo("since_90", "Since ’90", T.ENEMY, 150, "Synchronized physical combination.", {"tags": [&"strike"]}),
		"loose_wire": _duo("loose_wire", "Loose Wire", T.ENEMY, 160, "Improvised strike, stun and heavy stagger.",
				{"stagger_chance": 100, "statuses": [stunned], "status_chance": 100, "tags": [&"improvised"]}),
		"got_your_back": _duo("got_your_back", "Got Your Back", T.ALLY, 0, "Intercept, counter and heal.", {"heal_percent": 35}),
		"supply_and_demand": _duo("supply_and_demand", "Supply and Demand", T.ENEMY, 230,
				"Summoned attack with extra damage and loot.", {"tags": [&"call"]}),
		"old_friends": _duo("old_friends", "Old Friends", T.ALL_ALLIES, 0, "Party recovery and initiative advance.",
				{"heal_percent": 25, "restore_stamina": 10, "shift_work": -25}),
		"frequent_flyer": _duo("frequent_flyer", "Frequent Flyer", T.ENEMY, 220,
				"A reckless combo covered by Tina’s protection.", {"hits": 4, "tags": [&"strike"]}),
	}
	var sneakers: EquipmentData = (load("res://data/equipment/clothing/basketball_sneakers.tres") as EquipmentData).duplicate() as EquipmentData
	sneakers.id = &"wholesale_sneakers"
	sneakers.display_name = "Wholesale sneakers"
	sneakers.description = "Only through Darius's wholesale connections."
	if not sneakers.tags.has(&"premium_sneakers"):
		var tags: Array[StringName] = sneakers.tags.duplicate()
		tags.append(&"premium_sneakers")
		sneakers.tags = tags
	_save(sneakers, WHOLESALE + "wholesale_sneakers.tres")
	var first_aid: AbilityData = load("res://data/abilities/tina/first_aid.tres")
	var favor: AbilityData = load("res://data/abilities/alex/family_business.tres")
	var theft: AbilityData = load("res://data/abilities/darius/five_finger_discount.tres")
	var counters: AbilityData = load("res://data/abilities/darius/you_missed.tres")
	var chain: ItemData = load("res://data/equipment/heirlooms/darius_first_chain.tres")
	var badge: ItemData = load("res://data/equipment/heirlooms/tinas_first_responder_badge.tres")
	# Sergio and the person he spends time with: their character-specific
	# rewards ("What the player learns over dinner") plus what they teach him.
	_bond("sergio_alex", "Sergio & Alex", &"player", &"alex", [
		_r("sa_contact_boxer", 1, &"contact", "Network: Retired boxer answers", &"alex", {"contact_id": &"still_got_it"}),
		_r("sa_duo", 2, &"duo", "Pair attack: Since ’90", &"", {"ability": duo["since_90"]}),
		_r("sa_teach_favor", 2, &"teach", "Sergio learns a basic favor (Family Business)", &"player", {"ability": favor}),
		_r("sa_calls_stronger", 3, &"contact_power", "Existing contacts get stronger (+20%)", &"alex", {"amount": 20}),
		_r("sa_leadership", 3, &"kit", "Leadership: Alex starts with +1 Influence", &"alex", {"field": &"start_influence", "amount": 1}),
		_r("sa_contact_sanitation", 4, &"contact", "Network: Whitestone sanitation crew answers", &"alex", {"contact_id": &"bulk_pickup"}),
		_r("sa_everybody", 4, &"kit", "Everybody Eats +25% (relationship progress)", &"alex", {"field": &"relationship_percent", "amount": 25}),
	])
	_bond("sergio_darius", "Sergio & Darius", &"player", &"darius", [
		_r("sd_wholesale", 1, &"wholesale_discount", "Wholesale connections: 10% off at shops", &"darius", {"amount": 10}),
		_r("sd_duo", 2, &"duo", "Pair attack: Loose Wire", &"", {"ability": duo["loose_wire"]}),
		_r("sd_teach_theft", 2, &"teach", "Sergio learns theft (Five Finger Discount)", &"player", {"ability": theft}),
		_r("sd_stock", 3, &"wholesale_item", "Equipment access: wholesale sneakers in stock", &"darius", {"item": sneakers}),
		_r("sd_teach_counters", 3, &"teach", "Sergio learns counters (You Missed)", &"player", {"ability": counters}),
		_r("sd_heat", 4, &"kit", "Protect the Heat: Darius starts at Heat 1", &"darius", {"field": &"start_heat", "amount": 1}),
		_r("sd_chain", 4, &"item", "Darius’s First Chain", &"darius", {"item": chain}),
	])
	_bond("sergio_tina", "Sergio & Tina", &"player", &"tina", [
		_r("st_stabilize", 1, &"kit", "Medical training: Stabilize heals +10%", &"tina", {"field": &"stabilize_heal_percent", "amount": 10}),
		_r("st_duo", 2, &"duo", "Pair attack: Got Your Back", &"", {"ability": duo["got_your_back"]}),
		_r("st_teach_first_aid", 2, &"teach", "Sergio learns emergency first aid (First Aid)", &"player", {"ability": first_aid}),
		_r("st_charge", 3, &"kit", "Defensive coverage: +1 intervention charge", &"tina", {"field": &"max_charges", "amount": 1}),
		_r("st_charge_start", 3, &"kit", "Starts the fight with the extra charge", &"tina", {"field": &"start_charges", "amount": 1}),
		_r("st_taser", 3, &"flag", "Sergio learns basic Taser use", &"player", {"field": &"learned_taser_basics"}),
		_r("st_items", 4, &"kit", "Professional Courtesy: healing items +15%", &"tina", {"field": &"item_bonus_percent", "amount": 15}),
		_r("st_badge", 4, &"item", "Tina’s First Responder Badge", &"tina", {"item": badge}),
	])
	_bond("alex_darius", "Alex & Darius", &"alex", &"darius", [
		_r("ad_receipts", 1, &"wholesale_discount", "Receipts: another 5% off at shops", &"darius", {"amount": 5}),
		_r("ad_duo", 2, &"duo", "Pair attack: Supply and Demand", &"", {"ability": duo["supply_and_demand"]}),
		_r("ad_contact_electronics", 3, &"contact", "Network: Flushing electronics dealer answers", &"alex", {"contact_id": &"technical_difficulties"}),
		_r("ad_everybody", 4, &"kit", "Everybody Eats +15%", &"alex", {"field": &"relationship_percent", "amount": 15}),
	])
	_bond("alex_tina", "Alex & Tina", &"alex", &"tina", [
		_r("at_care", 1, &"kit", "Tina regains +1 charge for care", &"tina", {"field": &"charges_for_care", "amount": 1}),
		_r("at_duo", 2, &"duo", "Pair attack: Old Friends", &"", {"ability": duo["old_friends"]}),
		_r("at_contact_attorney", 3, &"contact", "Network: Personal injury attorney answers", &"alex", {"contact_id": &"pending_litigation"}),
		_r("at_everybody", 4, &"kit", "Everybody Eats +10%", &"alex", {"field": &"relationship_percent", "amount": 10}),
	])
	_bond("darius_tina", "Darius & Tina", &"darius", &"tina", [
		_r("dt_stabilize", 1, &"kit", "Stabilize heals +5%", &"tina", {"field": &"stabilize_heal_percent", "amount": 5}),
		_r("dt_duo", 2, &"duo", "Pair attack: Frequent Flyer", &"", {"ability": duo["frequent_flyer"]}),
		_r("dt_opening", 3, &"kit", "Safer openings: First Come, First Served +15", &"darius", {"field": &"opening_advance", "amount": 15}),
		_r("dt_threshold", 4, &"kit", "Stabilize triggers below 30%", &"tina", {"field": &"stabilize_threshold", "amount": 5}),
	])
	# Sergio's neighborhood trees, in Made in Queens order. Styles: 0 Brawler,
	# 1 Boxer, 2 Enforcer, 3 Operator.
	_tree("whitestone", "Whitestone", "Whitestone mechanic (improvised weapons)", [
		_r("tr_whitestone", 0, &"flag", "Improvised weapon mastery", &"player", {"field": &"weapon_mastery_improvised"})])
	_tree("flushing", "Flushing", "Flushing bouncer (crowd control)", [
		_r("tr_flushing", 0, &"style_rank", "Brawler style rank +1", &"player", {"index": 0, "amount": 1})])
	_tree("jamaica", "Jamaica", "Jamaica teacher", [
		_r("tr_jamaica", 0, &"style_rank", "Enforcer style rank +1", &"player", {"index": 2, "amount": 1})])
	_tree("jackson_heights", "Jackson Heights", "Jackson Heights restaurant owner (better use of food)", [
		_r("tr_jackson_heights", 0, &"style_rank", "Operator style rank +1", &"player", {"index": 3, "amount": 1})])
	_tree("astoria", "Astoria", "Retired Astoria boxer (advanced counters)", [
		_r("tr_astoria", 0, &"style_rank", "Boxer style rank +1", &"player", {"index": 1, "amount": 1})])
	_tree("lic", "LIC", "LIC teacher", [
		_r("tr_lic", 0, &"style_rank", "Enforcer style rank +1 more", &"player", {"index": 2, "amount": 1})])
	# Reusable events. Quests fire these by id.
	for bond_id: String in ["sergio_alex", "sergio_darius", "sergio_tina", "alex_darius", "alex_tina", "darius_tina"]:
		_event("meal_" + bond_id, "Shared meal: " + _pair(bond_id), true, {StringName(bond_id): 10}, {})
		_event("favor_" + bond_id, "Favor: " + _pair(bond_id), false, {StringName(bond_id): 20}, {})
		_event("side_story_" + bond_id, "Side story: " + _pair(bond_id), false, {StringName(bond_id): 40}, {})
	_event("crew_dinner", "Whole crew dinner", true, {&"sergio_alex": 5, &"sergio_darius": 5,
			&"sergio_tina": 5, &"alex_darius": 5, &"alex_tina": 5, &"darius_tina": 5}, {})
	for tree_id: String in ["whitestone", "flushing", "jamaica", "jackson_heights", "astoria", "lic"]:
		_event("lesson_" + tree_id, "Lesson: " + ("Long Island City" if tree_id == "lic" else tree_id.capitalize()), true, {}, {StringName(tree_id): 1})
	print("progression data written")
	quit()


## "sergio_alex" as players read it: "Sergio & Alex".
func _pair(bond_id: String) -> String:
	return " & ".join(Array(bond_id.split("_")).map(func(n: String) -> String: return n.capitalize()))


func _duo(id_: String, title: String, target: AbilityData.Target, power: int, text: String, extra: Dictionary) -> AbilityData:
	var move := AbilityData.new()
	move.id = StringName("duo_" + id_)
	move.display_name = title
	move.description = text
	move.target = target
	move.weight = W.STANDARD
	move.power_percent = power
	move.effect = StringName(id_)
	move.counterable = false
	for key: String in extra:
		if key == "statuses":
			var list: Array[StatusData] = []
			list.assign(extra[key])
			move.statuses = list
		elif key == "tags":
			var tags: Array[StringName] = []
			tags.assign(extra[key])
			move.tags = tags
		else:
			move.set(key, extra[key])
	_save(move, DUOS + id_ + ".tres")
	return load(DUOS + id_ + ".tres")


func _r(id_: String, rank: int, kind: StringName, title: String, character: StringName, extra: Dictionary) -> RewardData:
	var reward := RewardData.new()
	reward.id = StringName(id_)
	reward.rank = rank
	reward.kind = kind
	reward.title = title
	reward.description = ""
	reward.character = character
	for key: String in extra:
		reward.set(key, extra[key])
	return reward


func _bond(id_: String, title: String, a: StringName, b: StringName, rewards: Array[RewardData]) -> void:
	var bond := BondData.new()
	bond.id = StringName(id_)
	bond.display_name = title
	bond.first = a
	bond.second = b
	bond.rewards = rewards
	_save(bond, BONDS + id_ + ".tres")


func _tree(id_: String, place: String, teacher: String, rewards: Array[RewardData]) -> void:
	var tree := TrainingData.new()
	tree.id = StringName(id_)
	tree.neighborhood = place
	tree.teacher = teacher
	tree.steps = 3
	tree.rewards = rewards
	_save(tree, TRAINING + id_ + ".tres")


func _event(id_: String, title: String, repeatable: bool, bonds: Dictionary, training: Dictionary) -> void:
	var event := ProgressionEventData.new()
	event.id = StringName(id_)
	event.display_name = title
	event.repeatable = repeatable
	var points: Dictionary[StringName, int] = {}
	points.assign(bonds)
	event.bond_points = points
	var lessons: Dictionary[StringName, int] = {}
	lessons.assign(training)
	event.training = lessons
	_save(event, EVENTS + id_ + ".tres")


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("can't save %s: %s" % [path, error_string(err)])
	resource.take_over_path(path)
