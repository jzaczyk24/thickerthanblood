class_name TravelingParty
extends RefCounted
## Who is physically walking the neighborhoods, and who leads (Party 01).
##
## Three separate questions: who has joined and owns stats and gear is
## [member GameState.party]; who is here and who leads is this ordered list of
## ids, the first leading; who fights is each encounter's own rules. Nothing
## here touches [Party], and only story code, the player's reordering and a
## development custom start change it.

## The order, the presence or a lock changed.
signal changed

const SERGIO: StringName = &"player"
const IDS: Array[StringName] = [&"player", &"alex", &"tina", &"darius"]
const MAX_TRAVELERS: int = 4
## A set flag "travel_absent_<id>" keeps a member out until the story clears it.
const ABSENT_PREFIX: String = "travel_absent_"

## A development custom start chose the cast: story attendance leaves it alone
## and scripted beats that need someone missing are held back.
var custom: bool = false

var _order: Array[StringName] = [SERGIO]
## Holder -> reason shown in the Formation screen.
var _locks: Dictionary[StringName, String] = {}
## Holder -> the member a staged moment needs in front.
var _staged: Dictionary[StringName, StringName] = {}
## [code]func(id: StringName) -> bool[/code]: joined and not absent.
var _available: Callable


func _init(available: Callable) -> void:
	_available = available


## The stored order, including anyone the story has away for now.
func stored_order() -> Array[StringName]:
	return _order.duplicate()


## Everyone walking right now, leader first. Never empty.
func present() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in _order:
		if _available.call(id):
			out.append(id)
	if out.is_empty():
		out.append(SERGIO)
	for wanted: StringName in _staged.values():
		if out.has(wanted):
			out.erase(wanted)
			out.push_front(wanted)
	return out


func leader() -> StringName:
	return present()[0]


func is_present(id: StringName) -> bool:
	return present().has(id)


func is_leader(id: StringName) -> bool:
	return leader() == id


## Who could be put in front now: nobody else while something is locked.
func allowed_leaders() -> Array[StringName]:
	if is_locked():
		return [leader()]
	return present()


## Sets who travels, in order, keeping only the first of each valid id. False,
## changing nothing, if none is valid.
func set_order(ids: Array) -> bool:
	var next: Array[StringName] = _clean(ids)
	if next.is_empty():
		return false
	if next != _order:
		_order = next
		changed.emit()
	return true


## Adds [param id] at the back, for a story join. Harmless if already there.
func join(id: StringName) -> void:
	if IDS.has(id) and not _order.has(id) and _order.size() < MAX_TRAVELERS:
		_order.append(id)
		changed.emit()


func leave(id: StringName) -> void:
	if _order.size() > 1 and _order.has(id):
		_order.erase(id)
		changed.emit()


## The player's reordering of those present: [param ids] must be exactly the
## people present now. Anyone away keeps their place.
func reorder(ids: Array) -> bool:
	var here: Array[StringName] = present()
	if is_locked() or ids.size() != here.size():
		return false
	for id: StringName in here:
		if ids.count(id) != 1:
			return false
	var queue: Array = ids.duplicate()
	var next: Array[StringName] = []
	for id: StringName in _order:
		next.append(queue.pop_front() as StringName if here.has(id) else id)
	while not queue.is_empty():
		next.append(queue.pop_front() as StringName)
	_order = next
	changed.emit()
	return true


## Rotates the line by one, keeping the cycle: +1 puts the second in front,
## -1 the last. False when alone or locked.
func cycle(step: int) -> bool:
	var here: Array[StringName] = present()
	if here.size() < 2 or is_locked():
		return false
	var next: Array[StringName] = []
	for i: int in here.size():
		next.append(here[posmod(i + step, here.size())])
	return reorder(next)


func lock(holder: StringName, reason: String) -> void:
	_locks[holder] = reason
	changed.emit()


func unlock(holder: StringName) -> void:
	if _locks.erase(holder):
		changed.emit()


func is_locked() -> bool:
	return not _locks.is_empty() or not _staged.is_empty()


func lock_reason() -> String:
	for reason: String in _locks.values():
		return reason
	return "Not during a scene." if not _staged.is_empty() else ""


## Puts [param id] in front for a staged moment, without touching the stored
## order: [method release] restores the previous leader.
func stage(holder: StringName, id: StringName) -> void:
	_staged[holder] = id
	changed.emit()


func release(holder: StringName) -> void:
	if _staged.erase(holder):
		changed.emit()


## New game or load: back to Sergio alone, nothing locked or staged.
func reset() -> void:
	custom = false
	_order = [SERGIO]
	_locks.clear()
	_staged.clear()
	changed.emit()


## The part a save keeps.
func to_save() -> Dictionary:
	var ids: Array[String] = []
	for id: StringName in _order:
		ids.append(String(id))
	return {"order": ids, "custom": custom}


## Restores [method to_save]. Duplicates, unknown and unavailable ids are
## dropped, keeping the rest in order. A save from before this (no
## [param saved]) derives the story lineup from [param joined].
func load_save(saved: Variant, joined: Array, allow_custom: bool) -> void:
	_locks.clear()
	_staged.clear()
	custom = false
	var ids: Array = []
	if saved is Dictionary and (saved as Dictionary).get("order") is Array:
		custom = allow_custom and (saved as Dictionary).get("custom", false) == true
		ids = (saved as Dictionary)["order"]
	else:
		ids = [SERGIO] + ([&"alex"] if joined.has("alex") or joined.has(&"alex") else [])
	var next: Array[StringName] = _clean(ids).filter(
			func(id: StringName) -> bool: return _available.call(id))
	if next.is_empty():
		next.append(SERGIO)
	_order = next
	changed.emit()


func _clean(ids: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for value: Variant in ids:
		if not (value is String or value is StringName):
			continue
		var id := StringName(value)
		if IDS.has(id) and not out.has(id) and out.size() < MAX_TRAVELERS:
			out.append(id)
	return out
