class_name CharacterState
extends RefCounted
## A character's current condition: health and stamina within the limits of
## their stats. Pure logic, no scene, so combat and menus share it.

signal health_changed(current: int, maximum: int)
signal stamina_changed(current: int, maximum: int)
signal defeated
## Something was put on or taken off.
signal equipment_changed
## XP reached a higher level.
signal leveled_up(level: int)

## Where XP stops counting, far past the last level.
const MAX_XP: int = 9999999

var data: CharacterData
var scent: ItemData
var health: int
var stamina: int
## Total XP earned, never spent; the level comes from it. Setting it heals
## nobody: use [method gain_xp] for an award.
var xp: int = 0:
	set(value):
		xp = clampi(value, 0, MAX_XP)
		health = mini(health, get_max_health())
		stamina = mini(stamina, get_max_stamina())
var curve: LevelCurve = LevelCurve.get_default()
## EquipmentData.Slot -> what's worn there.
var _equipped: Dictionary[int, EquipmentData] = {}
## EquipmentData.Slot -> cosmetic override shown instead of what's worn.
var _looks: Dictionary[int, EquipmentData] = {}
## His Father's Hands: inherited offense caps (docs/COMBAT_DESIGN.md).
const FATHERS_HANDS_DAMAGE_CAP: int = 20
const FATHERS_HANDS_BYPASS_CAP: int = 30
## Weapon families this character has mastered (Sergio can learn every
## family): their proficiency bonuses apply, and His Father's Hands inherits
## them. Set from story flags by GameState (WeaponProgress).
var masteries: Array[EquipmentData.Family] = []
## His Father's Hands is unlocked: an empty weapon slot is that mastery.
var fathers_hands: bool = false
## Firearms (ADR 0015): rounds in this character's handgun and cartridges in
## their Taser. Persistent between encounters; refilled only by reloading
## from the party's ammunition.
var loaded_rounds: int = 0
var taser_cartridges: int = 0
## Learned basic Taser use (Sergio, through Tina's relationship arc; flag
## learned_taser_basics). Tina always can.
var taser_trained: bool = false

## The mastery an empty weapon slot becomes once unlocked. Never carried.
const FATHERS_HANDS_PATH: String = "res://data/equipment/weapons/personal/his_fathers_hands.tres"


## Starts at full health and stamina.
func _init(character: CharacterData) -> void:
	data = character
	health = get_max_health()
	stamina = get_max_stamina()


func get_level() -> int:
	return curve.get_level(xp)


## XP still missing for the next level, or 0 at the last one.
func get_xp_to_next() -> int:
	return curve.get_xp_to_next(xp)


## How far through the current level, 0 to 1 (1 at the last one).
func get_level_progress() -> float:
	return curve.get_progress(xp)


## Earns [param amount] XP (nothing for zero or less), through as many
## levels as it reaches. Growth heals nothing: whoever is standing is
## missing exactly as much HP and SP as before, whoever is knocked out stays
## out. Returns the levels gained.
func gain_xp(amount: int) -> int:
	if amount <= 0:
		return 0
	var level: int = get_level()
	var max_health: int = get_max_health()
	var max_stamina: int = get_max_stamina()
	# Clamped before adding, so no amount can wrap around.
	xp += mini(amount, MAX_XP)
	var gained: int = get_level() - level
	if gained <= 0:
		return 0
	if not is_defeated():
		health += maxi(get_max_health() - max_health, 0)
		stamina += maxi(get_max_stamina() - max_stamina, 0)
	health_changed.emit(health, get_max_health())
	stamina_changed.emit(stamina, get_max_stamina())
	leveled_up.emit(get_level())
	return gained


## Final stats: permanent stats (base plus level growth, raised by a
## base-stat piece such as Ettore's Watch before anything else) plus every
## worn piece's modifiers.
func get_stats() -> StatBlock:
	return _stats_for(_equipped)


## The stats if [param item] (null: nothing) were worn in [param slot]
## instead, for the comparison panel. Changes nothing.
func stats_with(slot: EquipmentData.Slot, item: EquipmentData) -> StatBlock:
	var worn: Dictionary[int, EquipmentData] = _equipped.duplicate()
	if item == null:
		worn.erase(slot)
	else:
		worn[slot] = item
	return _stats_for(worn)


## Permanent stats: base stats plus level growth, with no equipment at all
## (equipment disabled). A copy: the character's data never changes.
func get_base_stats() -> StatBlock:
	return _permanent_stats().duplicate() as StatBlock


## The authored block itself while there is no growth yet: never hand it out.
func _permanent_stats() -> StatBlock:
	if data.growth == null or get_level() == 1:
		return data.base_stats
	return StatBlock.sum(data.base_stats, data.growth.get_bonus(get_level()))


static func _scaled(block: StatBlock, percent: int) -> StatBlock:
	if percent == 0:
		return block
	var out := StatBlock.new()
	for pair: Array in StatBlock.LABELS:
		var value: int = block.get(pair[1])
		out.set(pair[1], value + value * percent / 100)
	return out


func _stats_for(worn: Dictionary[int, EquipmentData]) -> StatBlock:
	var percent: int = 0
	for item: EquipmentData in worn.values():
		percent = maxi(percent, item.base_stat_percent)
	var total: StatBlock = _scaled(_permanent_stats(), percent)
	for item: EquipmentData in worn.values():
		total = StatBlock.sum(total, item.modifiers)
	var luck_percent: int = 0
	for item: EquipmentData in worn.values():
		for passive: PassiveData in item.passives:
			if passive.effect == &"luck_percent" and passive.helps(data) and passive.dormant_reason.is_empty():
				luck_percent = maxi(luck_percent, passive.amount)
	if luck_percent > 0:
		total.luck += roundi(total.luck * luck_percent / 100.0)
	return total


## What's worn in [param slot], or null.
func get_equipped(slot: EquipmentData.Slot) -> EquipmentData:
	return _equipped.get(slot, null)


## Every worn piece, in slot order.
func get_worn() -> Array[EquipmentData]:
	var out: Array[EquipmentData] = []
	for value: int in EquipmentData.Slot.values():
		if _equipped.has(value):
			out.append(_equipped[value])
	return out


## The slot [param item] is worn in, or -1.
func find_slot(item: EquipmentData) -> int:
	for value: int in _equipped:
		if _equipped[value] == item:
			return value
	return -1


## True if anything worn carries [param tag] (Darius's premium sneakers).
func has_equipment_tag(tag: StringName) -> bool:
	return _equipped.values().any(func(item: EquipmentData) -> bool: return item.tags.has(tag))


## Fighting unarmed: nothing in the weapon slot (His Father's Hands
## included), or a weapon that counts as unarmed (wraps, The Golden Gloves,
## Paid in Full).
func is_unarmed() -> bool:
	var weapon: EquipmentData = get_weapon()
	return weapon == null or weapon.is_unarmed_weapon()


## His Father's Hands is what the empty weapon slot is right now: unlocked,
## Sergio, nothing equipped. Equipping a weapon suspends it.
func has_fathers_hands() -> bool:
	if not fathers_hands or get_equipped(EquipmentData.Slot.WEAPON) != null:
		return false
	var hands: EquipmentData = load(FATHERS_HANDS_PATH) as EquipmentData
	return hands != null and why_cannot_wear(hands) == ""


## The weapon in use: what's worn, else His Father's Hands when active,
## else null (bare hands).
func get_weapon() -> EquipmentData:
	var worn: EquipmentData = get_equipped(EquipmentData.Slot.WEAPON)
	if worn != null:
		return worn
	return load(FATHERS_HANDS_PATH) as EquipmentData if has_fathers_hands() else null


## The family of the weapon in use (UNARMED for bare hands).
func get_weapon_family() -> EquipmentData.Family:
	var weapon: EquipmentData = get_weapon()
	if weapon == null or weapon.family == EquipmentData.Family.NONE:
		return EquipmentData.Family.UNARMED
	return weapon.family


## Favors or has mastered [param family]: its proficiency bonuses apply.
func is_proficient(family: EquipmentData.Family) -> bool:
	return data.favored_families.has(family) or masteries.has(family)


## Basic attack power in percent: the weapon's, else its family's.
func get_basic_power() -> int:
	var weapon: EquipmentData = get_weapon()
	if weapon != null and weapon.basic_power_percent >= 0:
		return weapon.basic_power_percent
	var family: FamilyData = EquipmentCatalog.get_family(get_weapon_family())
	return family.basic_power_percent if family != null else 100


## Basic attack recovery in work: the weapon's, else its family's.
func get_basic_recovery() -> float:
	var weapon: EquipmentData = get_weapon()
	if weapon != null and weapon.basic_recovery >= 0.0:
		return weapon.basic_recovery
	var family: FamilyData = EquipmentCatalog.get_family(get_weapon_family())
	return family.basic_recovery if family != null else TurnTimeline.STANDARD


## Basic attack stagger chance: the weapon's, else its family's.
func get_basic_stagger() -> int:
	var weapon: EquipmentData = get_weapon()
	if weapon != null and weapon.basic_stagger_chance >= 0:
		return weapon.basic_stagger_chance
	var family: FamilyData = EquipmentCatalog.get_family(get_weapon_family())
	return family.basic_stagger_chance if family != null else 0


## Percent of damage the wielder's Guard lets through (50 unless the family
## trades defense away).
func get_guard_percent() -> int:
	var family: FamilyData = EquipmentCatalog.get_family(get_weapon_family())
	return family.guard_percent if family != null and family.guard_percent > 0 else 50


## Skills the weapon in use brings (BAH GAWD, Cuando Lleguemos a Casa, Put
## It on My Tab).
func get_weapon_skills() -> Array[AbilityData]:
	var weapon: EquipmentData = get_weapon()
	return weapon.grants_skills if weapon != null else [] as Array[AbilityData]


## Proficiency passives in effect: the current family's when proficient,
## and with His Father's Hands every mastered family's (inherited; their
## damage and defense bypass are capped, see [GearKit]).
func get_proficiency_passives() -> Array[PassiveData]:
	var out: Array[PassiveData] = []
	var current: EquipmentData.Family = get_weapon_family()
	var families: Array[EquipmentData.Family] = []
	if is_proficient(current):
		families.append(current)
	if has_fathers_hands():
		for family: EquipmentData.Family in masteries:
			if not families.has(family):
				families.append(family)
	for family: EquipmentData.Family in families:
		var rules: FamilyData = EquipmentCatalog.get_family(family)
		if rules != null:
			out.append_array(rules.proficiency)
	return out


## Every passive in effect that helps this character: worn pieces (and His
## Father's Hands) in slot order, then proficiency bonuses.
func get_passives() -> Array[PassiveData]:
	var out: Array[PassiveData] = []
	var pieces: Array[EquipmentData] = get_worn()
	if has_fathers_hands():
		pieces.append(load(FATHERS_HANDS_PATH) as EquipmentData)
	for item: EquipmentData in pieces:
		for passive: PassiveData in item.passives:
			if passive.helps(data):
				out.append(passive)
	if scent != null:
		out.append(scent.fragrance)
	out.append_array(get_proficiency_passives())
	return out


## The strongest worn passive with [param effect] (duplicates don't add
## up), or null. Dormant passives count as worn but never apply.
func get_passive(effect: StringName) -> PassiveData:
	var best: PassiveData = null
	for passive: PassiveData in get_passives():
		if passive.effect == effect and passive.dormant_reason.is_empty() \
				and (best == null or passive.amount > best.amount):
			best = passive
	return best


## [member PassiveData.amount] of the strongest worn [param effect], or 0.
func get_passive_amount(effect: StringName) -> int:
	var passive: PassiveData = get_passive(effect)
	return passive.amount if passive != null else 0


func has_passive(effect: StringName) -> bool:
	return get_passive(effect) != null


## Status tags worn pieces (and passives) make this character immune to.
func get_immune_tags() -> Array[StringName]:
	var out: Array[StringName] = []
	for passive: PassiveData in get_passives():
		if passive.effect == &"immune":
			out.append_array(passive.tags)
	return out


## The strongest defense bypass in effect (The Golden Gloves, Brass
## Knuckles, Fist proficiency), in percent. His Father's Hands caps it at
## [constant FATHERS_HANDS_BYPASS_CAP].
func get_defense_bypass() -> int:
	var best: int = 0
	var weapon: EquipmentData = get_weapon()
	if weapon != null:
		best = weapon.defense_bypass_percent
	best = maxi(best, get_passive_amount(&"bypass"))
	return mini(best, FATHERS_HANDS_BYPASS_CAP) if has_fathers_hands() else best


## Why this character can't wear [param item] in [param slot] ("" if they
## can): the slot, who may wear it, or a refused weapon family. Doesn't
## check who else owns it; [Party] does that.
func why_cannot_wear(item: EquipmentData, slot: int = -1) -> String:
	if slot >= 0 and not item.fits(slot as EquipmentData.Slot):
		return "%s doesn't go in %s." % [item.display_name, EquipmentData.slot_name(slot as EquipmentData.Slot)]
	if not item.allowed_characters.is_empty() and not item.allowed_characters.has(data.id):
		return "Only %s can wear %s." % [_names(item.allowed_characters), item.display_name]
	if item.family != EquipmentData.Family.NONE and data.refused_families.has(item.family):
		return "%s won't use %s." % [data.display_name, EquipmentData.family_name(item.family).to_lower()]
	if item.family == EquipmentData.Family.TASER and not knows_taser():
		return "%s hasn't learned the Taser." % data.display_name
	return ""


## Tina carries one; Sergio can learn basic use.
func knows_taser() -> bool:
	return data.id == &"tina" or taser_trained


## The handgun in the Holster slot, or null.
func get_handgun() -> EquipmentData:
	var piece: EquipmentData = get_equipped(EquipmentData.Slot.HOLSTER)
	return piece if piece != null and piece.family == EquipmentData.Family.HANDGUN else null


## The Taser in the Holster slot, or null.
func get_taser() -> EquipmentData:
	var piece: EquipmentData = get_equipped(EquipmentData.Slot.HOLSTER)
	return piece if piece != null and piece.family == EquipmentData.Family.TASER else null


static func _names(ids: Array[StringName]) -> String:
	var names := PackedStringArray()
	for id_: StringName in ids:
		names.append(CharacterState.display_name_for(id_))
	return " or ".join(names)


## A character's display name from their id, for messages ("player" is
## Sergio).
static func display_name_for(id_: StringName) -> String:
	match id_:
		&"player":
			return "Sergio"
	return String(id_).capitalize()


## Where [param item] would go if no slot is named: its slot, or for an
## accessory the first empty accessory slot (else Accessory 1).
func default_slot(item: EquipmentData) -> EquipmentData.Slot:
	var slots: Array[EquipmentData.Slot] = item.get_slots()
	for slot: EquipmentData.Slot in slots:
		if get_equipped(slot) == null:
			return slot
	return slots[0]


## Puts [param item] on in [param slot] (default: [method default_slot]).
## Returns what was there before, or null. Refuses (returns null, changes
## nothing) if [method why_cannot_wear] says no; check it first.
func equip(item: EquipmentData, slot: int = -1) -> EquipmentData:
	var at: EquipmentData.Slot = default_slot(item) if slot < 0 else slot as EquipmentData.Slot
	if why_cannot_wear(item, at) != "":
		return null
	var previous: EquipmentData = get_equipped(at)
	_equipped[at] = item
	_after_equipment_change()
	return previous


## Takes off whatever is in [param slot]. Returns it, or null if empty.
func unequip(slot: EquipmentData.Slot) -> EquipmentData:
	var previous: EquipmentData = get_equipped(slot)
	if previous == null:
		return null
	_equipped.erase(slot)
	_after_equipment_change()
	return previous


## Cosmetic override: [param look] shows in [param slot] whatever is worn
## there; null goes back to showing the worn piece. Stats never change.
func set_look(slot: EquipmentData.Slot, look: EquipmentData) -> void:
	if look == null:
		_looks.erase(slot)
	else:
		_looks[slot] = look
	equipment_changed.emit()


## What [param slot] looks like: the override, else the worn piece, else null.
func get_look(slot: EquipmentData.Slot) -> EquipmentData:
	return _looks.get(slot, get_equipped(slot))


## True if [param slot] shows an override rather than the worn piece.
func has_look_override(slot: EquipmentData.Slot) -> bool:
	return _looks.has(slot)


## Health and stamina never sit above a maximum that just went down, and a
## higher maximum gives no free healing.
func _after_equipment_change() -> void:
	if health > get_max_health():
		health = get_max_health()
	if stamina > get_max_stamina():
		stamina = get_max_stamina()
	health_changed.emit(health, get_max_health())
	stamina_changed.emit(stamina, get_max_stamina())
	equipment_changed.emit()


func get_max_health() -> int:
	return get_stats().max_health


func get_max_stamina() -> int:
	return get_stats().max_stamina


func is_defeated() -> bool:
	return health <= 0


func is_full_health() -> bool:
	return health >= get_max_health()


func is_full_stamina() -> bool:
	return stamina >= get_max_stamina()


## Removes up to [param amount] health. Returns the amount actually lost.
func take_damage(amount: int) -> int:
	assert(amount >= 0, "use heal to add health")
	var before: int = health
	health = maxi(health - amount, 0)
	if health != before:
		health_changed.emit(health, get_max_health())
		if health == 0:
			defeated.emit()
	return before - health


## Adds up to [param amount] health, never past the maximum and never to a
## defeated character. Returns the amount actually restored.
func heal(amount: int) -> int:
	assert(amount >= 0, "use take_damage to remove health")
	if is_defeated():
		return 0
	var before: int = health
	health = mini(health + amount, get_max_health())
	if health != before:
		health_changed.emit(health, get_max_health())
	return health - before


## Brings a knocked-out character back with [param amount] health (at
## least 1, at most max). Does nothing to someone standing. Returns the
## health they came back with.
func revive(amount: int) -> int:
	if not is_defeated():
		return 0
	health = clampi(amount, 1, get_max_health())
	health_changed.emit(health, get_max_health())
	return health


func can_spend_stamina(amount: int) -> bool:
	return amount <= stamina


## Spends [param amount] stamina if there's enough; otherwise changes nothing.
func spend_stamina(amount: int) -> bool:
	assert(amount >= 0, "cost can't be negative")
	if not can_spend_stamina(amount):
		return false
	stamina -= amount
	if amount > 0:
		stamina_changed.emit(stamina, get_max_stamina())
	return true


## Adds up to [param amount] stamina, never past the maximum. Returns the
## amount actually restored.
func restore_stamina(amount: int) -> int:
	assert(amount >= 0, "use spend_stamina to remove stamina")
	var before: int = stamina
	stamina = mini(stamina + amount, get_max_stamina())
	if stamina != before:
		stamina_changed.emit(stamina, get_max_stamina())
	return stamina - before
