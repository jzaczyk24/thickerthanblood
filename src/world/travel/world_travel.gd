class_name WorldTravel
extends RefCounted
## The drive menu and where each choice leads, all read from data/travel/
## (ADR 0042). No autoload and no scene: callers change the scene themselves.

## Overridable so tests can add a destination without touching the game's.
static var directory: String = "res://data/travel/"

static var _cache: Array[TravelDestination] = []


static func get_all() -> Array[TravelDestination]:
	if _cache.is_empty():
		for file: String in DirAccess.get_files_at(directory):
			var path: String = directory + file.trim_suffix(".remap")
			if path.ends_with(".tres"):
				var entry: TravelDestination = load(path) as TravelDestination
				if entry != null:
					_cache.append(entry)
		_cache.sort_custom(func(a: TravelDestination, b: TravelDestination) -> bool:
			return a.order < b.order or (a.order == b.order and String(a.id) < String(b.id)))
	return _cache


static func refresh() -> void:
	_cache.clear()


static func find(id: StringName) -> TravelDestination:
	for entry: TravelDestination in get_all():
		if entry.id == id:
			return entry
	return null


## Those offered right now.
static func open_destinations() -> Array[TravelDestination]:
	return get_all().filter(func(entry: TravelDestination) -> bool:
		return Requirements.met(entry.requires))


## {"scene", "spawn"} for [param entry], or {} if it leads nowhere.
static func target_of(entry: TravelDestination) -> Dictionary:
	# A scene of its own wins: a neighborhood can be entered through a place
	# that is not one of its street maps (the Malba estate gate).
	if entry.neighborhood == &"" or entry.scene != "":
		return {"scene": entry.scene, "spawn": entry.spawn} if entry.scene != "" else {}
	for hood: Neighborhood in Neighborhood.get_all():
		if hood.id == entry.neighborhood:
			var point: Dictionary = hood.arrival(entry.arrival)
			if point.is_empty() or not hood.maps.has(point["map"]):
				return {}
			return {"scene": String(hood.maps[point["map"]]["scene"]), "spawn": StringName(String(point["spawn"]))}
	return {}


## Every mistake in the destinations' own data; empty when sound.
static func data_problems() -> PackedStringArray:
	var problems := PackedStringArray()
	var seen: Dictionary[StringName, bool] = {}
	for entry: TravelDestination in get_all():
		if seen.has(entry.id):
			problems.append("%s is listed twice" % entry.id)
		seen[entry.id] = true
		if entry.prompt == "":
			problems.append("%s has no menu line" % entry.id)
		var target: Dictionary = target_of(entry)
		if target.is_empty() or not ResourceLoader.exists(String(target["scene"])):
			problems.append("%s leads nowhere" % entry.id)
		for condition: String in entry.requires:
			var why: String = Requirements.problem(condition)
			if why != "":
				problems.append("%s: %s" % [entry.id, why])
	return problems
