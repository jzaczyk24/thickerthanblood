extends SceneTree
## Writes the equipment from docs/COMBAT_DESIGN.md ("Equipment", "Grail
## items", "Neighborhood gear"): the standard accessories, Ettore's Watch and
## the personal heirlooms, the neighborhood finds, the clothing the sample
## loadouts wear, the four sample loadouts, and the prototype's pieces
## migrated to the new slots. Weapons (the prototype's bat and The Golden
## Gloves included) and weapon families: tools/build_weapons_data.gd, run
## after this.
##
##   godot --headless --path . -s res://tools/build_combat_lab_data.gd
##   godot --headless --path . -s res://tools/build_kits_data.gd
##   godot --headless --path . -s res://tools/build_equipment_data.gd
##
## Everything it writes is derived: change the tables here and rerun. Names,
## passives and flavor lines are the design's; stats and prices are
## first-pass PLACEHOLDER values. Descriptions the design doesn't give say
## PLACEHOLDER.

const ROOT: String = "res://data/equipment/"
const LOADOUTS: String = "res://data/loadouts/"
const PARTY: String = "res://data/characters/"
const K := EquipmentData.Kind
const F := EquipmentData.Family
const S := EquipmentData.Slot
const NO_TEXT: String = ""

var _made: Dictionary[String, EquipmentData] = {}


func _initialize() -> void:
	for dir: String in ["", "clothing/", "accessories/", "heirlooms/", "neighborhood/"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT + dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LOADOUTS))
	_prototype()
	_starting_outfits()
	_clothing()
	_accessories()
	_heirlooms()
	_neighborhood()
	_loadouts()
	print("equipment data written: %d pieces" % _made.size())
	quit()


## The three-slot prototype's pieces, same ids and numbers, in their new
## slots: jackets in Top, the chain an accessory. The bat is a weapon now
## (tools/build_weapons_data.gd).
func _prototype() -> void:
	_piece("", "track_jacket", "Track jacket", K.TOP, NO_TEXT, 800, {"defense": 2})
	_piece("", "leather_jacket", "Leather jacket", K.TOP, NO_TEXT, 1500, {"defense": 5})
	_piece("", "lucky_chain", "Lucky Chain", K.ACCESSORY,
			"Hasn't worked yet, but taking it off seems like a bad idea.", 600, {"speed": 2, "max_stamina": 5})


## What the brothers have on when they arrive in Whitestone
## (GameState.ensure_starting_outfits): their established outfits, with no
## stats, so nothing about a fight changes. Not for sale.
func _starting_outfits() -> void:
	for row: Array in [["sergio_teal_hoodie", "Teal hoodie", K.TOP, &"player"],
			["sergio_cargos", "Olive cargos", K.BOTTOM, &"player"],
			["sergio_white_sneakers", "White sneakers", K.FOOTWEAR, &"player"],
			["alex_black_jacket", "Black suit jacket", K.TOP, &"alex"],
			["alex_black_trousers", "Black suit trousers", K.BOTTOM, &"alex"],
			["alex_black_shoes", "Black dress shoes", K.FOOTWEAR, &"alex"]]:
		_piece("starting/", row[0], row[1], row[2], NO_TEXT, 0, {},
				{"allowed": [row[3]], "sellable": false, "discardable": false})


## What the sample loadouts wear ("Sample loadouts"). Headgear compares VIT,
## Top VIT, Bottom VIT and SPD, Footwear SPD.
func _clothing() -> void:
	var d: String = "clothing/"
	_piece(d, "black_fitted", "Black fitted", K.HEADGEAR, NO_TEXT, 2500, {"defense": 1})
	_piece(d, "durag", "Durag", K.HEADGEAR, NO_TEXT, 500, {"luck": 2})
	_piece(d, "ems_cap", "EMS cap", K.HEADGEAR, NO_TEXT, 1200, {"defense": 1, "technique": 1})
	_piece(d, "heavyweight_hoodie", "Heavyweight hoodie", K.TOP, NO_TEXT, 4000, {"defense": 3})
	# "A $150 leather jacket can protect you better than a $5,000 suit."
	_piece(d, "italian_suit_jacket", "Italian suit jacket", K.TOP, NO_TEXT, 500000,
			{"defense": 2, "technique": 2})
	_piece(d, "throwback_jersey", "Throwback jersey", K.TOP, NO_TEXT, 15000, {"defense": 1, "speed": 1})
	_piece(d, "ems_duty_jacket", "EMS duty jacket", K.TOP, NO_TEXT, 6000, {"defense": 3, "technique": 1})
	_piece(d, "cargo_pants", "Cargo pants", K.BOTTOM, NO_TEXT, 3000, {"defense": 2})
	_piece(d, "tailored_trousers", "Tailored trousers", K.BOTTOM, NO_TEXT, 30000, {"defense": 1, "technique": 1})
	_piece(d, "baggy_denim", "Baggy denim", K.BOTTOM, NO_TEXT, 4500, {"defense": 1, "speed": 1})
	_piece(d, "tactical_trousers", "Tactical trousers", K.BOTTOM, NO_TEXT, 5000, {"defense": 2, "speed": 1})
	_piece(d, "white_uptowns", "White Uptowns", K.FOOTWEAR, NO_TEXT, 8000, {"speed": 2})
	_piece(d, "italian_loafers", "Italian loafers", K.FOOTWEAR, NO_TEXT, 40000, {"speed": 1, "luck": 1})
	# Darius's Fresh Out the Box reads premium_sneakers.
	_piece(d, "basketball_sneakers", "Basketball sneakers", K.FOOTWEAR, NO_TEXT, 12000, {"speed": 3},
			{"tags": [&"premium_sneakers"]})
	_piece(d, "duty_boots", "Duty boots", K.FOOTWEAR, NO_TEXT, 7000, {"defense": 1, "speed": 1})


## "Accessory prototypes": first playtest values.
func _accessories() -> void:
	var d: String = "accessories/"
	_piece(d, "digital_shock_watch", "Digital Shock Watch", K.ACCESSORY, NO_TEXT, 3000, {}, {"passives": [
		_passive(&"unarmed_damage", "Shock Watch", "+15% unarmed damage.", 15, {"affects": "Unarmed attacks"})]})
	_piece(d, "swiss_automatic", "Swiss Automatic", K.ACCESSORY,
			"Nothing like wearing a museum piece on your wrist.", 250000, {}, {"passives": [
		_passive(&"call_power", "Swiss Automatic",
				"+20% to damage and recovery from Alex's calls. Fixed outcomes such as removing a foe stay fixed.",
				20, {"benefits": [&"alex"], "affects": "Alex's calls"})]})
	_piece(d, "gold_cuban_link", "Gold Cuban Link", K.ACCESSORY,
			"TBF you deserve to be punched in the face for wearing this.", 120000, {}, {"passives": [
		_passive(&"threat", "Gold Cuban Link",
				"Enemies are more likely to target the wearer when choosing their next target.", 2,
				{"affects": "Enemy targeting"})]})
	_piece(d, "mirrored_aviators", "Mirrored Aviators", K.ACCESSORY,
			"When you feel the need. The need....for speed.", 6000, {}, {"passives": [
		_passive(&"immune", "Mirrored Aviators", "Immunity to Blind.", 0, {"tags": [&"blind"]})]})
	_piece(d, "ems_trauma_shears", "EMS Trauma Shears", K.ACCESSORY, NO_TEXT, 2500, {}, {"passives": [
		_passive(&"item_heal", "Trauma Shears", "Healing items used by the wearer restore 50% more HP.", 50,
				{"affects": "Healing items the wearer uses"})]})
	_piece(d, "lucky_metrocard", "Lucky Subway Token", K.ACCESSORY, NO_TEXT, 150, {}, {"passives": [
		_passive(&"bonus_action", "Lucky Subway Token",
				"10% chance of a bonus action after a normal action. Cannot chain.", 10,
				{"affects": "Attack, skills, Guard, items"})]})
	_piece(d, "diamond_studs", "Diamond Studs", K.ACCESSORY,
			"Real enough that nobody needs to know. Fake enough that nobody should ask.", 90000, {}, {"passives": [
		_passive(&"crit_points", "Diamond Studs", "+10 percentage points to critical chance.", 10)]})
	_piece(d, "rosary", "Rosary", K.ACCESSORY,
			"Can't hurt to get on the big guy's good side.", 2000, {}, {"passives": [
		_passive(&"survive_fatal", "Rosary",
				"Survive a fatal blow at 1 HP once per battle. Resolve before Tina spends charges on Emergency Response.",
				0, {"group": &"rosary"})]})
	_piece(d, "two_way_pager", "Two-Way Pager", K.ACCESSORY,
			"Do you know the importance of one of these?", 9000, {}, {"passives": [
		_passive(&"call_delay", "Two-Way Pager", "Backup arrives one turn sooner. Instant calls stay instant.", 1,
				{"benefits": [&"alex"], "affects": "Alex's delayed calls",
				"dormant_reason": "Every call in the phonebook is instant, and instant calls stay instant."})],
		"tags": [&"handheld_device"]})
	# Personal phones and watch. Keep the TXTR delay dormant until Sergio has a summon.
	_piece(d, "chirptec", "ChirpTec", K.ACCESSORY,
			"For the guy who has a guy. And who wants the surrounding three blocks to know he has said guy.", 15000, {},
			{"allowed": [&"alex"], "passives": [
		_passive(&"call_power", "ChirpTec", "+15% to damage and recovery from Alex's calls.", 15,
				{"benefits": [&"alex"], "affects": "Alex's calls"})], "tags": [&"handheld_device"]})
	_piece(d, "txtr", "TXTR", K.ACCESSORY,
			"Alex says it's a waste of money. Sergio says not having to actually talk to Alex is priceless.", 15000, {},
			{"allowed": [&"player"], "passives": [
		_passive(&"call_delay", "TXTR", "-10% summon wait time.", 10,
				{"affects": "Sergio's summons", "dormant_reason": "Sergio has no summons yet."}),
		_passive(&"confusion_resist", "TXTR", "-10 percentage points to the chance of being confused.", 10,
				{"affects": "Confusion"})], "tags": [&"handheld_device"]})
	_piece(d, "digitough_watch", "DigiTough Watch", K.ACCESSORY,
			"Told you Alex. Brass knux in a pinch", 2000, {},
			{"allowed": [&"player"], "passives": [
		_passive(&"unarmed_damage", "DigiTough Watch", "+10% unarmed damage.", 10,
				{"affects": "Unarmed attacks"})]})
	_piece(d, "tec150", "Tec150", K.ACCESSORY,
			"I outgrew walkie talkies when I turned twelve, but you do you, Alex.", 15000, {},
			{"allowed": [&"tina"], "passives": [
		_passive(&"triage_recharge", "Tec150", "10% chance of an extra Triage charge per normal charge recovered.", 10,
				{"affects": "Triage recharge"})], "tags": [&"handheld_device"]})
	_piece(d, "spring_110", "Spring 110", K.ACCESSORY,
			"No it doesn't call in a drive by. Or have the whole damn internet. BUT IT SLIDES OUT LIKE I'M MORPHEUS.....and it has Snake", 15000, {},
			{"allowed": [&"darius"], "passives": [
		_passive(&"luck_percent", "Spring 110", "+10% Luck.", 10,
				{"affects": "Luck"}),
		_passive(&"charisma", "Spring 110", "+10% Charisma for support healing, SP restoration and calls.", 10,
				{"affects": "Support and calls"})], "tags": [&"handheld_device"]})
	# Marlowe’s additional pairs, in level order. See marlowes_accessories.tres.
	_piece(d, "onyx_cufflinks", "Onyx Cufflinks", K.ACCESSORY, NO_TEXT, 22000, {}, {"passives": [
		_passive(&"counter_points", "Onyx Cufflinks", "Counter chance +8 points.", 8)]})
	_piece(d, "pearl_pendant", "Pearl Pendant", K.ACCESSORY, NO_TEXT, 26000, {}, {"passives": [
		_passive(&"charisma", "Pearl Pendant", "Charisma +12% to support healing, SP recovery and calls.", 12)]})
	_piece(d, "pilots_chronograph", "Pilot’s Chronograph", K.ACCESSORY, NO_TEXT, 62500, {}, {"passives": [
		_passive(&"accuracy", "Pilot’s Chronograph", "Accuracy +15 points.", 15)]})
	_piece(d, "sapphire_band", "Sapphire Band", K.ACCESSORY, NO_TEXT, 78000, {}, {"passives": [
		_passive(&"evasion_points", "Sapphire Band", "Evasion +9 points.", 9)]})
	_piece(d, "platinum_tie_bar", "Platinum Tie Bar", K.ACCESSORY, NO_TEXT, 125000, {}, {"passives": [
		_passive(&"crit_damage", "Platinum Tie Bar", "Critical damage +35%.", 35)]})
	_piece(d, "emerald_brooch", "Emerald Brooch", K.ACCESSORY, NO_TEXT, 148000, {}, {"passives": [
		_passive(&"charisma", "Emerald Brooch", "Charisma +22% to support healing, SP recovery and calls.", 22)]})
	_piece(d, "black_diamond_ring", "Black Diamond Ring", K.ACCESSORY, NO_TEXT, 215000, {}, {"passives": [
		_passive(&"bypass", "Black Diamond Ring", "Attacks ignore 15% of the target’s VIT.", 15)]})
	_piece(d, "presidents_automatic", "Gold Calendar Automatic", K.ACCESSORY,
			"Congratulations on your recent promotion to regional cocaine distributor.", 245000, {}, {"passives": [
		_passive(&"bonus_action", "Gold Calendar Automatic", "12% chance of a bonus action after a normal action. Cannot chain.", 12)]})
	_piece(d, "knicks_championship_ring", "Rooks Championship Ring (1973)", K.ACCESSORY,
			"You’ve suffered enough.", 50000, {}, {"passives": [
		_passive(&"immune", "Rooks Championship Ring", "Immunity to Despair.", 0, {"tags": [&"despair"]})]})


## Ettore's Watch and the personal pieces ("Grail items"): unique, never
## sold or thrown away, worn only by their owners.
func _heirlooms() -> void:
	var d: String = "heirlooms/"
	var keep := {"unique": true, "sellable": false, "discardable": false}
	_piece(d, "ettores_watch", "Ettore’s Watch", K.ACCESSORY,
			"An understated gold automatic. The crystal is scratched. It still keeps perfect time.", 0, {},
			_with(keep, {"allowed": [&"player", &"alex"], "base_stat_percent": 10, "passives": [
		_passive(&"auto_intercept", "Automatic interception",
				"When another living party member drops from at least 25% HP to below 25%, the wearer steps in for the next interceptable single-target attack against that ally.",
				0, {"affects": "Allies dropping below 25% HP"})]}))
	_piece(d, "morales_family_rosary", "Morales Family Rosary", K.ACCESSORY, NO_TEXT, 0, {},
			_with(keep, {"allowed": [&"player"], "passives": [
		_passive(&"survive_fatal", "Morales Family Rosary",
				"Sergio survives a fatal hit at 1 HP once per battle and recovers all SP. Shares the ordinary Rosary's save.",
				1, {"group": &"rosary"})]}))
	_piece(d, "ettores_signet_ring", "Ettore’s Signet Ring", K.ACCESSORY, NO_TEXT, 0, {},
			_with(keep, {"allowed": [&"alex"], "passives": [
		_passive(&"full_influence", "Signet Ring", "Alex starts at full Influence.", 1, {"affects": "Influence"}),
		_passive(&"terms_odds", "Signet Ring", "Better odds when terms are possible.", 1,
				{"affects": "The Sit-Down", "dormant_reason": "The Sit-Down always works when terms are possible; there are no odds to improve yet."})]}))
	_piece(d, "darius_first_chain", "Darius’s First Chain", K.ACCESSORY, NO_TEXT, 0, {},
			_with(keep, {"allowed": [&"darius"], "passives": [
		_passive(&"keep_half_heat", "Darius’s First Chain",
				"Darius keeps half his Heat on a clean hit, rounded down. Spending Heat still empties the meter.", 1,
				{"affects": "Heat"})]}))
	_piece(d, "tinas_first_responder_badge", "Tina’s First Responder Badge", K.ACCESSORY, NO_TEXT, 0, {},
			_with(keep, {"allowed": [&"tina"], "passives": [
		_passive(&"free_first_emergency", "First Responder Badge",
				"Tina's first Emergency Response each battle costs no charges, even if she starts the emergency at zero.",
				1, {"affects": "Emergency Response"})]}))


## "Neighborhood gear" and "Around Queens".
func _neighborhood() -> void:
	var d: String = "neighborhood/"
	_piece(d, "jhs_194_gym_shirt", "JHS 914 Gym Shirt", K.TOP,
			"The lettering is peeling. Your last name is still on the tag in permanent marker.", 1500,
			{"defense": 5, "speed": 5}, {"passives": [
		_passive(&"immune", "JHS 914 Gym Shirt", "Resistance to intimidation.", 0, {"tags": [&"intimidation"]})]})
	# The hall closet (QUEENS_DEEP_CUTS.md, Whitestone): prevents Bleeding at a
	# severe speed cost. The -12 SPD is a first playtest value.
	_piece(d, "plastic_couch_cover", "Plastic Couch Cover", K.TOP, NO_TEXT, 800,
			{"speed": -12}, {"passives": [
		_passive(&"immune", "Plastic Couch Cover", "Prevents Bleeding.", 0, {"tags": [&"bleed"]})]})
	_piece(d, "forty_seconds_of_anti_skip", "Forty Seconds of Anti-Skip", K.ACCESSORY, NO_TEXT, 5000, {},
			{"passives": [
		_passive(&"no_interrupt", "Anti-Skip", "Prevent interruptions during preparation. Stun still works.", 1,
				{"dormant_reason": "No move has a preparation step to interrupt yet."}),
		_passive(&"low_battery", "Forty Seconds of Anti-Skip", "Occasionally display LOW BATTERY on victory.", 20)]})
	_piece(d, "the_international", "The International", K.ACCESSORY, NO_TEXT, 7000, {}, {"passives": [
		_passive(&"first_call_discount", "The International",
				"Alex's first successful call costs one less Influence, minimum zero.", 1,
				{"benefits": [&"alex"], "affects": "Alex's first call"})]})
	_piece(d, "one_hundred_percent_genuine", "100% Genuine", K.ACCESSORY,
			"According to the gentleman who sold it to you.", 1200, {}, {"sell_value": 1200,
			"bulk_sellable": false, "passives": [
		_passive(&"false_appraisal", "100% Genuine", "Enemy appraisals return false information.", 1,
				{"dormant_reason": "Enemies don't appraise the party yet."}),
		_passive(&"bluff_odds", "100% Genuine", "Better odds when bluffing.", 1,
				{"dormant_reason": "There's no bluffing yet."})]})
	var grail := {"unique": true}
	_piece(d, "whitestone_athletic_club_jacket", "Whitestone Athletic Club Jacket", K.TOP, NO_TEXT, 9000,
			{"defense": 3}, _with(grail, {"passives": [
		_passive(&"counter_after_cover", "Whitestone A.C.", "Counter after successfully covering an ally.", 1,
				{"affects": "Interceptions"})]}))
	_piece(d, "king_of_main_street", "King of Main Street", K.ACCESSORY, NO_TEXT, 9000, {},
			_with(grail, {"passives": [
		_passive(&"sp_on_strip", "King of Main Street", "Recover SP when stripping an enemy buff.", 5,
				{"affects": "Hostile Takeover, dispels"})]}))
	_piece(d, "last_train_home", "Last Train Home", K.ACCESSORY, NO_TEXT, 9000, {}, _with(grail, {"passives": [
		_passive(&"advance_on_fall", "Last Train Home", "Advance the wearer's turn when a teammate falls.", 35,
				{"affects": "Turn order"})]}))
	_piece(d, "jamaica_avenue_exclusive", "Jamaica Avenue Exclusive", K.FOOTWEAR, NO_TEXT, 15000,
			{"speed": 2}, _with(grail, {"passives": [
		_passive(&"heat_on_crit", "Jamaica Avenue Exclusive",
				"Darius earns one additional Heat on a critical, capped at five.", 1,
				{"benefits": [&"darius"], "affects": "Heat"})]}))
	_piece(d, "local_79_work_boots", "Local 912 Work Boots", K.FOOTWEAR, NO_TEXT, 11000, {"defense": 2},
			_with(grail, {"passives": [
		_passive(&"steady_footing", "Local 912", "Resist all knockback, stagger and turn delay.", 1,
				{"affects": "Stagger, delays"})]}))


## "Sample loadouts", plus Sergio's Gantry loadout without His Father's
## Hands (an empty Weapon slot reads as bare hands).
func _loadouts() -> void:
	_loadout("sergio_street_brawler", "Sergio · Street Brawler", &"player", ["black_fitted",
			"heavyweight_hoodie", "cargo_pants", "white_uptowns", "digital_shock_watch", "gold_cuban_link"])
	_loadout("sergio_gantry", "Sergio · Gantry", &"player", ["black_fitted", "heavyweight_hoodie",
			"cargo_pants", "white_uptowns", "morales_family_rosary", "ettores_watch"])
	_loadout("alex_underboss", "Alex · The Underboss", &"alex", ["", "italian_suit_jacket",
			"tailored_trousers", "italian_loafers", "swiss_automatic", "two_way_pager"])
	_loadout("darius_glass_cannon", "Darius · Glass Cannon", &"darius", ["durag", "throwback_jersey", "baggy_denim",
			"basketball_sneakers", "diamond_studs", "lucky_metrocard"])
	_loadout("tina_combat_medic", "Tina · Combat Medic", &"tina", ["ems_cap", "ems_duty_jacket",
			"tactical_trousers", "duty_boots", "ems_trauma_shears", "rosary"])


func _loadout(id_: String, title: String, who: StringName, ids: Array) -> void:
	var loadout := LoadoutData.new()
	loadout.id = StringName(id_)
	loadout.display_name = title
	loadout.character = who
	var order: Array[int] = [S.HEADGEAR, S.TOP, S.BOTTOM, S.FOOTWEAR, S.ACCESSORY_1, S.ACCESSORY_2]
	var slots: Dictionary[int, EquipmentData] = {}
	for i: int in ids.size():
		if String(ids[i]) != "":
			slots[order[i]] = _made[String(ids[i])]
	loadout.slots = slots
	_save(loadout, LOADOUTS + id_ + ".tres")


func _passive(effect: StringName, title: String, text: String, amount: int, extra: Dictionary = {}) -> PassiveData:
	var p := PassiveData.new()
	p.effect = effect
	p.display_name = title
	p.description = text
	p.amount = amount
	p.limit = extra.get("limit", 0)
	p.affects = extra.get("affects", "")
	p.group = extra.get("group", &"")
	p.dormant_reason = extra.get("dormant_reason", "")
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


func _piece(dir: String, id_: String, title: String, kind: EquipmentData.Kind, text: String, price: int,
		mods: Dictionary, extra: Dictionary = {}) -> EquipmentData:
	var item := EquipmentData.new()
	item.id = StringName(id_)
	item.display_name = title
	item.description = text
	item.kind = kind
	item.price = price
	var block := StatBlock.new()
	for key: String in mods:
		block.set(key, mods[key])
	item.modifiers = block
	item.family = extra.get("family", F.NONE)
	item.counts_as_unarmed = extra.get("unarmed", false)
	item.defense_bypass_percent = extra.get("bypass", 0)
	item.base_stat_percent = extra.get("base_stat_percent", 0)
	item.unique = extra.get("unique", false)
	item.sellable = extra.get("sellable", true)
	item.discardable = extra.get("discardable", true)
	item.bulk_sellable = extra.get("bulk_sellable", true)
	item.sell_value = extra.get("sell_value", -1)
	var allowed: Array[StringName] = []
	allowed.assign(extra.get("allowed", []))
	item.allowed_characters = allowed
	var tags: Array[StringName] = []
	tags.assign(extra.get("tags", []))
	item.tags = tags
	var passives: Array[PassiveData] = []
	passives.assign(extra.get("passives", []))
	item.passives = passives
	_save(item, ROOT + dir + id_ + ".tres")
	_made[id_] = load(ROOT + dir + id_ + ".tres")
	return _made[id_]


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("can't save %s: %s" % [path, error_string(err)])
	resource.take_over_path(path)
