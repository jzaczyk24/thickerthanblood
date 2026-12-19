class_name Party
extends RefCounted
## The party: its members, one shared inventory and the wardrobe of looks
## (docs/COMBAT_DESIGN.md, "Equipment"). Equipment moves through here so the
## rules hold for everyone at once: a unique piece exists once, Ettore's
## Watch passes between Sergio and Alex only between fights, and a look stays
## available as a cosmetic override once acquired.

signal changed
## A piece of equipment joined the bag (GameState records grail finds).
signal acquired(item: EquipmentData)

## Save format of [method save_equipment]. Version 1 was the three-slot
## prototype (one clothing piece, one weapon, one accessory).
const SAVE_VERSION: int = 2

var members: Array[CharacterState] = []
## Shared by everyone.
var inventory: Inventory
## Set during a fight: equipment can't change (the watch passes between
## fights).
var locked: bool = false

## Item id -> piece: every look the party has acquired.
var _wardrobe: Dictionary[StringName, EquipmentData] = {}


func _init(items: Inventory = null) -> void:
	inventory = items if items != null else Inventory.new()


func add_member(state: CharacterState) -> void:
	if not members.has(state):
		members.append(state)
		changed.emit()


## The member whose character id is [param id_] ("player" is Sergio), or null.
func get_member(id_: StringName) -> CharacterState:
	for member: CharacterState in members:
		if member.data.id == id_:
			return member
	return null


## Who wears [param item], or null.
func get_wearer(item: EquipmentData) -> CharacterState:
	for member: CharacterState in members:
		if member.find_slot(item) >= 0:
			return member
	return null


## True if the party has [param item] anywhere: carried or worn.
func owns(item: EquipmentData) -> bool:
	return inventory.has(item) or get_wearer(item) != null


## Picks up [param item]: into the shared bag, and its look into the
## wardrobe. A unique piece the party already has is refused (false).
func acquire(item: ItemData, count: int = 1) -> bool:
	if item is EquipmentData:
		var gear: EquipmentData = item
		# His Father's Hands is a mastery, never carried.
		if (gear.unique and owns(gear)) or gear.tags.has(&"mastery"):
			return false
		_wardrobe[gear.id] = gear
	var ok: bool = inventory.add(item, count)
	if ok:
		if item is EquipmentData:
			acquired.emit(item as EquipmentData)
		changed.emit()
	return ok


## Records a look without the piece (it was worn or sold earlier).
func add_look(item: EquipmentData) -> void:
	_wardrobe[item.id] = item


func has_look(item: EquipmentData) -> bool:
	return _wardrobe.has(item.id)


## Every look acquired, in the order they were first picked up.
func get_looks() -> Array[EquipmentData]:
	var out: Array[EquipmentData] = []
	out.assign(_wardrobe.values())
	return out


## Looks [param member] could show in [param slot].
func get_looks_for(member: CharacterState, slot: EquipmentData.Slot) -> Array[EquipmentData]:
	return get_looks().filter(func(item: EquipmentData) -> bool:
		return member.why_cannot_wear(item, slot) == "")


## Why [param member] can't put [param item] on in [param slot] ("" if they
## can). The piece comes from the bag, or from another member (a transfer).
func why_cannot_equip(member: CharacterState, item: EquipmentData, slot: int = -1) -> String:
	if locked:
		return "Not during a fight."
	var at: int = member.default_slot(item) if slot < 0 else slot
	var why: String = member.why_cannot_wear(item, at)
	if why != "":
		return why
	var wearer: CharacterState = get_wearer(item)
	if wearer == member and member.find_slot(item) == at:
		return "Already worn there."
	if not inventory.has(item):
		if wearer == null:
			return "The party doesn't have %s." % item.display_name
		if wearer != member and not item.unique:
			return "%s is wearing it." % wearer.data.display_name
	return ""


## Puts [param item] on [param member] in [param slot] (default: its usual
## slot). From the bag, or taken off whoever wears it (that's how the watch
## passes between the brothers). What [param member] wore there goes back
## in the bag. Returns false and changes nothing if not allowed.
func equip(member: CharacterState, item: EquipmentData, slot: int = -1) -> bool:
	var at: int = member.default_slot(item) if slot < 0 else slot
	if why_cannot_equip(member, item, at) != "":
		return false
	var wearer: CharacterState = get_wearer(item)
	if wearer != null and not inventory.has(item):
		wearer.unequip(wearer.find_slot(item) as EquipmentData.Slot)
		inventory.add(item)
	var ok: bool = inventory.equip(item, member, at)
	_wardrobe[item.id] = item
	changed.emit()
	return ok


## Hands [param item] from whoever wears it to [param to], between fights
## (Ettore's Watch between Sergio and Alex).
func transfer(item: EquipmentData, to: CharacterState, slot: int = -1) -> bool:
	return get_wearer(item) != null and equip(to, item, slot)


## Takes off what [param member] wears in [param slot], into the bag.
func unequip(member: CharacterState, slot: EquipmentData.Slot) -> bool:
	if locked:
		return false
	var ok: bool = inventory.unequip(slot, member)
	if ok:
		changed.emit()
	return ok


## Shows [param look] in [param member]'s [param slot] (null: show what's
## worn). Only looks the party has acquired that the member could wear.
func set_look(member: CharacterState, slot: EquipmentData.Slot, look: EquipmentData) -> bool:
	if look != null and (not has_look(look) or member.why_cannot_wear(look, slot) != ""):
		return false
	member.set_look(slot, look)
	changed.emit()
	return true


## Dresses [param member] in [param loadout] for testing: acquires any
## piece the party lacks, takes the slot's old piece off, puts each on.
## Returns the pieces that couldn't go on.
func apply_loadout(member: CharacterState, loadout: LoadoutData) -> Array[EquipmentData]:
	var failed: Array[EquipmentData] = []
	for entry: int in loadout.slots:
		var item: EquipmentData = loadout.slots[entry]
		if item == null or member.get_equipped(entry as EquipmentData.Slot) == item:
			continue
		var worn_elsewhere: bool = get_wearer(item) != null and get_wearer(item) != member
		if not owns(item) or (not item.unique and worn_elsewhere and not inventory.has(item)):
			acquire(item)
		if not equip(member, item, entry):
			failed.append(item)
	return failed


## Every member's slots, looks and the wardrobe, by item id, for a save.
func save_equipment() -> Dictionary:
	var worn: Dictionary = {}
	var looks: Dictionary = {}
	for member: CharacterState in members:
		var slots: Dictionary = {}
		var shown: Dictionary = {}
		for value: int in EquipmentData.Slot.values():
			var slot := value as EquipmentData.Slot
			var item: EquipmentData = member.get_equipped(slot)
			if item != null:
				slots[EquipmentData.slot_name(slot)] = String(item.id)
			if member.has_look_override(slot):
				shown[EquipmentData.slot_name(slot)] = String(member.get_look(slot).id)
		worn[String(member.data.id)] = slots
		looks[String(member.data.id)] = shown
	var wardrobe: Array[String] = []
	for id_: StringName in _wardrobe:
		wardrobe.append(String(id_))
	return {"version": SAVE_VERSION, "worn": worn, "looks": looks, "wardrobe": wardrobe}


## Restores [method save_equipment]'s result, finding pieces with
## [param find] ([code]func(id: StringName) -> EquipmentData[/code]).
## Migrates version 1 (the prototype's {"clothing", "weapon", "accessory"}
## for the lead): clothing goes to Top, the accessory to Accessory 1, the
## weapon stays, and the new slots start empty. Unknown ids are skipped.
func load_equipment(saved: Dictionary, find: Callable) -> void:
	if int(saved.get("version", 1)) < 2:
		saved = migrate_v1(saved, members[0].data.id if not members.is_empty() else &"player")
	for member: CharacterState in members:
		for value: int in EquipmentData.Slot.values():
			member.unequip(value as EquipmentData.Slot)
			member.set_look(value as EquipmentData.Slot, null)
	for id_: String in saved.get("wardrobe", []):
		var look: EquipmentData = find.call(StringName(id_))
		if look != null:
			_wardrobe[look.id] = look
	var worn: Dictionary = saved.get("worn", {})
	var looks: Dictionary = saved.get("looks", {})
	for member: CharacterState in members:
		var slots: Dictionary = worn.get(String(member.data.id), {})
		for slot_name: String in slots:
			var slot: int = _slot_from_name(slot_name)
			var item: EquipmentData = find.call(StringName(slots[slot_name]))
			if slot >= 0 and item != null and member.why_cannot_wear(item, slot) == "":
				member.equip(item, slot)
				_wardrobe[item.id] = item
		var shown: Dictionary = looks.get(String(member.data.id), {})
		for slot_name: String in shown:
			var slot: int = _slot_from_name(slot_name)
			var look: EquipmentData = find.call(StringName(shown[slot_name]))
			if slot >= 0 and look != null:
				member.set_look(slot as EquipmentData.Slot, look)
	changed.emit()


## The prototype's three-slot save for [param lead] in today's format.
static func migrate_v1(saved: Dictionary, lead: StringName) -> Dictionary:
	var slots: Dictionary = {}
	var legacy: Dictionary = {"clothing": EquipmentData.LEGACY_CLOTHING,
			"weapon": EquipmentData.LEGACY_WEAPON, "accessory": EquipmentData.LEGACY_ACCESSORY}
	var wardrobe: Array[String] = []
	for key: String in legacy:
		if saved.has(key) and String(saved[key]) != "":
			var slot: EquipmentData.Slot = EquipmentData.migrate_legacy_slot(legacy[key])
			slots[EquipmentData.slot_name(slot)] = String(saved[key])
			wardrobe.append(String(saved[key]))
	return {"version": SAVE_VERSION, "worn": {String(lead): slots}, "looks": {}, "wardrobe": wardrobe}


static func _slot_from_name(slot_name: String) -> int:
	for value: int in EquipmentData.Slot.values():
		if EquipmentData.slot_name(value as EquipmentData.Slot) == slot_name:
			return value
	return -1
