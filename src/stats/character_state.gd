class_name CharacterState
extends RefCounted
## A character's current condition: health and stamina within the limits of
## their stats. Pure logic, no scene, so combat and menus share it.

signal health_changed(current: int, maximum: int)
signal stamina_changed(current: int, maximum: int)
signal defeated
## Something was put on or taken off.
signal equipment_changed

var data: CharacterData
var health: int
var stamina: int
## EquipmentData.Slot -> what's worn there.
var _equipped: Dictionary[int, EquipmentData] = {}
## EquipmentData.Slot -> cosmetic override shown instead of what's worn.
var _looks: Dictionary[int, EquipmentData] = {}


## Starts at full health and stamina.
func _init(character: CharacterData) -> void:
	data = character
	health = get_max_health()
	stamina = get_max_stamina()


## Final stats: base stats (raised by a base-stat piece such as Ettore's
## Watch, before anything else) plus every worn piece's modifiers.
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


## Base stats only, with no equipment at all (equipment disabled).
func get_base_stats() -> StatBlock:
	return data.base_stats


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
	var total: StatBlock = _scaled(data.base_stats, percent)
	for item: EquipmentData in worn.values():
		total = StatBlock.sum(total, item.modifiers)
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


## True if anything worn carries [param tag] (Dee's premium sneakers).
func has_equipment_tag(tag: StringName) -> bool:
	return _equipped.values().any(func(item: EquipmentData) -> bool: return item.tags.has(tag))


## Fighting unarmed: nothing in the weapon slot, or a weapon that counts as
## unarmed (The Golden Gloves).
func is_unarmed() -> bool:
	var weapon: EquipmentData = get_equipped(EquipmentData.Slot.WEAPON)
	return weapon == null or weapon.counts_as_unarmed


## Every passive from worn pieces that helps this character, in slot order.
func get_passives() -> Array[PassiveData]:
	var out: Array[PassiveData] = []
	for item: EquipmentData in get_worn():
		for passive: PassiveData in item.passives:
			if passive.helps(data):
				out.append(passive)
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


## Status tags worn pieces make this character immune to.
func get_immune_tags() -> Array[StringName]:
	var out: Array[StringName] = []
	for passive: PassiveData in get_passives():
		if passive.effect == &"immune":
			out.append_array(passive.tags)
	return out


## The strongest worn defense bypass (The Golden Gloves), in percent.
func get_defense_bypass() -> int:
	var best: int = 0
	for item: EquipmentData in _equipped.values():
		best = maxi(best, item.defense_bypass_percent)
	return best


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
	return ""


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
