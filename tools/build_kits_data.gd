extends SceneTree
## Writes the four character combat kits from docs/COMBAT_DESIGN.md: every
## documented skill, Sergio's styles, Alex's contacts, the kit statuses and
## each kit's tuning, then attaches kits and skills to the party's character
## files.
##
##   godot --headless --path . -s res://tools/build_combat_lab_data.gd
##   godot --headless --path . -s res://tools/build_kits_data.gd
##
## Names, lines and effect descriptions come from the design document.
## Numbers (power, chances, durations, costs not given there) are first-pass
## playtest values: change the tables here and rerun. Everything it writes
## is derived.

const ABILITIES: String = "res://data/abilities/"
const STATUSES: String = "res://data/statuses/kits/"
const KITS: String = "res://data/kits/"
const CONTACTS: String = "res://data/kits/contacts/"
const PARTY: String = "res://data/characters/"
const BROTHERS: String = "res://assets/portraits/brothers/128/"
const FRIENDS: String = "res://assets/portraits/party/128/"

var _st: Dictionary = {}


func _initialize() -> void:
	for dir: String in [STATUSES, CONTACTS, ABILITIES + "sergio", ABILITIES + "alex", ABILITIES + "darius", ABILITIES + "tina"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_statuses()
	var sergio: Array[AbilityData] = _skills("sergio", _sergio_skills())
	var alex: Array[AbilityData] = _skills("alex", _alex_skills())
	var darius: Array[AbilityData] = _skills("darius", _darius_skills())
	var tina: Array[AbilityData] = _skills("tina", _tina_skills())
	_attach("player", sergio, _sergio_kit())
	_attach("alex", alex, _alex_kit())
	_attach("darius", darius, _darius_kit())
	_attach("tina", tina, _tina_kit())
	print("kit data written")
	quit()


# ---- statuses ---------------------------------------------------------------

func _statuses() -> void:
	for row: Array in [
		# id, name, harmful, duration, fields
		["stunned", "Stunned", true, 1, {"stun": true}],
		["slowed", "Slowed", true, 2, {"speed_percent": -30}],
		["taunting", "Drawing attention", false, 1, {"taunt": true, "enemy_actions": 2}],
		["dueling", "Dueling", false, 2, {"duel": true}],
		["family_business", "Family Business", false, 2, {"strength_percent": 25}],
		["toned_down", "Watch Your Tone", true, 2, {"strength_percent": -25}],
		["sealed", "Sealed", true, 2, {"seal": true}],
		["tech_trouble", "Technical Difficulties", true, 2, {"seal": true, "disable_equipment": true}],
		["intimidated", "Intimidated", true, 2, {"strength_percent": -15, "speed_percent": -10, "tags": [&"intimidation"]}],
		["leaned_on", "Leaned on", true, 2, {"strength_percent": -10, "vitality_percent": -25, "tags": [&"intimidation"]}],
		["you_missed", "You Missed", false, 3, {"auto_dodge": true}],
		# Juke (James, 2026-12-20): lasts until the next attack aimed at him.
		["juked", "Juke", false, 99, {"sure_dodge": true, "tags": [&"unseen"]}],
		["knock_it_off", "Knock It Off", false, 3, {"counter_points": 100, "counter_stun_chance": 40, "counter_status": "stunned"}],
		["second_wind", "Second Wind", false, 3, {"tick_percent": -8}],
		["sharp", "Eyes on Me", false, 2, {"technique_percent": 30}],
		["scene_safe", "Scene Safe", false, 3, {"vitality_percent": 40, "tags": [&"prevent"]}],
		["steady", "I've Seen Worse", false, 3, {"immune_tags": [&"fear", &"intimidation"], "tags": [&"prevent"]}],
		["sound_check", "Sound Check", false, 2, {"speed_percent": 20, "crit_points": 15}],
		["everybody_eats", "Everybody Eats", false, 3, {"strength_percent": 20, "vitality_percent": 20, "speed_percent": 10}],
		["golden_hour", "Golden Hour", false, 1, {"survive_fatal": true}],
	]:
		var s := StatusData.new()
		s.id = StringName(row[0])
		s.display_name = row[1]
		s.harmful = row[2]
		s.duration = row[3]
		var fields: Dictionary = row[4]
		for key: String in fields:
			match key:
				"tags", "immune_tags":
					var list: Array[StringName] = []
					list.assign(fields[key])
					s.set(key, list)
				"counter_status":
					s.counter_status = _st[fields[key]]
				_:
					s.set(key, fields[key])
		_save(s, STATUSES + row[0] + ".tres")
		_st[row[0]] = load(STATUSES + row[0] + ".tres")


# ---- skills -----------------------------------------------------------------
# Rows: id, name, SP, target, weight, power, description (from the design),
# extra fields. Statuses are named by id.

func _sergio_skills() -> Array:
	var T := AbilityData.Target
	var W := AbilityData.Weight
	return [
		["one_two", "One-Two", 4, T.ENEMY, W.QUICK, 110, "Quick two-hit attack.", {"hits": 2, "tags": [&"strike"]}],
		["bell_ringer", "Bell Ringer", 8, T.ENEMY, W.HEAVY, 190, "Heavy strike with a stun chance.",
				{"tags": [&"strike"], "statuses": ["stunned"], "status_chance": 35}],
		["queens_handshake", "Queens Handshake", 10, T.ENEMY, W.STANDARD, 150,
				"Grab and headbutt that bypass part of defense.", {"tags": [&"grapple"], "defense_bypass_percent": 50}],
		["mind_your_business", "Mind Your Business", 8, T.SELF, W.QUICK, 0, "Draw attention for two enemy actions.",
				{"statuses": ["taunting"]}],
		["take_it_outside", "Take It Outside", 12, T.ENEMY, W.STANDARD, 0,
				"Isolate an eligible foe for a duel. Against bosses, draw the next eligible single hit.",
				{"effect": &"take_it_outside", "statuses": ["dueling"]}],
		["read_the_room", "Read the Room", 6, T.ALL_ENEMIES, W.QUICK, 0, "Reveal weaknesses and enemy intent.",
				{"effect": &"read_the_room"}],
		["i_got_you", "I Got You", 10, T.OTHER_ALLY, W.QUICK, 0,
				"Intercept the next single-target attack on a chosen ally before Sergio acts again.", {"intercept": true}],
		["enough", "Enough", 18, T.ALL_ENEMIES, W.STANDARD, 140, "Heavy damage to all enemies.", {"tags": [&"strike"]}],
		["handle_it", "Handle It", 20, T.ENEMY, W.STANDARD, 170, "Guaranteed critical on a staggered target.",
				{"tags": [&"strike"], "crit_if_staggered": true}],
		["say_goodnight", "Say Goodnight", 28, T.ENEMY, W.HEAVY, 320, "Massive single-target damage with heavy recovery.",
				{"tags": [&"strike"]}],
	]


func _alex_skills() -> Array:
	var T := AbilityData.Target
	var W := AbilityData.Weight
	return [
		["straighten_the_tie", "Straighten the Tie", 4, T.SELF, W.QUICK, 0, "Clear one personal debuff.", {"cleanse_one": true}],
		["family_business", "Family Business", 8, T.ALLY, W.STANDARD, 0, "Raise an ally's STR.",
				{"statuses": ["family_business"], "tags": [&"command", &"assist"]}],
		["watch_your_tone", "Watch Your Tone", 8, T.ENEMY, W.STANDARD, 0, "Reduce enemy STR.",
				{"statuses": ["toned_down"], "status_chance": 90, "tags": [&"command"]}],
		["make_yourself_useful", "Make Yourself Useful", 12, T.OTHER_ALLY, W.STANDARD, 0, "Advance an ally.",
				{"shift_work": -35, "tags": [&"command", &"assist"]}],
		["hostile_takeover", "Hostile Takeover", 14, T.ENEMY, W.STANDARD, 0,
				"Transfer one selected enemy buff to Alex for its remaining duration.",
				{"effect": &"hostile_takeover", "tags": [&"command"]}],
		["non_negotiable", "Non-Negotiable", 16, T.ENEMY, W.STANDARD, 160, "Heavy guard break.",
				{"guard_break": true, "stagger_chance": 30, "tags": [&"blunt", &"command"]}],
		["cease_and_desist", "Cease and Desist", 18, T.ALL_ENEMIES, W.STANDARD, 0,
				"Temporarily seal eligible specials. Preview exceptions.", {"statuses": ["sealed"], "tags": [&"command"]}],
		["consider_this_a_warning", "Consider This a Warning", 20, T.ALL_ENEMIES, W.STANDARD, 110,
				"Damage and intimidate all enemies.",
				{"statuses": ["intimidated"], "status_chance": 75, "tags": [&"strike", &"command"]}],
		["executive_decision", "Executive Decision", 24, T.OTHER_ALLY, W.STANDARD, 0,
				"Pull another ally's next turn to the front.", {"immediate": true, "tags": [&"command", &"assist"]}],
		["the_sit_down", "The Sit-Down", 30, T.ALL_ENEMIES, W.STANDARD, 0,
				"Seek a peaceful resolution in eligible encounters. Show eligibility before spending.",
				{"effect": &"sit_down", "tags": [&"negotiation"]}],
	]


func _darius_skills() -> Array:
	var T := AbilityData.Target
	var W := AbilityData.Weight
	return [
		["ankle_breaker", "Ankle Breaker", 4, T.ENEMY, W.QUICK, 90, "Quick crossover and sweep, lowers SPD.",
				{"tags": [&"sweep", &"kick"], "statuses": ["slowed"], "status_chance": 80, "interrupt_work": 40}],
		["five_finger_discount", "Five Finger Discount", 6, T.ENEMY, W.STANDARD, 80, "Strike and steal once per target.",
				{"tags": [&"strike"], "steal": true}],
		["limited_release", "Limited Release", 8, T.ENEMY, W.STANDARD, 110, "Exceptional damage on his opening turn.",
				{"tags": [&"strike"], "opening_power_percent": 300}],
		["check_your_pockets", "Check Your Pockets", 8, T.ENEMY, W.QUICK, 130, "Fast multi-hit flurry.",
				{"tags": [&"strike"], "hits": 5}],
		["windmill", "Windmill", 12, T.ALL_ENEMIES, W.STANDARD, 100, "Area sweep with knockdown chance.",
				{"tags": [&"sweep", &"kick"], "stagger_chance": 35}],
		["catch_a_brick", "Catch a Brick", 10, T.ENEMY, W.STANDARD, 140, "Ranged blunt damage. Nobody saw where he got it.",
				{"tags": [&"ranged", &"blunt"], "counterable": false}],
		["deadstock", "Deadstock", 14, T.ENEMY, W.STANDARD, 190, "Heavy kick with increased critical chance.",
				{"tags": [&"kick"], "crit_bonus": 30}],
		["you_missed", "You Missed", 12, T.SELF, W.QUICK, 0, "Dodge and counter the next eligible attack.",
				{"statuses": ["you_missed"]}],
		["double_or_nothing", "Double or Nothing", 16, T.SELF, W.QUICK, 0,
				"Even odds of a bonus action or losing the next turn.", {"effect": &"double_or_nothing"}],
		["no_refunds", "No Refunds", 20, T.ENEMY, W.STANDARD, 220,
				"Finish a weakened regular enemy. Heavy damage against bosses.",
				{"tags": [&"strike", &"finisher"], "execute_below_percent": 30}],
		["final_sale", "Final Sale", 24, T.ENEMY, W.STANDARD, 60, "Cash out current Heat for guaranteed multi-hit damage.",
				{"tags": [&"strike", &"finisher"], "effect": &"final_sale", "never_misses": true}],
		["run_it_back", "Run It Back", 28, T.ENEMY, W.STANDARD, 100,
				"Repeat the last ordinary damaging skill at increased power. Exclude self, finishers and bonus turns.",
				{"effect": &"run_it_back"}],
	]


func _tina_skills() -> Array:
	var T := AbilityData.Target
	var W := AbilityData.Weight
	return [
		["first_aid", "First Aid", 6, T.ALLY, W.STANDARD, 0, "Restore one ally's HP.", {"heal_percent": 35}],
		["walk_it_off", "Walk It Off", 8, T.ALLY, W.QUICK, 0, "Clear one ally's harmful statuses.", {"cleanse": true}],
		["second_wind", "Second Wind", 10, T.ALLY, W.STANDARD, 0, "Heal over time.", {"statuses": ["second_wind"]}],
		["eyes_on_me", "Eyes on Me", 8, T.ALLY, W.QUICK, 0, "Improve accuracy.", {"statuses": ["sharp"]}],
		["scene_safe", "Scene Safe", 14, T.ALL_ALLIES, W.STANDARD, 0, "Raise party defense.", {"statuses": ["scene_safe"]}],
		["take_five", "Take Five", 12, T.OTHER_ALLY, W.STANDARD, 0, "Restore another ally's SP.", {"restore_stamina": 15}],
		["knock_it_off", "Knock It Off", 8, T.SELF, W.QUICK, 0, "Physical counter with stun chance.",
				{"statuses": ["knock_it_off"]}],
		["stay_with_me", "Stay With Me", 20, T.FALLEN_ALLY, W.HEAVY, 0, "Revive one ally.", {"revive_percent": 50, "charge_work": 20}],
		["ive_seen_worse", "I've Seen Worse", 16, T.ALL_ALLIES, W.STANDARD, 0, "Prevent fear and intimidation.",
				{"statuses": ["steady"]}],
		["on_your_feet", "On Your Feet", 20, T.ALLY, W.STANDARD, 0, "Heal and advance one living ally.",
				{"heal_percent": 30, "shift_work": -35}],
		["all_clear", "All Clear", 24, T.ALL_ALLIES, W.STANDARD, 0, "Cleanse the entire party.", {"cleanse": true}],
		["mass_casualty", "Mass Casualty", 30, T.ALL_ALLIES, W.HEAVY, 0, "Group heal scaled to missing HP.",
				{"heal_missing_percent": 50, "charge_work": 25}],
	]


func _skills(owner: String, rows: Array) -> Array[AbilityData]:
	var out: Array[AbilityData] = []
	for row: Array in rows:
		var a: AbilityData = _ability(owner + "_" + row[0], row)
		_save(a, ABILITIES + owner + "/" + row[0] + ".tres")
		out.append(load(ABILITIES + owner + "/" + row[0] + ".tres"))
	return out


func _ability(id: String, row: Array) -> AbilityData:
	var a := AbilityData.new()
	a.id = StringName(id)
	a.display_name = row[1]
	a.stamina_cost = row[2]
	a.target = row[3]
	a.weight = row[4]
	a.power_percent = row[5]
	a.description = row[6]
	var extra: Dictionary = row[7]
	for key: String in extra:
		match key:
			"statuses":
				var list: Array[StatusData] = []
				for sid: String in extra[key]:
					list.append(_st[sid])
				a.statuses = list
			"tags":
				var tags: Array[StringName] = []
				tags.assign(extra[key])
				a.tags = tags
			_:
				a.set(key, extra[key])
	return a


# ---- kits -------------------------------------------------------------------

func _sergio_kit() -> SergioKitData:
	var kit := SergioKitData.new()
	kit.id = &"sergio"
	kit.signature_name = "Styles"
	kit.ultimate_name = "Made in Queens"
	kit.ultimate_description = "Base strike, one hit per completed neighborhood, then the watch."
	var styles: Array[StyleData] = []
	for row: Array in [
		["brawler", "Brawler", "STR and stagger. Tradeoff: longer recovery.",
				{"strength_percent": 20, "stagger_points": 20, "recovery_extra": 15}],
		["boxer", "Boxer", "Speed, evasion and counters. Tradeoff: limited crowd control.",
				{"speed_percent": 15, "evasion_points": 15, "counter_points": 20, "area_damage_percent": -30}],
		["enforcer", "Enforcer", "VIT, threat and interception. Tradeoff: slower turns.",
				{"vitality_percent": 25, "threat": 3, "guards_interceptions": true, "speed_percent": -15}],
		["operator", "Operator", "TEC, item potency and status damage. Tradeoff: less direct damage.",
				{"technique_percent": 25, "item_percent": 25, "status_points": 20, "damage_percent": -20}],
	]:
		var style := StyleData.new()
		style.id = StringName(row[0])
		style.display_name = row[1]
		style.description = row[2]
		var fields: Dictionary = row[3]
		for key: String in fields:
			style.set(key, fields[key])
		styles.append(style)
	kit.styles = styles
	kit.ultimate_portrait = load(BROTHERS + "adviser_neutral.png")
	kit.style_portrait = load(BROTHERS + "adviser_smirk.png")
	_save(kit, KITS + "sergio.tres")
	return load(KITS + "sergio.tres")


func _alex_kit() -> AlexKitData:
	var T := AbilityData.Target
	var W := AbilityData.Weight
	var contacts: Array[ContactData] = []
	for row: Array in [
		# id, contact, call, target, weight, power, description, extra, cost, cooldown
		["site_clearance", "DiStefano Construction", "Site Clearance", T.ALL_ENEMIES, W.STANDARD, 170,
				"Heavy area damage.", {"tags": [&"call", &"blunt"], "charge_work": 30}, 3, 4],
		["alternate_side_parking", "Tow truck operator", "Alternate Side Parking", T.ENEMY, W.STANDARD, 250,
				"Remove one ordinary foe.", {"tags": [&"call"], "remove_foe": true, "charge_work": 25}, 3, 4],
		["on_the_house", "Astoria diner owner", "On the House", T.ALL_ALLIES, W.STANDARD, 0,
				"Party HP and SP recovery.", {"heal_percent": 30, "restore_stamina": 10}, 2, 3],
		["technical_difficulties", "Flushing electronics dealer", "Technical Difficulties", T.ENEMY, W.STANDARD, 0,
				"Disable equipment and eligible specials.", {"statuses": ["tech_trouble"]}, 2, 3],
		["bulk_pickup", "Whitestone sanitation crew", "Bulk Pickup", T.ALL_ENEMIES, W.STANDARD, 100,
				"Area damage and knockdown.", {"tags": [&"call", &"blunt"], "stagger_chance": 50}, 2, 3],
		["still_got_it", "Retired boxer", "Still Got It", T.ENEMY, W.STANDARD, 350,
				"Extreme single-target damage.", {"tags": [&"call", &"strike"], "charge_work": 30}, 3, 4],
		["sound_check", "Local DJ", "Sound Check", T.ALL_ALLIES, W.STANDARD, 0,
				"Party speed and critical boost.", {"statuses": ["sound_check"]}, 2, 3],
		["pending_litigation", "Personal injury attorney", "Pending Litigation", T.ALL_ENEMIES, W.STANDARD, 0,
				"Delay enemy turns.", {"shift_work": 35}, 2, 3],
		["sunday_ride", "Motorcycle club", "Sunday Ride", T.ALL_ENEMIES, W.QUICK, 90,
				"Multiple quick strikes.", {"tags": [&"call", &"strike"], "hits": 4}, 1, 2],
		["a_friendly_conversation", "Social club regulars", "A Friendly Conversation", T.ENEMY, W.STANDARD, 100,
				"Damage, intimidation and defense reduction.",
				{"tags": [&"call", &"strike"], "statuses": ["leaned_on"], "status_chance": 80}, 1, 2],
	]:
		var call: AbilityData = _ability("call_" + row[0], [row[0], row[2], 0, row[3], row[4], row[5], row[6], row[7]])
		_save(call, CONTACTS + row[0] + "_call.tres")
		var contact := ContactData.new()
		contact.id = StringName(row[0])
		contact.contact_name = row[1]
		contact.ability = load(CONTACTS + row[0] + "_call.tres")
		contact.influence_cost = row[8]
		contact.cooldown = row[9]
		_save(contact, CONTACTS + row[0] + ".tres")
		contacts.append(load(CONTACTS + row[0] + ".tres"))
	var kit := AlexKitData.new()
	kit.id = &"alex"
	kit.signature_name = "Phonebook"
	kit.ultimate_name = "Everybody Eats"
	kit.ultimate_description = "The whole phonebook at once: area attack, party heal and boost. Clears cooldowns."
	kit.contacts = contacts
	var equipped: Array[StringName] = [&"site_clearance", &"alternate_side_parking", &"on_the_house",
			&"sound_check", &"sunday_ride", &"a_friendly_conversation"]
	kit.equipped = equipped
	kit.eats_boost = _st["everybody_eats"]
	kit.call_portrait = load(BROTHERS + "heir_neutral.png")
	kit.eats_portrait = load(BROTHERS + "heir_smirk.png")
	_save(kit, KITS + "alex.tres")
	return load(KITS + "alex.tres")


func _darius_kit() -> DariusKitData:
	var kit := DariusKitData.new()
	kit.id = &"darius"
	kit.signature_name = "Heat"
	kit.ultimate_name = "Everything Must Go"
	kit.ultimate_description = "Spend the streak: every move he's got, then the scuff."
	kit.hot_portrait = load(FRIENDS + "darius_2002_grin.png")
	kit.scuff_portrait = load(FRIENDS + "darius_2002_angry.png")
	kit.juke_status = _st["juked"]
	_save(kit, KITS + "darius.tres")
	return load(KITS + "darius.tres")


func _tina_kit() -> TinaKitData:
	var kit := TinaKitData.new()
	kit.id = &"tina"
	kit.signature_name = "Orders"
	kit.ultimate_name = "Golden Hour"
	kit.ultimate_description = "Revive everyone, refill HP, clear debuffs, refill charges; one fatal hit survived each."
	kit.golden_status = _st["golden_hour"]
	kit.golden_portrait = load(FRIENDS + "tina_ems_reassuring.png")
	kit.order_portrait = load(FRIENDS + "tina_ems_command.png")
	kit.stabilize_portrait = load(FRIENDS + "tina_ems_focused.png")
	kit.exhausted_portrait = load(FRIENDS + "tina_ems_exhausted.png")
	_save(kit, KITS + "tina.tres")
	return load(KITS + "tina.tres")


func _attach(character: String, skills: Array[AbilityData], kit: KitData) -> void:
	var path: String = PARTY + character + ".tres"
	var data: CharacterData = load(path)
	data.skills = skills
	data.kit = kit
	_save(data, path)


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("can't save %s: %s" % [path, error_string(err)])
	resource.take_over_path(path)
