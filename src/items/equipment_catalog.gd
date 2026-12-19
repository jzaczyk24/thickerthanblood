class_name EquipmentCatalog
extends RefCounted
## Every piece of equipment authored under data/equipment/, by id: what a
## save names and what the combat lab offers. Reads the folders once.

const ROOT: String = "res://data/equipment/"
const LOADOUTS: String = "res://data/loadouts/"

static var _by_id: Dictionary[StringName, EquipmentData] = {}


## Every piece, sorted by kind then name.
static func get_all() -> Array[EquipmentData]:
	_load()
	var out: Array[EquipmentData] = []
	out.assign(_by_id.values())
	out.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool:
		return a.display_name < b.display_name if a.kind == b.kind else a.kind < b.kind)
	return out


## The piece with [param id_], or null.
static func find(id_: StringName) -> EquipmentData:
	_load()
	return _by_id.get(id_, null)


## Sample loadouts for [param character] (every one if empty), by id.
static func get_loadouts(character: StringName = &"") -> Array[LoadoutData]:
	var out: Array[LoadoutData] = []
	for path: String in _files(LOADOUTS):
		var loadout: LoadoutData = load(path) as LoadoutData
		if loadout != null and (character == &"" or loadout.character == character):
			out.append(loadout)
	# The design's sample loadouts first, then extras such as Sergio's Gantry
	# loadout, each by id.
	out.sort_custom(func(a: LoadoutData, b: LoadoutData) -> bool:
		var a_extra: bool = String(a.id).ends_with("gantry")
		var b_extra: bool = String(b.id).ends_with("gantry")
		return String(a.id) < String(b.id) if a_extra == b_extra else b_extra)
	return out


static func _load() -> void:
	if not _by_id.is_empty():
		return
	var dirs: Array[String] = [ROOT]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for sub: String in DirAccess.get_directories_at(dir):
			dirs.append(dir + sub + "/")
		for path: String in _files(dir):
			var item: EquipmentData = load(path) as EquipmentData
			if item != null and item.id != &"":
				_by_id[item.id] = item


## .tres files in [param dir], also in an export (where they're .remap).
static func _files(dir: String) -> Array[String]:
	var out: Array[String] = []
	for file: String in DirAccess.get_files_at(dir):
		var name: String = file.trim_suffix(".remap")
		if name.ends_with(".tres") and not out.has(dir + name):
			out.append(dir + name)
	return out
