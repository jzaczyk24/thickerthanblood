extends SceneTree
## Writes firearms from docs/COMBAT_DESIGN.md ("Firearms and escalation",
## "Handgun collection", "Tina's Taser"): the one set of firearm rules, the
## morale statuses, the seven handguns (identical combat data), The
## Gentleman's .45, Tina's Taser and its four moves, ammunition, and two
## PLACEHOLDER armed enemies for the combat lab.
##
##   godot --headless --path . -s res://tools/build_combat_lab_data.gd
##   godot --headless --path . -s res://tools/build_kits_data.gd
##   godot --headless --path . -s res://tools/build_equipment_data.gd
##   godot --headless --path . -s res://tools/build_weapons_data.gd
##   godot --headless --path . -s res://tools/build_firearms_data.gd
##
## Everything it writes is derived. Names, move effects and The Gentleman's
## .45 description are the design's; numbers, prices and other descriptions
## are PLACEHOLDER.

const RULES: String = "res://data/weapons/firearm_rules.tres"
const HOLSTER: String = "res://data/equipment/holster/"
const STATUSES: String = "res://data/statuses/weapons/"
const TASER_MOVES: String = "res://data/abilities/taser/"
const ITEMS: String = "res://data/items/"
const ENEMIES: String = "res://data/enemies/dev/"
const T := AbilityData.Target
const W := AbilityData.Weight
const PLACEHOLDER: String = "PLACEHOLDER description."


func _initialize() -> void:
	for dir: String in [HOLSTER, STATUSES, TASER_MOVES, ENEMIES, "res://data/weapons/"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var rules := FirearmRules.new()
	rules.enemy_panic = _status("gun_panic", "Panicked", "PLACEHOLDER: morale broken by the first draw.", true,
			{"strength_percent": -15, "speed_percent": -10, "tags": [&"panic", &"intimidation"]})
	rules.enemy_resolve = _status("gun_resolve", "Steady", "PLACEHOLDER: morale restored to maximum by the first draw.",
			false, {"immune_tags": [&"intimidation", &"panic"], "tags": [&"intimidation_resistant"]})
	rules.party_panic = _status("gun_rattled", "Rattled",
			"PLACEHOLDER: accuracy drops, recovery slows, intimidation lands more easily.", true,
			{"technique_percent": -25, "speed_percent": -15, "tags": [&"panic", &"intimidation_vulnerable"]})
	rules.party_resolve = _status("gun_steeled", "Steeled",
			"PLACEHOLDER: negative morale cleared, harder to intimidate.", false,
			{"tags": [&"intimidation_resistant"]})
	_status("tased", "Tased", "PLACEHOLDER: down for a few turns.", true, {"stun": true})
	_save(rules, RULES)
	_items()
	_handguns()
	_taser()
	_enemies()
	print("firearm data written")
	quit()


func _status(id_: String, title: String, text: String, harmful: bool, extra: Dictionary) -> StatusData:
	var st := StatusData.new()
	st.id = StringName(id_)
	st.display_name = title
	st.description = text
	st.harmful = harmful
	st.duration = 9
	for key: String in extra:
		if key in ["tags", "immune_tags"]:
			var tags: Array[StringName] = []
			tags.assign(extra[key])
			st.set(key, tags)
		else:
			st.set(key, extra[key])
	_save(st, STATUSES + id_ + ".tres")
	return load(STATUSES + id_ + ".tres")


func _items() -> void:
	for row: Array in [["handgun_rounds", "Handgun rounds", "PLACEHOLDER: one round. Scarce.", 1500],
			["taser_cartridge", "Taser cartridge", "PLACEHOLDER: one Taser cartridge.", 1000]]:
		var item := ItemData.new()
		item.id = StringName(row[0])
		item.display_name = row[1]
		item.description = row[2]
		item.price = row[3]
		item.usable_in_combat = false
		_save(item, ITEMS + row[0] + ".tres")


## "Handgun collection": every model reads the same FirearmRules. Only the
## name, description and (later) look differ.
func _handguns() -> void:
	for row: Array in [["service_nine", "Service Nine"], ["metropolitan", "Metropolitan"],
			["detective_special", "Detective Special"], ["government_45", "Government .45"],
			["west_german", "West German"], ["brighton", "Brighton"]]:
		_holster(row[0], row[1], EquipmentData.Family.HANDGUN, PLACEHOLDER, 25000, {})
	# One copy, unsellable, completion credit. Performs like the Service Nine.
	_holster("the_gentlemans_45", "The Gentleman’s .45", EquipmentData.Family.HANDGUN,
			"Ivory grips. Blued steel. His initials engraved beneath the slide. You’ve seen it exactly twice in your life.",
			0, {"unique": true, "sellable": false, "discardable": false, "bulk_sellable": false,
				"tracks_acquisition": true, "tags": [&"completion"]})


func _taser() -> void:
	_holster("taser", "Taser", EquipmentData.Family.TASER, PLACEHOLDER, 8000, {})
	for row: Array in [
		["ride_the_lightning", "Ride the Lightning", "Basic ranged incapacitation for three target turns against ordinary enemies."],
		["drop_it", "Drop It", "Interrupt a visible weapon preparation or disarm a readied shooter before they fire."],
		["contact_stun", "Contact Stun", "Stun at close range without spending a cartridge."],
		["stay_down", "Stay Down", "Extend an existing incapacitation by one target turn."],
	]:
		var a := AbilityData.new()
		a.id = StringName(row[0])
		a.display_name = row[1]
		a.description = row[2]
		a.target = T.ENEMY
		a.weight = W.STANDARD
		a.power_percent = 0
		a.effect = StringName(row[0])
		var tags: Array[StringName] = [&"taser"]
		a.tags = tags
		_save(a, TASER_MOVES + row[0] + ".tres")


func _holster(id_: String, title: String, family: EquipmentData.Family, text: String, price: int,
		extra: Dictionary) -> void:
	var item := EquipmentData.new()
	item.id = StringName(id_)
	item.display_name = title
	item.description = text
	item.kind = EquipmentData.Kind.HOLSTER
	item.family = family
	item.price = price
	item.modifiers = StatBlock.new()
	for key: String in extra:
		if key == "tags":
			var tags: Array[StringName] = []
			tags.assign(extra[key])
			item.tags = tags
		else:
			item.set(key, extra[key])
	_save(item, HOLSTER + id_ + ".tres")


## Two PLACEHOLDER armed enemies for the lab: a street punk (considers a
## draw when losing, panics into flight) and an experienced thug (when hurt
## or outnumbered). Whether they draw is the escalation roll.
func _enemies() -> void:
	for row: Array in [["armed_punk", "PLACEHOLDER armed punk", 40, 6, 9, &"losing", &"flee", false, 35, 40],
			["armed_thug", "PLACEHOLDER armed thug", 70, 8, 7, &"hurt_or_outnumbered", &"hesitate", true, 45, 55]]:
		var data := CharacterData.new()
		data.id = StringName(row[0])
		data.display_name = row[1]
		data.base_stats = StatBlock.make(row[2], 20, row[3], 3, row[4], 10, 4)
		data.carries_handgun = true
		data.handgun_concealed = true
		data.draw_trigger = row[5]
		data.panic_behavior = row[6]
		data.is_elite = row[7]
		data.aggression = row[8]
		data.morale = row[9]
		_save(data, ENEMIES + row[0] + ".tres")


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("can't save %s: %s" % [path, error_string(err)])
	resource.take_over_path(path)
