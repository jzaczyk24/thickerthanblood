extends SceneTree
## Writes the equipment from docs/COMBAT_DESIGN.md ("Equipment", "Grail
## items", "Neighborhood gear"): the standard accessories, Ettore's Watch and
## the personal heirlooms, the neighborhood finds, the clothing the sample
## loadouts wear, the four sample loadouts, and the prototype's four pieces
## migrated to the new slots. Also sets each character's weapon families.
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
const PLACEHOLDER: String = "PLACEHOLDER description."

var _made: Dictionary[String, EquipmentData] = {}


func _initialize() -> void:
	for dir: String in ["", "clothing/", "accessories/", "heirlooms/", "neighborhood/"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT + dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LOADOUTS))
	_prototype()
	_clothing()
	_accessories()
	_heirlooms()
	_neighborhood()
	_loadouts()
	_families()
	print("equipment data written: %d pieces" % _made.size())
	quit()


## The three-slot prototype's pieces, same ids and numbers, in their new
## slots: jackets in Top, the chain an accessory, the bat a two-handed blunt
## weapon.
func _prototype() -> void:
	_piece("", "track_jacket", "Track jacket", K.TOP, PLACEHOLDER, 800, {"defense": 2})
	_piece("", "leather_jacket", "Leather jacket", K.TOP, PLACEHOLDER, 1500, {"defense": 5})
	_piece("", "lucky_chain", "Lucky chain", K.ACCESSORY, PLACEHOLDER, 600, {"speed": 2, "max_stamina": 5})
	_piece("", "aluminum_bat", "Aluminum bat", K.WEAPON, PLACEHOLDER, 1200, {"attack": 4},
			{"family": F.TWO_HANDED_BLUNT})


## What the sample loadouts wear ("Sample loadouts"). Headgear compares VIT,
## Top VIT, Bottom VIT and SPD, Footwear SPD.
func _clothing() -> void:
	var d: String = "clothing/"
	_piece(d, "black_fitted", "Black fitted", K.HEADGEAR, PLACEHOLDER, 2500, {"defense": 1})
	_piece(d, "durag", "Durag", K.HEADGEAR, PLACEHOLDER, 500, {"luck": 2})
	_piece(d, "ems_cap", "EMS cap", K.HEADGEAR, PLACEHOLDER, 1200, {"defense": 1, "technique": 1})
	_piece(d, "heavyweight_hoodie", "Heavyweight hoodie", K.TOP, PLACEHOLDER, 4000, {"defense": 3})
	# "A $150 leather jacket can protect you better than a $5,000 suit."
	_piece(d, "italian_suit_jacket", "Italian suit jacket", K.TOP, PLACEHOLDER, 500000,
			{"defense": 2, "technique": 2})
	_piece(d, "throwback_jersey", "Throwback jersey", K.TOP, PLACEHOLDER, 15000, {"defense": 1, "speed": 1})
	_piece(d, "ems_duty_jacket", "EMS duty jacket", K.TOP, PLACEHOLDER, 6000, {"defense": 3, "technique": 1})
	_piece(d, "cargo_pants", "Cargo pants", K.BOTTOM, PLACEHOLDER, 3000, {"defense": 2})
	_piece(d, "tailored_trousers", "Tailored trousers", K.BOTTOM, PLACEHOLDER, 30000, {"defense": 1, "technique": 1})
	_piece(d, "baggy_denim", "Baggy denim", K.BOTTOM, PLACEHOLDER, 4500, {"defense": 1, "speed": 1})
	_piece(d, "tactical_trousers", "Tactical trousers", K.BOTTOM, PLACEHOLDER, 5000, {"defense": 2, "speed": 1})
	_piece(d, "white_uptowns", "White Uptowns", K.FOOTWEAR, PLACEHOLDER, 8000, {"speed": 2})
	_piece(d, "italian_loafers", "Italian loafers", K.FOOTWEAR, PLACEHOLDER, 40000, {"speed": 1, "luck": 1})
	# Dee's Fresh Out the Box reads premium_sneakers.
	_piece(d, "basketball_sneakers", "Basketball sneakers", K.FOOTWEAR, PLACEHOLDER, 12000, {"speed": 3},
			{"tags": [&"premium_sneakers"]})
	_piece(d, "duty_boots", "Duty boots", K.FOOTWEAR, PLACEHOLDER, 7000, {"defense": 1, "speed": 1})


## "Accessory prototypes": first playtest values.
func _accessories() -> void:
	var d: String = "accessories/"
	_piece(d, "digital_shock_watch", "Digital Shock Watch", K.ACCESSORY, PLACEHOLDER, 3000, {}, {"passives": [
		_passive(&"unarmed_damage", "Shock Watch", "+15% unarmed damage.", 15, {"affects": "Unarmed attacks"})]})
	_piece(d, "swiss_automatic", "Swiss Automatic", K.ACCESSORY, PLACEHOLDER, 250000, {}, {"passives": [
		_passive(&"call_power", "Swiss Automatic",
				"+20% to damage and recovery from Alex's calls. Fixed outcomes such as removing a foe stay fixed.",
				20, {"benefits": [&"alex"], "affects": "Alex's calls"})]})
	_piece(d, "gold_cuban_link", "Gold Cuban Link", K.ACCESSORY, PLACEHOLDER, 120000, {}, {"passives": [
		_passive(&"threat", "Gold Cuban Link",
				"Enemies are more likely to target the wearer when choosing their next target.", 2,
				{"affects": "Enemy targeting"})]})
	_piece(d, "mirrored_aviators", "Mirrored Aviators", K.ACCESSORY, PLACEHOLDER, 6000, {}, {"passives": [
		_passive(&"immune", "Mirrored Aviators", "Immunity to Blind.", 0, {"tags": [&"blind"]})]})
	_piece(d, "ems_trauma_shears", "EMS Trauma Shears", K.ACCESSORY, PLACEHOLDER, 2500, {}, {"passives": [
		_passive(&"item_heal", "Trauma Shears", "Healing items used by the wearer restore 50% more HP.", 50,
				{"affects": "Healing items the wearer uses"})]})
	_piece(d, "lucky_metrocard", "Lucky MetroCard", K.ACCESSORY, PLACEHOLDER, 150, {}, {"passives": [
		_passive(&"bonus_action", "Lucky MetroCard",
				"10% chance of a bonus action after a normal action. Cannot chain.", 10,
				{"affects": "Attack, skills, Guard, items"})]})
	_piece(d, "diamond_studs", "Diamond Studs", K.ACCESSORY, PLACEHOLDER, 90000, {}, {"passives": [
		_passive(&"crit_points", "Diamond Studs", "+10 percentage points to critical chance.", 10)]})
	_piece(d, "rosary", "Rosary", K.ACCESSORY, PLACEHOLDER, 2000, {}, {"passives": [
		_passive(&"survive_fatal", "Rosary",
				"Survive a fatal blow at 1 HP once per battle. Resolve before Tina spends charges on Emergency Response.",
				0, {"group": &"rosary"})]})
	_piece(d, "two_way_pager", "Two-Way Pager", K.ACCESSORY, PLACEHOLDER, 9000, {}, {"passives": [
		_passive(&"call_delay", "Two-Way Pager", "Backup arrives one turn sooner. Instant calls stay instant.", 1,
				{"benefits": [&"alex"], "affects": "Alex's delayed calls",
				"dormant_reason": "Every call in the phonebook is instant, and instant calls stay instant."})]})
	_piece(d, "knicks_championship_ring", "Knicks Championship Ring (1973)", K.ACCESSORY,
			"You’ve suffered enough.", 50000, {}, {"passives": [
		_passive(&"immune", "Knicks Championship Ring", "Immunity to Despair.", 0, {"tags": [&"despair"]})]})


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
	_piece(d, "morales_family_rosary", "Morales Family Rosary", K.ACCESSORY, PLACEHOLDER, 0, {},
			_with(keep, {"allowed": [&"player"], "passives": [
		_passive(&"survive_fatal", "Morales Family Rosary",
				"Sergio survives a fatal hit at 1 HP once per battle and recovers all SP. Shares the ordinary Rosary's save.",
				1, {"group": &"rosary"})]}))
	_piece(d, "ettores_signet_ring", "Ettore’s Signet Ring", K.ACCESSORY, PLACEHOLDER, 0, {},
			_with(keep, {"allowed": [&"alex"], "passives": [
		_passive(&"full_influence", "Signet Ring", "Alex starts at full Influence.", 1, {"affects": "Influence"}),
		_passive(&"terms_odds", "Signet Ring", "Better odds when terms are possible.", 1,
				{"affects": "The Sit-Down", "dormant_reason": "The Sit-Down always works when terms are possible; there are no odds to improve yet."})]}))
	_piece(d, "dees_first_chain", "Dee’s First Chain", K.ACCESSORY, PLACEHOLDER, 0, {},
			_with(keep, {"allowed": [&"dee"], "passives": [
		_passive(&"keep_half_heat", "Dee’s First Chain",
				"Dee keeps half his Heat on a clean hit, rounded down. Spending Heat still empties the meter.", 1,
				{"affects": "Heat"})]}))
	_piece(d, "tinas_first_responder_badge", "Tina’s First Responder Badge", K.ACCESSORY, PLACEHOLDER, 0, {},
			_with(keep, {"allowed": [&"tina"], "passives": [
		_passive(&"free_first_emergency", "First Responder Badge",
				"Tina's first Emergency Response each battle costs no charges, even if she starts the emergency at zero.",
				1, {"affects": "Emergency Response"})]}))


## "Neighborhood gear" and "Around Queens".
func _neighborhood() -> void:
	var d: String = "neighborhood/"
	_piece(d, "jhs_194_gym_shirt", "JHS 194 Gym Shirt", K.TOP,
			"The lettering is peeling. Your last name is still on the tag in permanent marker.", 1500,
			{"defense": 5, "speed": 5}, {"passives": [
		_passive(&"immune", "JHS 194 Gym Shirt", "Resistance to intimidation.", 0, {"tags": [&"intimidation"]})]})
	_piece(d, "forty_seconds_of_anti_skip", "Forty Seconds of Anti-Skip", K.ACCESSORY, PLACEHOLDER, 5000, {},
			{"passives": [
		_passive(&"no_interrupt", "Anti-Skip", "Prevent interruptions during preparation. Stun still works.", 1,
				{"dormant_reason": "No move has a preparation step to interrupt yet."}),
		_passive(&"low_battery", "Forty Seconds of Anti-Skip", "Occasionally display LOW BATTERY on victory.", 20)]})
	_piece(d, "the_international", "The International", K.ACCESSORY, PLACEHOLDER, 7000, {}, {"passives": [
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
	_piece(d, "whitestone_athletic_club_jacket", "Whitestone Athletic Club Jacket", K.TOP, PLACEHOLDER, 9000,
			{"defense": 3}, _with(grail, {"passives": [
		_passive(&"counter_after_cover", "Whitestone A.C.", "Counter after successfully covering an ally.", 1,
				{"affects": "Interceptions"})]}))
	_piece(d, "king_of_main_street", "King of Main Street", K.ACCESSORY, PLACEHOLDER, 9000, {},
			_with(grail, {"passives": [
		_passive(&"sp_on_strip", "King of Main Street", "Recover SP when stripping an enemy buff.", 5,
				{"affects": "Hostile Takeover, dispels"})]}))
	_piece(d, "last_train_home", "Last Train Home", K.ACCESSORY, PLACEHOLDER, 9000, {}, _with(grail, {"passives": [
		_passive(&"advance_on_fall", "Last Train Home", "Advance the wearer's turn when a teammate falls.", 35,
				{"affects": "Turn order"})]}))
	_piece(d, "the_golden_gloves", "The Golden Gloves", K.WEAPON,
			"The leather is cracked. The stitching has been repaired three times. The man who wore them went 38–2.",
			0, {"attack": 3}, _with(grail, {"family": F.FIST, "unarmed": true, "bypass": 30, "passives": [
		_passive(&"streak_damage", "Golden Gloves",
				"Each consecutive successful attack adds 5% damage up to 15%. A miss resets the streak.", 5,
				{"limit": 15, "affects": "Attacks"}),
		_passive(&"counter_advance", "Golden Gloves",
				"A successful counter advances the wearer once per incoming action.", 35,
				{"affects": "Counters"})]}))
	_piece(d, "jamaica_avenue_exclusive", "Jamaica Avenue Exclusive", K.FOOTWEAR, PLACEHOLDER, 15000,
			{"speed": 2}, _with(grail, {"passives": [
		_passive(&"heat_on_crit", "Jamaica Avenue Exclusive",
				"Dee earns one additional Heat on a critical, capped at five.", 1,
				{"benefits": [&"dee"], "affects": "Heat"})]}))
	_piece(d, "local_79_work_boots", "Local 79 Work Boots", K.FOOTWEAR, PLACEHOLDER, 11000, {"defense": 2},
			_with(grail, {"passives": [
		_passive(&"steady_footing", "Local 79", "Resist all knockback, stagger and turn delay.", 1,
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
	_loadout("dee_glass_cannon", "Dee · Glass Cannon", &"dee", ["durag", "throwback_jersey", "baggy_denim",
			"basketball_sneakers", "diamond_studs", "lucky_metrocard"])
	_loadout("tina_combat_medic", "Tina · Combat Medic", &"tina", ["ems_cap", "ems_duty_jacket",
			"tactical_trousers", "duty_boots", "ems_trauma_shears", "rosary"])


## "Melee weapons": who favors what; Tina refuses lethal blades and firearms.
func _families() -> void:
	var table: Dictionary[String, Array] = {
		"player": [[], []],
		"alex": [[F.ONE_HANDED_BLUNT, F.HANDGUN], []],
		"dee": [[F.FIST, F.BLADE], []],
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
