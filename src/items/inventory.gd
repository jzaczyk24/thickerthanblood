class_name Inventory
extends RefCounted
## Items the player carries, as stacks keyed by item id. Unlimited stack
## size in 0.1.

signal changed

var _items: Dictionary[StringName, ItemData] = {}
var _counts: Dictionary[StringName, int] = {}


func add(item: ItemData, count: int = 1) -> void:
	assert(count > 0, "add at least one")
	_items[item.id] = item
	_counts[item.id] = get_count(item) + count
	changed.emit()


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


## Puts on a carried [param item]: it leaves the bag and whatever was in its
## slot goes back in. Returns false if it isn't carried.
func equip(item: EquipmentData, target: CharacterState) -> bool:
	if not remove(item):
		return false
	var previous: EquipmentData = target.equip(item)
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


## Carried items in the order they were first picked up.
func get_items() -> Array[ItemData]:
	var list: Array[ItemData] = []
	list.assign(_items.values())
	return list


func is_empty() -> bool:
	return _counts.is_empty()


func clear() -> void:
	_items.clear()
	_counts.clear()
	changed.emit()
