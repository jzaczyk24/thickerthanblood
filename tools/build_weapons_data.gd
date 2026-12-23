extends SceneTree
## Writes the melee weapons from docs/COMBAT_DESIGN.md ("Melee weapons"):
## the seven families (basic attack grades and proficiency bonuses), the
## ordinary finds, the eight neighborhood grails with their skills (BAH
## GAWD, Cuando Lleguemos a Casa), the four personal ultimate weapons (Put
## It on My Tab), the weapon statuses and who favors which family.
##
##   godot --headless --path . -s res://tools/build_combat_lab_data.gd
##   godot --headless --path . -s res://tools/build_kits_data.gd
##   godot --headless --path . -s res://tools/build_equipment_data.gd
##   godot --headless --path . -s res://tools/build_weapons_data.gd
##
## Everything it writes is derived: change the tables here and rerun. Names,
## effects and the italic item descriptions are the design's, verbatim.
## Numbers (grades turned into percent, prices, chances) are first-pass
## PLACEHOLDER values. Descriptions the design doesn't give say PLACEHOLDER.

const ROOT: String = "res://data/equipment/"
const WEAPONS: String = "res://data/equipment/weapons/"
const FAMILIES: String = "res://data/weapons/families/"
const STATUSES: String = "res://data/statuses/weapons/"
const SKILLS: String = "res://data/abilities/weapons/"
const PARTY: String = "res://data/characters/"
const K := EquipmentData.Kind
const F := EquipmentData.Family
const T := AbilityData.Target
const W := AbilityData.Weight
const PLACEHOLDER: String = "PLACEHOLDER description."

## Letter grades as numbers: basic power (percent of STR), recovery (work),
## stagger chance.
const POWER: Dictionary = {"S": 130, "A": 115, "B": 100, "C": 85, "D": 70}
const RECOVERY: Dictionary = {"S": 70.0, "A": 85.0, "B": 100.0, "C": 120.0, "D": 140.0}
const STAGGER: Dictionary = {"S": 30, "A": 20, "B": 10, "C": 0, "D": 0}

var _skills: Dictionary[String, AbilityData] = {}
var _count: int = 0


func _initialize() -> void:
	for dir: String in [WEAPONS + "ordinary/", WEAPONS + "grails/", WEAPONS + "personal/", FAMILIES, STATUSES, SKILLS]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	# The Golden Gloves moved here from neighborhood/ (same id).
	var old: String = ProjectSettings.globalize_path(ROOT + "neighborhood/the_golden_gloves.tres")
	if FileAccess.file_exists(old):
		DirAccess.remove_absolute(old)
	_statuses()
	_families()
	_weapon_skills()
	_ordinary()
	_grails()
	_personal()
	_favored()
	print("weapon data written: %d weapons" % _count)
	quit()


# ---- statuses ---------------------------------------------------------------

func _statuses() -> void:
	_status("disarmed", "Disarmed", "PLACEHOLDER: weapon knocked loose. Weaker attacks.", 2,
			{"strength_percent": -25, "tags": [&"disarm"]})
	_status("bleeding", "Bleeding", "PLACEHOLDER: loses HP each turn.", 3,
			{"tick_percent": 5, "tags": [&"bleed"]})
	_status("blinded", "Blinded", "PLACEHOLDER: can't see straight. Worse accuracy.", 2,
			{"technique_percent": -50, "tags": [&"blind"]})
	_status("confused", "Confused", "PLACEHOLDER: rattled. Worse accuracy and luck (no confusion behavior yet).", 2,
			{"technique_percent": -25, "luck_percent": -25, "tags": [&"confusion"]})
	_status("stunned", "Stunned", "PLACEHOLDER: loses the next turn.", 1, {"stun": true})
	_status("heavily_intimidated", "Heavily intimidated", "PLACEHOLDER: shaken badly. Weaker and slower.", 3,
			{"strength_percent": -20, "speed_percent": -10, "tags": [&"intimidation"]})


func _status(id_: String, title: String, text: String, turns: int, extra: Dictionary) -> void:
	var st := StatusData.new()
	st.id = StringName(id_)
	st.display_name = title
	st.description = text
	st.duration = turns
	for key: String in extra:
		if key == "tags":
			var tags: Array[StringName] = []
			tags.assign(extra[key])
			st.tags = tags
		else:
			st.set(key, extra[key])
	_save(st, STATUSES + id_ + ".tres")


# ---- families ---------------------------------------------------------------

## The family table: damage, speed, stagger grades and the specialty.
## Bare hands get quick recovery (the design: quick for bare-handed basics,
## standard for the nightstick, heavy for the sledgehammer).
func _families() -> void:
	var prof := func(effect: StringName, title: String, text: String, amount: int, extra: Dictionary = {}) -> PassiveData:
		return _passive(effect, title, text, amount, _with(extra, {"group": &"proficiency"}))
	_family(F.UNARMED, "Unarmed", "BSC", "Combos, counters and SP recovery", 0, [
		prof.call(&"combo_damage", "Unarmed proficiency", "Multi-hit moves deal 10% more damage.", 10,
				{"affects": "Combos"}),
		prof.call(&"counter_damage", "Unarmed proficiency", "Counters deal 25% more damage.", 25,
				{"affects": "Counters"}),
		prof.call(&"sp_on_contact", "Unarmed proficiency", "Restore 2 SP when an attack connects.", 2,
				{"affects": "SP"})])
	_family(F.FIST, "Fist weapons", "AAC",
			"Critical hits and defense penetration at the cost of defensive options", 65, [
		prof.call(&"crit_points", "Fist proficiency", "+10 critical chance.", 10, {"affects": "Criticals"}),
		prof.call(&"bypass", "Fist proficiency", "Ignore 15% of defense.", 15, {"affects": "Defense bypass"})])
	_family(F.ONE_HANDED_BLUNT, "One-handed blunt", "ABA", "Disarming and flexible recovery", 0, [
		prof.call(&"disarm", "One-handed proficiency", "Hits can disarm (20%).", 20, {"affects": "Disarms"}),
		prof.call(&"recovery_flex", "One-handed proficiency", "Heavy skills recover in standard time.", 1,
				{"affects": "Recovery"})])
	_family(F.TWO_HANDED_BLUNT, "Two-handed blunt", "SDS", "Guard breaks and crowd control", 0, [
		prof.call(&"guard_damage", "Two-handed proficiency", "Hits can break guard (25%).", 25,
				{"affects": "Guard breaks"}),
		prof.call(&"area_damage", "Two-handed proficiency", "Area moves deal 15% more damage.", 15,
				{"affects": "Area moves"})])
	_family(F.BLADE, "Blades", "AAD", "Bleeding and pressure against lightly armored targets", 0, [
		prof.call(&"inflict", "Blade proficiency", "Hits can cause Bleeding (25%).", 25,
				{"tags": [&"bleeding"], "affects": "Bleeding"}),
		prof.call(&"vs_light_armor", "Blade proficiency", "20% more damage against lightly armored foes (VIT 8 or less).",
				20, {"limit": 8, "affects": "Light armor"})])
	_family(F.DEFENSIVE, "Defensive", "CBA", "Interception and incapacitation", 0, [
		prof.call(&"intercept_reduction", "Defensive proficiency", "Take 25% less damage when intercepting.", 25,
				{"affects": "Interceptions"}),
		prof.call(&"inflict", "Defensive proficiency", "Hits can stun (10%).", 10,
				{"tags": [&"stunned"], "affects": "Stuns"})])
	_family(F.IMPROVISED, "Improvised", "BBC", "Item-specific tricks", 0, [])


func _family(family: EquipmentData.Family, title: String, grades: String, specialty: String, guard: int,
		proficiency: Array) -> void:
	var data := FamilyData.new()
	data.family = family
	data.display_name = title
	data.specialty = specialty
	data.grades = "Damage %s · Speed %s · Stagger %s" % [grades[0], grades[1], grades[2]]
	data.basic_power_percent = POWER[grades[0]]
	data.basic_recovery = RECOVERY[grades[1]]
	data.basic_stagger_chance = STAGGER[grades[2]]
	data.guard_percent = guard
	var list: Array[PassiveData] = []
	list.assign(proficiency)
	data.proficiency = list
	_save(data, FAMILIES + String(EquipmentData.Family.keys()[family]).to_lower() + ".tres")


# ---- skills -----------------------------------------------------------------

func _weapon_skills() -> void:
	_skill("bah_gawd", "BAH GAWD", "A heavy single-target swing.", 18, T.ENEMY, W.HEAVY, 260,
			{"effect": &"bah_gawd", "tags": [&"blunt"], "stagger_chance": 30})
	_skill("cuando_lleguemos_a_casa", "Cuando Lleguemos a Casa",
			"Apply Dread to all present enemies. At the end of each target's third turn, one unavoidable hit. You knew this was coming.",
			20, T.ALL_ENEMIES, W.STANDARD, 0, {"effect": &"dread", "dread_power_percent": 180, "counterable": false})
	_skill("put_it_on_my_tab", "Put It on My Tab",
			"Spend three Heat: another ally moves up and their next ordinary damaging action is a guaranteed critical against one chosen target.",
			0, T.OTHER_ALLY, W.QUICK, 0, {"effect": &"put_on_my_tab"})


func _skill(id_: String, title: String, text: String, sp: int, target: AbilityData.Target,
		weight: AbilityData.Weight, power: int, extra: Dictionary) -> void:
	var a := AbilityData.new()
	a.id = StringName(id_)
	a.display_name = title
	a.description = text
	a.stamina_cost = sp
	a.target = target
	a.weight = weight
	a.power_percent = power
	for key: String in extra:
		if key == "tags":
			var tags: Array[StringName] = []
			tags.assign(extra[key])
			a.tags = tags
		else:
			a.set(key, extra[key])
	_save(a, SKILLS + id_ + ".tres")
	_skills[id_] = load(SKILLS + id_ + ".tres")


# ---- ordinary finds ---------------------------------------------------------

## "Ordinary finds": each with its reason to keep it.
func _ordinary() -> void:
	var d: String = "ordinary/"
	# Unarmed and fists. Bare Knuckles, Boxing Wraps and Leather Gloves are
	# bare hands with something on them: family Unarmed.
	_weapon(d, "bare_knuckles", "Bare Knuckles", F.UNARMED, 0, 1, [
		_passive(&"sp_on_contact", "Bare Knuckles", "Restore 4 SP when an attack connects.", 4, {"affects": "SP"})])
	_weapon(d, "boxing_wraps", "Boxing Wraps", F.UNARMED, 1500, 1, [
		_passive(&"combo_damage", "Boxing Wraps", "Multi-hit moves deal 20% more damage.", 20, {"affects": "Combos"})])
	_weapon(d, "leather_gloves", "Leather Gloves", F.UNARMED, 2500, 2, [
		_passive(&"counter_damage", "Leather Gloves", "Counters deal 40% more damage.", 40, {"affects": "Counters"})])
	_weapon(d, "weighted_gloves", "Weighted Gloves", F.FIST, 3000, 3, [
		_passive(&"stagger_points", "Weighted Gloves", "+15 stagger chance.", 15, {"affects": "Stagger"})])
	_weapon(d, "brass_knuckles", "Brass Knuckles", F.FIST, 3500, 3, [], {"bypass": 25})
	_weapon(d, "imported_fighting_gloves", "Imported Fighting Gloves", F.FIST, 5000, 3, [
		_passive(&"crit_points", "Imported Fighting Gloves", "+15 critical chance.", 15, {"affects": "Criticals"})])
	# One-handed blunt.
	_weapon(d, "wooden_baton", "Wooden Baton", F.ONE_HANDED_BLUNT, 1500, 3, [
		_passive(&"stagger_points", "Wooden Baton", "+10 stagger chance.", 10, {"affects": "Stagger"})])
	_weapon(d, "tire_iron", "Tire Iron", F.ONE_HANDED_BLUNT, 2000, 4, [
		_passive(&"vs_protected", "Tire Iron", "25% more damage against guarding or defense-boosted foes.", 25,
				{"affects": "Protected foes"})])
	_weapon(d, "police_nightstick", "Police Nightstick", F.ONE_HANDED_BLUNT, 3000, 4, [
		_passive(&"disarm", "Police Nightstick", "Hits can disarm (35%).", 35, {"affects": "Disarms"})])
	_weapon(d, "claw_hammer", "Claw Hammer", F.ONE_HANDED_BLUNT, 2500, 4, [
		_passive(&"crit_damage", "Claw Hammer", "Critical hits deal 25% more damage.", 25, {"affects": "Criticals"})])
	_weapon(d, "lead_pipe", "Lead Pipe", F.ONE_HANDED_BLUNT, 2500, 5, [
		_passive(&"stagger_points", "Lead Pipe", "+25 stagger chance.", 25, {"affects": "Stagger"})])
	_weapon(d, "black_walnut_cane", "Black Walnut Cane", F.ONE_HANDED_BLUNT, 4000, 3, [
		_passive(&"counter_points", "Black Walnut Cane", "+15 counter chance.", 15, {"affects": "Counters"})])
	# Two-handed blunt. The aluminum bat keeps the prototype's id and file.
	_weapon(d, "wooden_baseball_bat", "Wooden Baseball Bat", F.TWO_HANDED_BLUNT, 2000, 5, [], {
		"power": 115, "recovery": 120.0})
	_weapon("", "aluminum_bat", "Aluminum Baseball Bat", F.TWO_HANDED_BLUNT, 1200, 4, [
		_passive(&"stagger_points", "Aluminum Baseball Bat", "+15 stagger chance.", 15, {"affects": "Stagger"})])
	_weapon(d, "hockey_stick", "Hockey Stick", F.TWO_HANDED_BLUNT, 2500, 5, [
		_passive(&"area_damage", "Hockey Stick", "Sweeps (area moves) deal 25% more damage.", 25,
				{"affects": "Area moves"})])
	_weapon(d, "crowbar", "Crowbar", F.TWO_HANDED_BLUNT, 2500, 5, [
		_passive(&"guard_damage", "Crowbar", "Hits can break guard (50%).", 50, {"affects": "Guard breaks"})])
	_weapon(d, "sledgehammer", "Sledgehammer", F.TWO_HANDED_BLUNT, 4000, 9, [], {
		"power": 150, "recovery": TurnTimeline.HEAVY})
	_weapon(d, "demolition_hammer", "Demolition Hammer", F.TWO_HANDED_BLUNT, 6000, 7, [
		_passive(&"guard_damage", "Demolition Hammer", "Always damages guard on contact.", 100,
				{"affects": "Guard breaks"})])
	# Blades.
	_weapon(d, "pocketknife", "Pocketknife", F.BLADE, 1000, 2, [], {"recovery": TurnTimeline.QUICK})
	_weapon(d, "box_cutter", "Box Cutter", F.BLADE, 800, 1, [
		_passive(&"inflict", "Box Cutter", "Hits can cause Bleeding (50%).", 50,
				{"tags": [&"bleeding"], "affects": "Bleeding"})], {"power": 85})
	_weapon(d, "switchblade", "Switchblade", F.BLADE, 2500, 3, [
		_passive(&"crit_points", "Switchblade", "+15 critical chance.", 15, {"affects": "Criticals"})])
	_weapon(d, "hunting_knife", "Hunting Knife", F.BLADE, 3500, 4, [
		_passive(&"single_damage", "Hunting Knife", "Single-target moves deal 20% more damage.", 20,
				{"affects": "Single target"})])
	_weapon(d, "stiletto", "Stiletto", F.BLADE, 4000, 3, [], {"bypass": 30})
	_weapon(d, "straight_razor", "Straight Razor", F.BLADE, 3000, 3, [
		_passive(&"vs_bleeding", "Straight Razor", "30% more damage against bleeding foes.", 30,
				{"affects": "Bleeding foes"})])
	# Defensive.
	_weapon(d, "heavy_flashlight", "Heavy Flashlight", F.DEFENSIVE, 1500, 2, [
		_passive(&"accuracy", "Heavy Flashlight", "+15 accuracy.", 15, {"affects": "Accuracy"})])
	_weapon(d, "collapsible_baton", "Collapsible Baton", F.DEFENSIVE, 3000, 3, [
		_passive(&"disarm", "Collapsible Baton", "Hits can disarm (35%).", 35, {"affects": "Disarms"})])
	_weapon(d, "reinforced_flashlight", "Reinforced Flashlight", F.DEFENSIVE, 2500, 3, [
		_passive(&"stagger_points", "Reinforced Flashlight", "+15 stagger chance.", 15, {"affects": "Stagger"})])
	_weapon(d, "rescue_tool", "Rescue Tool", F.DEFENSIVE, 3500, 3, [
		_passive(&"guard_damage", "Rescue Tool", "Hits can break guard (50%).", 50, {"affects": "Guard breaks"})])
	_weapon(d, "training_baton", "Training Baton", F.DEFENSIVE, 2000, 2, [
		_passive(&"counter_points", "Training Baton", "+15 counter chance.", 15, {"affects": "Counters"})])
	# Improvised: each sets its own grades.
	_weapon(d, "rolled_up_newspaper", "Rolled-Up Newspaper", F.IMPROVISED, 100, 0, [
		_passive(&"inflict", "Rolled-Up Newspaper", "Hits can blind (25%).", 25,
				{"tags": [&"blinded"], "affects": "Blind"})], {"power": 70, "recovery": TurnTimeline.QUICK})
	_weapon(d, "frozen_turkey", "Frozen Turkey", F.IMPROVISED, 2000, 5, [
		_passive(&"stagger_points", "Frozen Turkey", "+30 stagger chance.", 30, {"affects": "Stagger"})],
			{"power": 110, "recovery": TurnTimeline.HEAVY})
	_weapon(d, "pool_cue", "Pool Cue", F.IMPROVISED, 1500, 3, [
		_passive(&"accuracy", "Pool Cue", "+15 accuracy.", 15, {"affects": "Accuracy"}),
		_passive(&"crit_points", "Pool Cue", "+5 critical chance.", 5, {"affects": "Criticals"})])
	_weapon(d, "umbrella", "Umbrella", F.IMPROVISED, 1000, 1, [
		_passive(&"evasion_points", "Umbrella", "+10 evasion.", 10, {"affects": "Evasion"})])
	_weapon(d, "folding_chair", "Folding Chair", F.IMPROVISED, 1500, 4, [
		_passive(&"vs_incapacitated", "Folding Chair", "30% more damage against stunned foes.", 30,
				{"affects": "Stunned foes"})])
	_weapon(d, "snow_shovel", "Snow Shovel", F.IMPROVISED, 1500, 4, [
		_passive(&"area_damage", "Snow Shovel", "Sweeps (area moves) deal 20% more damage.", 20,
				{"affects": "Area moves"})], {"recovery": 120.0})
	_weapon(d, "steering_wheel_lock", "Steering Wheel Lock", F.IMPROVISED, 2000, 4, [
		_passive(&"guard_damage", "Steering Wheel Lock", "Hits can break guard (40%).", 40,
				{"affects": "Guard breaks"})])
	_weapon(d, "boombox", "Boombox", F.IMPROVISED, 4000, 4, [
		_passive(&"inflict", "Boombox", "Hits can confuse (25%).", 25, {"tags": [&"confused"], "affects": "Confusion"})],
			{"recovery": 120.0})


# ---- neighborhood grails ----------------------------------------------------

func _grails() -> void:
	var d: String = "grails/"
	var grail := {"unique": true, "tracks": true}
	_weapon(d, "la_chancla", "La Chancla", F.ONE_HANDED_BLUNT, 0, 4, [
		_passive(&"never_miss", "La Chancla", "Always connects against a valid target.", 1, {"affects": "Accuracy"}),
		_passive(&"reach_any", "La Chancla", "Reaches anywhere on the field. The throw returns it to the wielder.", 1,
				{"affects": "Targeting"}),
		_passive(&"crit_points", "La Chancla", "+25 critical chance.", 25, {"affects": "Criticals"}),
		_passive(&"inflict", "La Chancla", "Inflicts heavy intimidation (60%).", 60,
				{"tags": [&"heavily_intimidated"], "affects": "Intimidation"}),
		_passive(&"immune", "La Chancla", "Cannot be disarmed.", 0, {"tags": [&"disarm"], "affects": "Disarms"})],
			_with(grail, {"text": "Size 7. Floral pattern. Covered in blood.",
				"skills": ["cuando_lleguemos_a_casa"]}))
	_weapon(d, "the_golden_gloves", "The Golden Gloves", F.FIST, 0, 3, [
		_passive(&"streak_damage", "Golden Gloves",
				"Each consecutive successful attack adds 5% damage up to 15%. A miss resets the streak.", 5,
				{"limit": 15, "affects": "Attacks"}),
		_passive(&"counter_advance", "Golden Gloves",
				"A successful counter advances the wearer once per incoming action.", 35, {"affects": "Counters"})],
			_with(grail, {"unarmed": true, "bypass": 30,
				"text": "The leather is cracked. The stitching has been repaired three times. The man who wore them went 38–2."}))
	_weapon(d, "the_shop_steward", "The Shop Steward", F.ONE_HANDED_BLUNT, 0, 5, [
		_passive(&"counter_after_cover", "The Shop Steward", "Counter after covering an ally.", 1,
				{"affects": "Counters"}),
		_passive(&"low_ally_hunter", "The Shop Steward",
				"Extra damage to an enemy targeting an ally below 25% HP.", 25, {"affects": "Attacks"}),
		_passive(&"sp_on_guard_break", "The Shop Steward", "Restore 5 SP on breaking guard.", 5, {"affects": "SP"}),
		_passive(&"site_clearance_marks", "The Shop Steward",
				"During Site Clearance the wearer taps the handle twice. The crew hits the marked target’s guard first.",
				1, {"affects": "Site Clearance"})],
			_with(grail, {"text": "A framing hammer. D.S. is stamped into the handle, somewhere under forty years of concrete dust."}))
	_weapon(d, "the_kid", "The Kid", F.TWO_HANDED_BLUNT, 0, 7, [
		_passive(&"str_streak", "The Kid", "+5% STR per consecutive connecting attack, up to 15%. A miss resets it.", 5,
				{"limit": 15, "affects": "Attacks"}),
		_passive(&"fourth_crit", "The Kid", "Every fourth consecutive connection is a guaranteed critical.", 4,
				{"affects": "Criticals"}),
		_passive(&"crit_ignores_guard", "The Kid", "Criticals ignore Guard.", 1, {"affects": "Criticals"}),
		_passive(&"ko_callout", "The Kid", "A clean wooden crack on a knockout.", 1,
				{"tags": [&"CRACK!"], "affects": "Knockouts"})],
			_with(grail, {"text": "White ash. Black lettering. A faded number 8 on the knob. Somebody wrote “Believe” underneath the tape."}))
	_weapon(d, "the_heavyweight", "The Heavyweight", F.TWO_HANDED_BLUNT, 0, 14, [
		_passive(&"guard_damage", "The Heavyweight", "Breaks an ordinary guard on contact.", 100,
				{"affects": "Guard breaks"}),
		_passive(&"boss_stagger_double", "The Heavyweight", "Double stagger against bosses.", 1, {"affects": "Stagger"}),
		_passive(&"splash_on_break", "The Heavyweight",
				"A guard break deals splash damage once. Splash cannot trigger another splash.", 50,
				{"affects": "Guard breaks"})],
			_with(grail, {"speed": -6, "recovery": TurnTimeline.HEAVY,
				"text": "A demolition hammer from a building that no longer exists."}))
	_weapon(d, "sunday_best", "Sunday Best", F.BLADE, 0, 5, [
		_passive(&"crit_bleed_evasion", "Sunday Best",
				"Criticals inflict Bleeding and raise evasion until the wielder’s next turn.", 1,
				{"limit": 20, "affects": "Criticals"}),
		_passive(&"advance_vs_bleeding", "Sunday Best",
				"Hitting an already bleeding target advances the wielder once per action.", 35,
				{"affects": "Turn order"})],
			_with(grail, {"text": "An imported Italian straight razor with a mother-of-pearl handle. The barber who owned it shaved three generations of the same families."}))
	_weapon(d, "the_sunday_gravy", "The Sunday Gravy", F.IMPROVISED, 0, 5, [
		_passive(&"item_heal", "The Sunday Gravy", "Food served by the wielder restores double HP.", 100,
				{"affects": "Healing items"}),
		_passive(&"immune", "The Sunday Gravy", "Immune to disarming.", 0, {"tags": [&"disarm"], "affects": "Disarms"}),
		_passive(&"inflict", "The Sunday Gravy", "Hits can stun (15%).", 15, {"tags": [&"stunned"], "affects": "Stuns"}),
		_passive(&"crit_callout", "The Sunday Gravy", "Every critical gets a ludicrously loud CLANG.", 1,
				{"tags": [&"CLANG!"], "affects": "Criticals"})],
			_with(grail, {"text": "A cast-iron skillet. Older than everyone in your party. Better maintained, too."}))
	_weapon(d, "fold_the_world", "Fold the World", F.IMPROVISED, 0, 6, [
		_passive(&"threat_on_hit", "Fold the World", "Hits raise threat.", 1, {"limit": 3, "affects": "Threat"}),
		_passive(&"vs_incapacitated", "Fold the World",
				"Bonus damage to incapacitated opponents. Against a staggered boss, spends the finisher window.", 30,
				{"affects": "Stunned foes"})],
			_with(grail, {"inscription": "FTW · 5/14/98", "skills": ["bah_gawd"],
				"text": "A “souvenir” from the Stag Lodge from the night Tank Malone declared himself Fold the World champion."}))


# ---- personal ultimate weapons ----------------------------------------------

func _personal() -> void:
	var d: String = "personal/"
	var mine := {"unique": true, "sellable": false, "discardable": false, "bulk_sellable": false}
	# Never carried: the empty weapon slot itself once unlocked (CharacterState).
	_weapon(d, "his_fathers_hands", "His Father’s Hands", F.UNARMED, 0, 0, [
		_passive(&"counter_sp", "His Father’s Hands", "Counters restore 5 SP on contact.", 5, {"affects": "Counters"}),
		_passive(&"interception_double_mark", "His Father’s Hands",
				"The first successful interception after each normal Sergio turn earns a second Made in Queens mark. Cap at four. One incoming action never awards more than two.",
				1, {"limit": 4, "affects": "Made in Queens"}),
		_passive(&"immune", "His Father’s Hands", "Cannot be sold, taken or disarmed.", 0,
				{"tags": [&"disarm"], "affects": "Disarms"}),
		_passive(&"ultimate_note", "His Father’s Hands",
				"PLACEHOLDER: Sergio finishes with the little combination his father taught him.", 0,
				{"affects": "Made in Queens"})],
			_with(mine, {"unarmed": true, "allowed": [&"player"], "tags": [&"mastery"],
				"text": "He taught you more than you realized."}))
	_weapon(d, "the_walking_stick", "The Walking Stick", F.ONE_HANDED_BLUNT, 0, 4, [
		_passive(&"guard_cover", "I’m Here",
				"When Alex Guards, choose another standing ally. He takes the next interceptable hit for them before his next normal turn. If he takes it: one Influence and one cooling contact ticks down.",
				1, {"affects": "Guard"}),
		_passive(&"ultimate_note", "The Walking Stick",
				"Alex sets the cane against the wall and takes the heavy end of a table as the crew arrives.\nThe phone rings in his pocket. Somebody else picks it up.",
				0, {"affects": "Everybody Eats"})],
			_with(mine, {"allowed": [&"alex"], "tracks": true,
				"text": "Black walnut. A brass ferrule. Somebody’s put a rubber tip on it so it won’t mark up the good floors."}))
	_weapon(d, "paid_in_full", "Paid in Full", F.FIST, 0, 4, [
		_passive(&"ultimate_note", "Paid in Full", "Before the beat drops, he tightens the tape with his teeth.", 0,
				{"limit": 1, "affects": "Everything Must Go"})],
			_with(mine, {"allowed": [&"darius"], "unarmed": true, "tracks": true, "skills": ["put_it_on_my_tab"],
				"text": "Gray work gloves. Black rubber palms. A strip of masking tape across each wrist says DARIUS in somebody else’s handwriting."}))
	_weapon(d, "night_shift", "Night Shift", F.DEFENSIVE, 0, 3, [
		_passive(&"guard_cover", "Night Shift",
				"Guard can cover one chosen ally against the next interceptable hit before Tina’s next normal turn.", 1,
				{"affects": "Guard"}),
		_passive(&"intercept_reduction", "Night Shift", "Take 25% less damage on that interception after Guard.", 25,
				{"affects": "Interceptions"}),
		_passive(&"advance_on_ally_low", "Night Shift",
				"When another ally crosses below 25% HP, advance Tina once between her normal turns.", 35,
				{"affects": "Turn order"}),
		_passive(&"incap_charge", "Night Shift", "A successful incapacitation restores one Triage charge up to three.", 1,
				{"limit": 3, "benefits": [&"tina"], "affects": "Triage"}),
		_passive(&"sp_on_disarm", "Night Shift", "A successful disarm restores 5 SP.", 5, {"affects": "SP"})],
			_with(mine, {"allowed": [&"tina"], "tracks": true,
				"text": "A battered six-cell flashlight. The initials of half a dozen EMTs are scratched into the casing. They used to pass it to whoever was going out next."}))


# ---- who favors what --------------------------------------------------------

## "Sergio can learn every family. Alex favors one-handed blunt weapons and
## handguns. Darius favors unarmed, fist weapons and blades. Tina uses
## defensive gear, batons and suitable improvised items. She refuses lethal
## blades and firearms."
func _favored() -> void:
	var table: Dictionary[String, Array] = {
		"player": [[], []],
		"alex": [[F.ONE_HANDED_BLUNT, F.HANDGUN], []],
		"darius": [[F.UNARMED, F.FIST, F.BLADE], []],
		"tina": [[F.DEFENSIVE, F.ONE_HANDED_BLUNT, F.IMPROVISED, F.TASER], [F.BLADE, F.HANDGUN]],
	}
	for id_: String in table:
		var path: String = PARTY + id_ + ".tres"
		var data: CharacterData = load(path)
		var favored: Array[EquipmentData.Family] = []
		favored.assign(table[id_][0])
		var refused: Array[EquipmentData.Family] = []
		refused.assign(table[id_][1])
		data.favored_families = favored
		data.refused_families = refused
		_save(data, path)


# ---- helpers ----------------------------------------------------------------

## A melee weapon. [param extra]: "text" (description, else PLACEHOLDER),
## "power"/"recovery"/"stagger" (basic attack overrides), "bypass",
## "unarmed", "speed", "skills" (ids), "inscription", "allowed", "tags",
## "unique", "sellable", "discardable", "bulk_sellable", "tracks".
func _weapon(dir: String, id_: String, title: String, family: EquipmentData.Family, price: int, attack: int,
		passives: Array, extra: Dictionary = {}) -> void:
	var item := EquipmentData.new()
	item.id = StringName(id_)
	item.display_name = title
	item.description = extra.get("text", PLACEHOLDER)
	item.kind = K.WEAPON
	item.family = family
	item.price = price
	var block := StatBlock.new()
	block.attack = attack
	block.speed = extra.get("speed", 0)
	item.modifiers = block
	item.basic_power_percent = extra.get("power", -1)
	item.basic_recovery = extra.get("recovery", -1.0)
	item.basic_stagger_chance = extra.get("stagger", -1)
	item.defense_bypass_percent = extra.get("bypass", 0)
	item.counts_as_unarmed = extra.get("unarmed", false)
	item.inscription = extra.get("inscription", "")
	item.unique = extra.get("unique", false)
	item.sellable = extra.get("sellable", true)
	item.discardable = extra.get("discardable", true)
	item.bulk_sellable = extra.get("bulk_sellable", true)
	item.tracks_acquisition = extra.get("tracks", false)
	var allowed: Array[StringName] = []
	allowed.assign(extra.get("allowed", []))
	item.allowed_characters = allowed
	var tags: Array[StringName] = []
	tags.assign(extra.get("tags", []))
	item.tags = tags
	var skills: Array[AbilityData] = []
	for sid: String in extra.get("skills", []):
		skills.append(_skills[sid])
	item.grants_skills = skills
	var list: Array[PassiveData] = []
	list.assign(passives)
	item.passives = list
	var folder: String = ROOT if dir == "" else WEAPONS + dir
	_save(item, folder + id_ + ".tres")
	_count += 1


func _passive(effect: StringName, title: String, text: String, amount: int, extra: Dictionary = {}) -> PassiveData:
	var p := PassiveData.new()
	p.effect = effect
	p.display_name = title
	p.description = text
	p.amount = amount
	p.limit = extra.get("limit", 0)
	p.affects = extra.get("affects", "")
	p.group = extra.get("group", &"")
	var tags: Array[StringName] = []
	tags.assign(extra.get("tags", []))
	p.tags = tags
	var benefits: Array[StringName] = []
	benefits.assign(extra.get("benefits", []))
	p.benefits = benefits
	return p


static func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = a.duplicate()
	out.merge(b, true)
	return out


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("can't save %s: %s" % [path, error_string(err)])
	resource.take_over_path(path)
