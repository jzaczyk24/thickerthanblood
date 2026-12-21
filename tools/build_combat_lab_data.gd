extends SceneTree
## Writes the Milestone 0.2 combat foundation's data: the four party members'
## stats from the design's aptitude table, and the PLACEHOLDER shared-rule
## skills, statuses, enemies and revive item the combat lab uses to exercise
## the rules. None of it is a character kit (those come later, from James).
##
##   godot --headless --path . -s res://tools/build_combat_lab_data.gd
##
## Everything it writes is derived: change the tables here and rerun.
## Numbers are first-pass playtest values (docs/COMBAT_DESIGN.md says keep
## them in data).

const ABILITIES: String = "res://data/abilities/dev/"
const STATUSES: String = "res://data/statuses/dev/"
const ENEMIES: String = "res://data/enemies/dev/"
const PARTY: String = "res://data/characters/"
const ITEMS: String = "res://data/items/"

## Aptitude letter -> value, per stat, anchored on Sergio's 0.1 numbers
## (HP 100, SP 30, STR 12, VIT 8, SPD 10): his A and B grades map to those.
## SP C is 28 so Darius can afford Run It Back (28 SP) at full.
const SCALE: Dictionary[String, Dictionary] = {
	"hp": {"S": 115, "A": 100, "B": 90, "C": 80, "D": 65},
	"sp": {"S": 45, "A": 36, "B": 30, "C": 28, "D": 18},
	"str": {"S": 14, "A": 12, "B": 10, "C": 8, "D": 6},
	"vit": {"S": 10, "A": 8, "B": 7, "C": 6, "D": 4},
	"spd": {"S": 14, "A": 12, "B": 10, "C": 8, "D": 7},
	"tec": {"S": 14, "A": 12, "B": 10, "C": 8, "D": 6},
	"lck": {"S": 14, "A": 12, "B": 10, "C": 8, "D": 6},
}
## docs/COMBAT_DESIGN.md, "Attributes and equipment": HP SP STR VIT SPD TEC LCK.
const APTITUDE: Dictionary[String, String] = {
	"sergio": "ABAABBB",
	"alex": "AABBCBB",
	"darius": "DCADSAS",
	"tina": "BSCBBSC",
}


func _initialize() -> void:
	for dir: String in [ABILITIES, STATUSES, ENEMIES]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var st: Dictionary = _statuses()
	_abilities(st)
	_party()
	_enemies()
	var revive := ItemData.new()
	revive.id = &"dev_revive"
	revive.display_name = "PLACEHOLDER revive"
	revive.description = "PLACEHOLDER: brings a fallen ally back with 30 HP. Combat lab only."
	revive.revive_health = 30
	_save(revive, ITEMS + "dev_revive.tres")
	# Darius's Fresh Out the Box reads this tag.
	var sneakers := EquipmentData.new()
	sneakers.id = &"dev_premium_sneakers"
	sneakers.display_name = "PLACEHOLDER premium sneakers"
	sneakers.description = "PLACEHOLDER: combat lab only. Tagged premium_sneakers."
	sneakers.kind = EquipmentData.Kind.FOOTWEAR
	var tags: Array[StringName] = [&"premium_sneakers"]
	sneakers.tags = tags
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/equipment/dev/"))
	_save(sneakers, "res://data/equipment/dev/premium_sneakers.tres")
	print("combat lab data written")
	quit()


static func stats_for(id: String) -> StatBlock:
	var grades: String = APTITUDE[id]
	var keys: Array[String] = ["hp", "sp", "str", "vit", "spd", "tec", "lck"]
	var v: Array[int] = []
	for i: int in keys.size():
		v.append(SCALE[keys[i]][grades[i]])
	return StatBlock.make(v[0], v[1], v[2], v[3], v[4], v[5], v[6])


func _party() -> void:
	# Sergio is data/characters/player.tres (the 0.1 street fighter); only
	# his TEC and LCK come from here, written by hand into that file.
	var looks: Dictionary[String, Array] = {
		"alex": ["Alex", "res://assets/portraits/brothers/64/heir_neutral.png", "res://assets/characters/alex/alex_frames.tres", 64],
		"darius": ["Darius", "res://assets/portraits/party/64/darius_2002_neutral.png", "res://assets/combat/party/darius_battle.tres", 64],
		"tina": ["Tina", "res://assets/portraits/party/64/tina_ems_focused.png", "res://assets/combat/party/tina_battle.tres", 64],
	}
	for id: String in looks:
		# Keep the kit and skills tools/build_kits_data.gd attached.
		var path: String = PARTY + id + ".tres"
		var data: CharacterData = load(path) if ResourceLoader.exists(path) else CharacterData.new()
		data.id = StringName(id)
		data.display_name = looks[id][0]
		data.base_stats = stats_for(id)
		data.portrait = load(looks[id][1])
		if looks[id][2] != "":
			data.battle_frames = load(looks[id][2])
		data.battle_sprite_height = looks[id][3]
		_save(data, PARTY + id + ".tres")


func _statuses() -> Dictionary:
	var out: Dictionary = {}
	for row: Array in [
		# id, name, harmful, duration, str, vit, spd, tec, lck, stun, tick
		["slowed", "PLACEHOLDER Slowed", true, 2, 0, 0, -30, 0, 0, false, 0],
		["hasted", "PLACEHOLDER Hasted", false, 2, 0, 0, 30, 0, 0, false, 0],
		["weakened", "PLACEHOLDER Weakened", true, 2, -25, 0, 0, 0, 0, false, 0],
		["defended", "PLACEHOLDER Defended", false, 2, 0, 50, 0, 0, 0, false, 0],
		["stunned", "PLACEHOLDER Stunned", true, 1, 0, 0, 0, 0, 0, true, 0],
		["bleeding", "PLACEHOLDER Bleeding", true, 3, 0, 0, 0, 0, 0, false, 5],
		["regen", "PLACEHOLDER Regen", false, 3, 0, 0, 0, 0, 0, false, -5],
		["pumped", "PLACEHOLDER Pumped", false, 3, 30, 0, 0, 0, 0, false, 0],
	]:
		var s := StatusData.new()
		s.id = StringName(row[0])
		s.display_name = row[1]
		s.description = "PLACEHOLDER: shared-rule test status."
		s.harmful = row[2]
		s.duration = row[3]
		s.strength_percent = row[4]
		s.vitality_percent = row[5]
		s.speed_percent = row[6]
		s.technique_percent = row[7]
		s.luck_percent = row[8]
		s.stun = row[9]
		s.tick_percent = row[10]
		_save(s, STATUSES + row[0] + ".tres")
		out[row[0]] = load(STATUSES + row[0] + ".tres")
	# Tagged statuses the equipment immunities answer (Mirrored Aviators,
	# the Knicks ring, the gym shirt).
	for row: Array in [
		["blinded", "PLACEHOLDER Blind", [&"blind"], {"technique_percent": -50}],
		["despair", "PLACEHOLDER Despair", [&"despair"], {"strength_percent": -25}],
		["shaken", "PLACEHOLDER Intimidated", [&"intimidation"], {"strength_percent": -15}],
	]:
		var s := StatusData.new()
		s.id = StringName(row[0])
		s.display_name = row[1]
		s.description = "PLACEHOLDER: equipment immunity test status."
		s.harmful = true
		s.duration = 2
		var tags: Array[StringName] = []
		tags.assign(row[2])
		s.tags = tags
		var extra: Dictionary = row[3]
		for key: String in extra:
			s.set(key, extra[key])
		_save(s, STATUSES + row[0] + ".tres")
		out[row[0]] = load(STATUSES + row[0] + ".tres")
	return out


func _abilities(st: Dictionary) -> void:
	var T := AbilityData.Target
	var W := AbilityData.Weight
	for row: Array in [
		# id, name, sp, target, weight, power, extra
		["jab", "Jab", 4, T.ENEMY, W.QUICK, 80, {}],
		["haymaker", "Haymaker", 10, T.ENEMY, W.HEAVY, 220, {"stagger_chance": 40}],
		["guard_break", "Guard Break", 8, T.ENEMY, W.STANDARD, 100, {"guard_break": true}],
		["flurry", "Flurry", 8, T.ENEMY, W.STANDARD, 140, {"hits": 4}],
		["sweep", "Sweep", 12, T.ALL_ENEMIES, W.STANDARD, 90, {}],
		["slow", "Slow", 6, T.ENEMY, W.STANDARD, 0, {"statuses": ["slowed"]}],
		["stun", "Stun", 8, T.ENEMY, W.STANDARD, 60, {"statuses": ["stunned"], "status_chance": 50}],
		["bleed", "Bleed", 6, T.ENEMY, W.QUICK, 50, {"statuses": ["bleeding"], "status_chance": 70}],
		["delay", "Delay", 8, T.ENEMY, W.STANDARD, 0, {"shift_work": 35}],
		["dispel", "Dispel", 8, T.ENEMY, W.STANDARD, 0, {"dispel": true}],
		["heal", "Heal", 6, T.ALLY, W.STANDARD, 0, {"heal_percent": 30}],
		["revive", "Revive", 20, T.FALLEN_ALLY, W.HEAVY, 0, {"revive_percent": 40}],
		["cleanse", "Cleanse", 8, T.ALLY, W.QUICK, 0, {"cleanse": true}],
		["haste", "Haste", 8, T.ALLY, W.STANDARD, 0, {"statuses": ["hasted"]}],
		["fortify", "Fortify", 14, T.ALL_ALLIES, W.STANDARD, 0, {"statuses": ["defended"]}],
		["advance", "Advance", 12, T.OTHER_ALLY, W.STANDARD, 0, {"shift_work": -35}],
		["cover", "Cover", 6, T.OTHER_ALLY, W.QUICK, 0, {"intercept": true}],
		["weaken", "Weaken", 6, T.ENEMY, W.STANDARD, 0, {"statuses": ["weakened"]}],
		["pump", "Pump Up", 6, T.SELF, W.STANDARD, 0, {"statuses": ["pumped"]}],
		["flash", "Flash", 6, T.ENEMY, W.STANDARD, 0, {"statuses": ["blinded"], "status_chance": 90}],
		["bad_news", "Bad News", 6, T.ENEMY, W.STANDARD, 0, {"statuses": ["despair"], "status_chance": 90}],
		["stare_down", "Stare Down", 6, T.ENEMY, W.STANDARD, 0, {"statuses": ["shaken"], "status_chance": 90}],
	]:
		var a := AbilityData.new()
		a.id = StringName("dev_" + row[0])
		a.display_name = "PLACEHOLDER " + row[1]
		a.description = "PLACEHOLDER: shared-rule test move, not a character kit."
		a.stamina_cost = row[2]
		a.target = row[3]
		a.weight = row[4]
		a.power_percent = row[5]
		var extra: Dictionary = row[6]
		for key: String in extra:
			if key == "statuses":
				var list: Array[StatusData] = []
				for sid: String in extra[key]:
					list.append(st[sid])
				a.statuses = list
			else:
				a.set(key, extra[key])
		_save(a, ABILITIES + row[0] + ".tres")


func _enemies() -> void:
	for row: Array in [
		# id, name, stats [hp sp str vit spd tec lck], skills, chance, weak to, steal, boss
		["punk", "PLACEHOLDER punk", [45, 10, 9, 3, 11, 6, 6], ["jab"], 0.3, [&"kick"], "candy_bar", false],
		["heavy", "PLACEHOLDER heavy", [140, 20, 16, 9, 6, 6, 4], ["haymaker", "guard_break"], 0.35, [&"grapple"], "sandwich", false],
		["quick", "PLACEHOLDER quick", [55, 20, 8, 3, 22, 10, 10], ["jab", "bleed"], 0.3, [&"sweep"], "chips", false],
		["shot_caller", "PLACEHOLDER shot caller", [80, 40, 10, 6, 10, 12, 8], ["haste", "slow", "stun"], 0.6, [&"ranged"], "spark_cola", false],
		["heckler", "PLACEHOLDER heckler", [60, 40, 9, 4, 12, 10, 8], ["flash", "bad_news", "stare_down", "delay"], 0.7, [&"strike"], "chips", false],
		["boss", "PLACEHOLDER boss", [420, 60, 15, 10, 11, 12, 8], ["pump", "haymaker", "stun"], 0.5, [&"blunt"], "turbolixr", true],
	]:
		var data := CharacterData.new()
		data.id = StringName("dev_" + row[0])
		data.display_name = row[1]
		var v: Array = row[2]
		data.base_stats = StatBlock.make(v[0], v[1], v[2], v[3], v[4], v[5], v[6])
		var skills: Array[AbilityData] = []
		for sid: String in row[3]:
			skills.append(load(ABILITIES + sid + ".tres"))
		data.skills = skills
		data.special = skills[0]
		data.special_chance = row[4]
		var weak: Array[StringName] = []
		weak.assign(row[5])
		data.weaknesses = weak
		data.steal_item = load(ITEMS + row[6] + ".tres")
		data.is_boss = row[7]
		_save(data, ENEMIES + row[0] + ".tres")


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("can't save %s: %s" % [path, error_string(err)])
	resource.take_over_path(path)
