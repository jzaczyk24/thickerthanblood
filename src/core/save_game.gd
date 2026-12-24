class_name SaveGame
extends RefCounted
## The one save slot (milestone 0.1, task 20). [method snapshot] turns the
## live [GameStateNode] into plain data, [method restore] puts it back, and
## [method write] / [method read] keep it in a JSON file. A missing, corrupt
## or newer-than-known file reads as empty ({}): the game then carries on as
## if there were no save, and never crashes.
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
	var place: Dictionary = data["location"]
	state.set_location(String(place["level"]), StringName(String(place.get("spawn", ""))))
	state.return_position = Vector2(float(place["x"]), float(place["y"]))
	state.return_facing = Vector2(float(place.get("facing_x", 0.0)), float(place.get("facing_y", 1.0)))
	state.has_return_point = true
	return true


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
## mid-write can't leave half a save. False if it couldn't be written.
static func write(data: Dictionary) -> bool:
	var temp: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	# Rename straight over the old save: there is never a moment without one.
	if rename.call(temp, path) == OK:
		return true
	# A platform or filesystem that won't overwrite: set the old save aside,
	# and put it back if the new one still can't take its place.
	var backup: String = path + ".bak"
	if not FileAccess.file_exists(path) or rename.call(path, backup) != OK:
		return false
	if rename.call(temp, path) != OK:
		rename.call(backup, path)
		return false
	DirAccess.remove_absolute(backup)
	return true


## The saved data, or {} if there is no slot, it can't be parsed or it isn't
## a save this version understands.
static func read() -> Dictionary:
	# Windows has no atomic overwrite (Godot removes the old file, then moves):
	# a crash in between leaves the finished new save in the temporary file.
	var slot: String = path if FileAccess.file_exists(path) else path + ".tmp"
	if not FileAccess.file_exists(slot):
		return {}
	var text: String = FileAccess.get_file_as_string(slot)
	# A JSON instance reports a bad file as an error code, without logging.
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	var parsed: Dictionary = json.data
	return parsed if _is_valid(parsed) else {}


static func delete() -> void:
	for file: String in [path, path + ".tmp"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


static func _is_valid(data: Dictionary) -> bool:
	var version: int = int(data.get("version", 0))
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
	if String(place["level"]).is_empty() or not ResourceLoader.exists(String(place["level"])):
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
