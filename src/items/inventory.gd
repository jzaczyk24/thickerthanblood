class_name Inventory
extends RefCounted
## Items the player carries, as stacks keyed by item id. Unlimited stack
## size in 0.1.

signal changed

var _items: Dictionary[StringName, ItemData] = {}
var _counts: Dictionary[StringName, int] = {}


## Adds [param count] of [param item]. A unique piece is never carried
## twice: returns false and changes nothing if one is already here.
func add(item: ItemData, count: int = 1) -> bool:
	assert(count > 0, "add at least one")
	if item is EquipmentData and (item as EquipmentData).unique and (has(item) or count > 1):
		return false
	_items[item.id] = item
	_counts[item.id] = get_count(item) + count
	changed.emit()
	return true


func get_count(item: ItemData) -> int:
	return _counts.get(item.id, 0)


func has(item: ItemData, count: int = 1) -> bool:
	return get_count(item) >= count


## Removes [param count] if there are that many; otherwise changes nothing.
func remove(item: ItemData, count: int = 1) -> bool:
	assert(count > 0, "remove at least one")
	if not has(item, count):
		return false
	var left: int = get_count(item) - count
	if left == 0:
		_counts.erase(item.id)
		_items.erase(item.id)
	else:
		_counts[item.id] = left
	changed.emit()
	return true


## Uses one [param item] on [param target]: only if carried and it would
## help. Returns true if one was eaten.
func use(item: ItemData, target: CharacterState) -> bool:
	if not has(item) or not item.would_help(target):
		return false
	item.use_on(target)
	remove(item)
	return true


## Puts on a carried [param item], in [param slot] (default: its usual
## slot): it leaves the bag and whatever was there goes back in. Returns
## false if it isn't carried or [param target] can't wear it there.
func equip(item: EquipmentData, target: CharacterState, slot: int = -1) -> bool:
	var at: int = target.default_slot(item) if slot < 0 else slot
	if not has(item) or target.why_cannot_wear(item, at) != "":
		return false
	remove(item)
	var previous: EquipmentData = target.equip(item, at)
	if previous != null:
		add(previous)
	return true


## Takes off what's in [param slot] and puts it in the bag. Returns false if
## nothing was worn there.
func unequip(slot: EquipmentData.Slot, target: CharacterState) -> bool:
	var previous: EquipmentData = target.unequip(slot)
	if previous == null:
		return false
	add(previous)
	return true


## Why [param item] can't be sold here ("" if it can).
func why_unsellable(item: ItemData) -> String:
	if item is EquipmentData and not (item as EquipmentData).sellable:
		return "%s can't be sold." % item.display_name
	if item.keepsake or item.quest_item:
		return "%s isn't for sale." % item.display_name
	return ""


## Sells one carried [param item]. Returns the cents it fetched, or -1 if
## it isn't carried or can't be sold.
func sell(item: ItemData) -> int:
	if not has(item) or why_unsellable(item) != "":
		return -1
	remove(item)
	if item is ValuableData:
		return item.price
	return (item as EquipmentData).get_sell_value() if item is EquipmentData else item.price / 2


## Sells every carried piece of equipment of [param kind] that bulk sales
## take (not unsellable pieces or 100% Genuine). Returns the cents.
func sell_all_of_kind(kind: EquipmentData.Kind) -> int:
	var total: int = 0
	for item: ItemData in get_items():
		if item is EquipmentData:
			var gear: EquipmentData = item
			if gear.kind == kind and gear.bulk_sellable and why_unsellable(gear) == "":
				while has(gear):
					total += sell(gear)
	return total


## Throws one carried [param item] away. False if it can't be discarded
## (Ettore's Watch) or isn't carried.
func discard(item: ItemData) -> bool:
	if item is EquipmentData and not (item as EquipmentData).discardable:
		return false
	if item.keepsake or item.quest_item:
		return false
	return remove(item)


## Carried items in the order they were first picked up.
func get_items() -> Array[ItemData]:
	var list: Array[ItemData] = []
	list.assign(_items.values())
	return list


## The Valuables category (ADR 0018): carried resale goods only.
func get_valuables() -> Array[ValuableData]:
	var list: Array[ValuableData] = []
	for item: ItemData in _items.values():
		if item is ValuableData:
			list.append(item)
	return list


## The Key Items category: story items (a quest item) carried for a
## scripted moment. Never sold, thrown out, worn or used; a quest event
## takes them back. Kept apart from everything else in the menu.
func get_key_items() -> Array[ItemData]:
	return get_items().filter(func(item: ItemData) -> bool: return item.quest_item)


## Everything except Valuables and Key Items (food, drinks, gear, keepsakes).
func get_non_valuables() -> Array[ItemData]:
	return get_items().filter(func(item: ItemData) -> bool:
			return not item is ValuableData and not item.quest_item)


func is_empty() -> bool:
	return _counts.is_empty()


func clear() -> void:
	_items.clear()
	_counts.clear()
	changed.emit()
