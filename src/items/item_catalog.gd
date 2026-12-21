class_name ItemCatalog
extends RefCounted
## Every item the bag can hold, by id: consumables, quest items, keepsakes,
## valuables and equipment. What a save names. Reads the folders once.

const DIRS: Array[String] = [
	"res://data/items/",
	"res://data/items/quest/",
	"res://data/keepsakes/",
	"res://data/valuables/",
]

static var _by_id: Dictionary[StringName, ItemData] = {}


## The item with [param id_], or null.
static func find(id_: StringName) -> ItemData:
	if _by_id.is_empty():
		_load()
	if _by_id.has(id_):
		return _by_id[id_]
	return EquipmentCatalog.find(id_)


static func _load() -> void:
	for dir: String in DIRS:
		for file: String in DirAccess.get_files_at(dir):
			# In an export the files are .remap.
			var name: String = file.trim_suffix(".remap")
			if not name.ends_with(".tres"):
				continue
			var item: ItemData = load(dir + name) as ItemData
			if item != null and item.id != &"":
				_by_id[item.id] = item
