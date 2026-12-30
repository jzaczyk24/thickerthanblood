class_name SaveGame
extends RefCounted
## The one save slot (milestone 0.1, task 20). [method snapshot] turns the
## live [GameStateNode] into plain data, [method restore] puts it back, and
## [method write] / [method read] keep it in a JSON file, and never crash.
##
## An existing save is never silently discarded (ADR 0044). Each write keeps
## the save before it in ".prev", and [method read] falls back to the ".tmp"
## or ".prev" when the main file is missing or corrupt. A file this build
## can't read is copied to ".unreadable-N" before anything overwrites it. A
## newer-version save is never loaded. A save whose level is gone loads at
## Whitestone's arrival point.
##
## Saved: money, every flag (story, quests, progression and looted sources
## all live there), where the player stands, the party with each member's
## XP, health and stamina, the bag, who wears what and the time played. Not
## saved: a fight in progress (saving is only offered while walking), and
## levels and stats, which always come from the XP.
##
## Version 2 (ADR 0039) added XP and playtime. Version 1 files still load:
## [method migrate] brings them up to date in memory, the file itself only
## changes at the next save.

const VERSION: int = 2
## The fights that existed before XP did: a version 1 save that won them
## gets their XP, and nothing else, on loading.
const BEFORE_XP: Array[String] = ["res://data/encounters/pizzeria_street.tres",
		"res://data/encounters/pinche_gato_tough_guys.tres"]
## Where a save lands whose level no longer exists: its first arrival.
const FALLBACK_HOOD: String = "res://data/neighborhoods/whitestone.tres"

## Overridable so tests never touch the player's real save.
static var path: String = "user://save.json"
## [code]rename(from, to) -> Error[/code]. Overridable so tests can fail it.
static var rename: Callable = DirAccess.rename_absolute


static func exists() -> bool:
	return not read().is_empty()


## The live state as plain data. [param position] and [param facing] are
## where the player stands in the current level.
static func snapshot(state: GameStateNode, position: Vector2, facing: Vector2) -> Dictionary:
	var flags: Array = []
	var live: Dictionary[StringName, Variant] = state.get_flags()
	for key: StringName in live:
		var entry: Array = _encode_flag(live[key])
		if not entry.is_empty():
			flags.append([String(key), entry[0], entry[1]])
	var members: Array = []
	for member: CharacterState in state.party.members:
		members.append({
			"id": String(member.data.id),
			"xp": member.xp,
			"scent": String(member.scent.id) if member.scent != null else "",
			"health": member.health,
			"stamina": member.stamina,
			"loaded_rounds": member.loaded_rounds,
			"taser_cartridges": member.taser_cartridges,
		})
	var bag: Dictionary = {}
	for item: ItemData in state.inventory.get_items():
		bag[String(item.id)] = state.inventory.get_count(item)
	return {
		"version": VERSION,
		"money": state.money,
		"playtime": state.playtime_seconds,
		"flags": flags,
		"location": {
			"level": state.level_path,
			"spawn": String(state.spawn),
			"x": position.x, "y": position.y,
			"facing_x": facing.x, "facing_y": facing.y,
		},
		"members": members,
		"bag": bag,
		"equipment": state.party.save_equipment(),
		"travel": state.travel.to_save(),
	}


## Replaces [param state] with [param data] from [method snapshot]. Returns
## false, leaving the state untouched, if the data isn't a usable save.
static func restore(state: GameStateNode, data: Dictionary) -> bool:
	if not _is_valid(data):
		return false
	data = migrate(data)
	state.reset()
	state.playtime_seconds = _number(data.get("playtime"))
	state.money = int(data["money"])
	for entry: Variant in data["flags"]:
		var row: Array = entry
		state.set_flag(StringName(String(row[0])), _decode_flag(String(row[1]), row[2]))
	state.apply_weapon_progress()
	# Members first (the party shares the bag), then the bag, then who wears what.
	var saved_members: Array = data["members"]
	for entry: Variant in saved_members:
		var saved: Dictionary = entry
		var id_ := StringName(String(saved["id"]))
		var member: CharacterState = state.join_party(id_)
		if member == null:
			continue
		var scent_id := StringName(str(saved.get("scent", "")))
		if not scent_id.is_empty():
			var spray: ItemData = ItemCatalog.find(scent_id)
			if spray != null and spray.fragrance != null:
				member.scent = spray
		member.loaded_rounds = int(saved.get("loaded_rounds", 0))
		member.taser_cartridges = int(saved.get("taser_cartridges", 0))
	state.apply_weapon_progress()
	var bag: Dictionary = data["bag"]
	for id_: String in bag:
		var item: ItemData = ItemCatalog.find(StringName(id_))
		if item != null and int(bag[id_]) > 0:
			state.inventory.add(item, int(bag[id_]))
	var equipment: Variant = data.get("equipment", {})
	if equipment is Dictionary:
		state.party.load_equipment(equipment, EquipmentCatalog.find)
	# Health last: levels and worn gear raise the maximum.
	for entry: Variant in saved_members:
		var saved: Dictionary = entry
		var member: CharacterState = state.party.get_member(StringName(String(saved["id"])))
		if member != null:
			# A member whose XP is missing keeps what they joined with.
			if saved.has("xp"):
				member.xp = int(_number(saved["xp"], CharacterState.MAX_XP))
			member.health = clampi(int(saved["health"]), 0, member.get_max_health())
			member.stamina = clampi(int(saved["stamina"]), 0, member.get_max_stamina())
			# After the condition, so old wins level up like new ones do.
			member.gain_xp(int(_number(saved.get("xp_credit"), CharacterState.MAX_XP)))
			member.health_changed.emit(member.health, member.get_max_health())
			member.stamina_changed.emit(member.stamina, member.get_max_stamina())
	var joined: Array = []
	for member: CharacterState in state.party.members:
		joined.append(String(member.data.id))
	state.travel.load_save(data.get("travel"), joined, DevBuild.enabled())
	var place: Dictionary = data["location"]
	if not ResourceLoader.exists(String(place["level"])):
		_arrive_at_fallback(state)
		return true
	state.set_location(String(place["level"]), StringName(String(place.get("spawn", ""))))
	state.return_position = Vector2(float(place["x"]), float(place["y"]))
	state.return_facing = Vector2(float(place.get("facing_x", 0.0)), float(place.get("facing_y", 1.0)))
	state.has_return_point = true
	return true


static func _arrive_at_fallback(state: GameStateNode) -> void:
	var hood: Neighborhood = load(FALLBACK_HOOD) as Neighborhood
	var arrival: Dictionary = hood.arrival()
	var map: Dictionary = hood.maps[String(arrival["map"])]
	# The saved position belongs to the old level: stand at the spawn instead.
	state.set_location(String(map["scene"]), StringName(String(arrival["spawn"])))
	state.has_return_point = false


## [param data], a usable save of any known version, in today's format. A
## new Dictionary: the same file always gives the same result. From version
## 1: no playtime (0), and each member starts from 0 XP with the XP of every
## fight in [constant BEFORE_XP] they won as "xp_credit", which
## [method restore] awards the way a win does. Flags, money, items and
## drops stay exactly as saved.
static func migrate(data: Dictionary) -> Dictionary:
	var out: Dictionary = data.duplicate(true)
	if int(out["version"]) >= VERSION:
		return out
	out["version"] = VERSION
	out["playtime"] = 0.0
	var won: Dictionary[StringName, bool] = {}
	for entry: Variant in out["flags"]:
		var row: Array = entry
		if String(row[1]) == "b" and bool(row[2]):
			won[StringName(String(row[0]))] = true
	for entry: Variant in out["members"]:
		var saved: Dictionary = entry
		var id_ := StringName(String(saved["id"]))
		var credit: int = 0
		for fight_path: String in BEFORE_XP:
			var fight: EncounterData = load(fight_path) as EncounterData
			if fight != null and won.has(fight.get_won_flag()) and (id_ == &"player" or fight.allies.has(id_)):
				credit += fight.xp_reward
		saved["xp"] = 0
		saved["xp_credit"] = credit
	return out


## A saved number between 0 and [param highest], or 0 if it isn't one.
static func _number(value: Variant, highest: float = 1.0e12) -> float:
	if not (value is float or value is int):
		return 0.0
	var number: float = value
	return 0.0 if is_nan(number) else clampf(number, 0.0, highest)


## Writes [param data] to the slot, through a temporary file so a crash
## mid-write can't leave half a save. False if it couldn't be written, or if
## what is there now couldn't be kept first.
static func write(data: Dictionary) -> bool:
	if not _keep_existing():
		return false
	var temp: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	var stored: bool = file.store_string(JSON.stringify(data))
	file.close()
	if not stored:
		return false
	# Rename straight over the old save: there is never a moment without one.
	if rename.call(temp, path) == OK:
		return true
	# A platform or filesystem that won't overwrite: set the old save aside,
	# and put it back if the new one still can't take its place.
	var aside: String = path + ".bak"
	if not FileAccess.file_exists(path):
		return false
	# A leftover from a crash: _keep_existing has already dealt with it.
	if FileAccess.file_exists(aside):
		DirAccess.remove_absolute(aside)
	if rename.call(path, aside) != OK:
		return false
	if rename.call(temp, path) != OK:
		rename.call(aside, path)
		return false
	DirAccess.remove_absolute(aside)
	return true


## The saved data, or {} if there is no slot or nothing in it this version
## understands. A newer-version save is not skipped over for an older copy.
static func read() -> Dictionary:
	# The temporary file comes before the backup: left behind, it is a newer
	# save that never got renamed (Windows has no atomic overwrite).
	for slot: String in _slots():
		if not FileAccess.file_exists(slot):
			continue
		var data: Dictionary = _parse(slot)
		if _is_valid(data):
			return data
		if _version(data) > VERSION:
			break
	return {}


## True if there are save files but none that [method read] can load.
static func has_unreadable() -> bool:
	return _slots().any(FileAccess.file_exists) and read().is_empty()


## Removes the slot. Copies of unreadable files stay.
static func delete() -> void:
	for file: String in _slots():
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## The files that can hold the save, in the order they're tried.
static func _slots() -> Array[String]:
	return [path, path + ".tmp", path + ".prev", path + ".bak"]


## Before a write: copies aside every file this version can't read, then keeps
## the newest good save as the backup.
static func _keep_existing() -> bool:
	var newest: String = ""
	for slot: String in _slots():
		if not FileAccess.file_exists(slot):
			continue
		if not _is_valid(_parse(slot)):
			if not _preserve(slot):
				return false
		elif newest.is_empty():
			newest = slot
	var backup: String = path + ".prev"
	if newest.is_empty() or newest == backup:
		return true
	return DirAccess.copy_absolute(newest, backup) == OK


## Copies [param file] to the first free ".unreadable-N" name, unless an
## identical copy is already there. Never overwrites one.
static func _preserve(file: String) -> bool:
	var digest: String = FileAccess.get_md5(file)
	var number: int = 1
	while FileAccess.file_exists("%s.unreadable-%d" % [path, number]):
		if FileAccess.get_md5("%s.unreadable-%d" % [path, number]) == digest:
			return true
		number += 1
	return DirAccess.copy_absolute(file, "%s.unreadable-%d" % [path, number]) == OK


## The file's JSON object, or {} if it isn't one.
static func _parse(file: String) -> Dictionary:
	# A JSON instance reports a bad file as an error code, without logging.
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return {}
	return json.data


static func _version(data: Dictionary) -> int:
	return int(_number(data.get("version")))


static func _is_valid(data: Dictionary) -> bool:
	var version: int = _version(data)
	if version < 1 or version > VERSION:
		return false
	for key: String in ["money", "flags", "location", "members", "bag"]:
		if not data.has(key):
			return false
	if not data["flags"] is Array or not data["members"] is Array \
			or not data["bag"] is Dictionary or not data["location"] is Dictionary:
		return false
	var place: Dictionary = data["location"]
	for key: String in ["level", "x", "y"]:
		if not place.has(key):
			return false
	if String(place["level"]).is_empty():
		return false
	for entry: Variant in data["flags"]:
		if not entry is Array or (entry as Array).size() != 3:
			return false
	for entry: Variant in data["members"]:
		if not entry is Dictionary or not (entry as Dictionary).has_all(["id", "health", "stamina"]):
			return false
	return true


## [type, value] for a flag, or empty for a kind a save doesn't hold.
static func _encode_flag(value: Variant) -> Array:
	match typeof(value):
		TYPE_BOOL:
			return ["b", value]
		TYPE_INT:
			return ["i", value]
		TYPE_FLOAT:
			return ["f", value]
		TYPE_STRING, TYPE_STRING_NAME:
			return ["s", String(value)]
	return []


static func _decode_flag(kind: String, value: Variant) -> Variant:
	match kind:
		"b":
			return bool(value)
		"i":
			return int(value)
		"f":
			return float(value)
	return String(value)
