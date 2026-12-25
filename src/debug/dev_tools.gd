extends RefCounted
## The actions behind the development tools menu ([code]dev_menu.gd[/code]).
## Loaded by path and only when [member Level.dev_tools_allowed] says so,
## never in release builds. Every action that changes something refuses
## (returns false or nothing) otherwise. See docs/DEV_TOOLS.md.

const ENCOUNTER_DIR: String = "res://data/encounters/"
const DIALOGUE_DIR: String = "res://data/dialogue/dev/"
const SPAWN_SCRIPT: GDScript = preload("res://src/world/spawn_point.gd")


static func allowed() -> bool:
	return Level.dev_tools_allowed.call()


# ---- teleport --------------------------------------------------------------------

## Every neighborhood arrival point, then every Whitestone map. Each is
## {label, scene, spawn}; an empty spawn means "the map's own first one".
static func destinations() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for hood: Neighborhood in Neighborhood.get_all():
		for point: Dictionary in hood.arrivals:
			out.append({"label": "%s · %s" % [hood.display_name, point["name"]],
					"scene": String(hood.maps[point["map"]]["scene"]), "spawn": StringName(String(point["spawn"]))})
	for hood: Neighborhood in Neighborhood.get_all():
		if hood.id != &"whitestone":
			continue
		var ids: Array = hood.maps.keys()
		ids.sort()
		for map_id: String in ids:
			out.append({"label": "Map · %s" % map_id, "scene": String(hood.maps[map_id]["scene"]), "spawn": &""})
	return out


## The id of the first [SpawnPoint] authored in [param scene_path], or "".
static func first_spawn(scene_path: String) -> StringName:
	var scene: PackedScene = load(scene_path) as PackedScene
	if scene == null:
		return &""
	var root: Node = scene.instantiate()
	var found: StringName = &""
	for node: Node in root.find_children("*", "Marker2D", true, false):
		if node.get_script() == SPAWN_SCRIPT:
			found = (node as SpawnPoint).id
			break
	root.free()
	return found


## Records the move in [code]GameState[/code]. The caller changes the scene.
static func set_destination(scene_path: String, spawn: StringName) -> bool:
	if not allowed() or not ResourceLoader.exists(scene_path):
		return false
	GameState.set_location(scene_path, spawn if spawn != &"" else first_spawn(scene_path))
	GameState.has_return_point = false
	GameState.seam_crossing = {}
	return true


# ---- story flags -----------------------------------------------------------------

static func flag_names() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(GameState.get_flags().keys())
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out


## On becomes off, off becomes on: a number goes to 0 or 1, anything else to
## false or true. The flag stays listed.
static func toggle_flag(flag: StringName) -> bool:
	if not allowed():
		return false
	var on: bool = not GameState.is_flag_set(flag)
	var value: Variant = GameState.get_flag(flag)
	if value is int or value is float:
		GameState.set_flag(flag, int(on))
	else:
		# A different kind of value can't be compared, so clear it first.
		if not value is bool:
			GameState.clear_flag(flag)
		GameState.set_flag(flag, on)
	return true


## Adds [param step] to a number flag; does nothing to other kinds.
static func step_flag(flag: StringName, step: int) -> bool:
	var value: Variant = GameState.get_flag(flag)
	if not allowed() or not (value is int or value is float):
		return false
	GameState.set_flag(flag, int(value) + step)
	return true


static func clear_flag(flag: StringName) -> bool:
	if not allowed():
		return false
	GameState.clear_flag(flag)
	return true


# ---- side stories ----------------------------------------------------------------

static func load_dev_stories() -> bool:
	if not allowed():
		return false
	Quests.include_dir(Quests.DEV_DIR)
	return true


## The development dialogue of story [param id], or "" if it has none.
static func dialogue_path(id: StringName) -> String:
	var path: String = DIALOGUE_DIR + String(id) + ".txt"
	return path if FileAccess.file_exists(path) else ""


static func story_state(id: StringName) -> String:
	var quest: QuestData = Quests.find(id)
	if quest == null:
		return "unknown"
	if Quests.is_done(id):
		return "done"
	if not Quests.is_available(id):
		return "locked"
	return "stage %d/%d" % [Quests.stage(id), quest.objectives.size()]


## Sets the stage directly, ignoring prerequisites. 0 is not started. Also
## un-finishes a finished story (rewards already paid stay paid).
static func set_stage(id: StringName, stage: int) -> bool:
	var quest: QuestData = Quests.find(id)
	if not allowed() or quest == null:
		return false
	var to: int = clampi(stage, 0, quest.objectives.size())
	GameState.clear_flag(Quests.done_flag(id))
	if to == 0:
		GameState.clear_flag(Quests.stage_flag(id))
	else:
		GameState.set_flag(Quests.stage_flag(id), to)
	return true


static func step_stage(id: StringName, step: int) -> bool:
	return set_stage(id, Quests.stage(id) + step)


## Back to never played. For a development story, also forgets what its own
## dialogue set, gave and fought, so it plays through again.
static func reset_story(id: StringName) -> bool:
	var quest: QuestData = Quests.find(id)
	if not allowed() or quest == null:
		return false
	set_stage(id, 0)
	GameState.clear_flag(Quests.fund_flag(id))
	GameState.clear_flag(StringName("quest_%s_open" % id))
	for extra: QuestOptional in quest.optional:
		GameState.clear_flag(extra.flag)
	var path: String = dialogue_path(id)
	if path == "":
		return true
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		var words: PackedStringArray = line.strip_edges().split(" ", false)
		if words.size() < 3 or words[0] != "~":
			continue
		if words[1] == "set":
			GameState.clear_flag(StringName(words[2]))
		elif words[1] == "do" and words[2].begins_with(WorldEvents.GIVE_ITEM):
			GameState.clear_flag(StringName("looted_gift_" + words[2].trim_prefix(WorldEvents.GIVE_ITEM)))
		elif words[1] == "do" and words[2].begins_with(WorldEvents.FIGHT):
			GameState.clear_flag(StringName("encounter_%s_won" % words[2].trim_prefix(WorldEvents.FIGHT)))
	return true


## Finishes it and pays its rewards, as playing it would.
static func complete_story(id: StringName) -> PackedStringArray:
	if not allowed():
		return PackedStringArray()
	return Quests.complete(id)


# ---- party -----------------------------------------------------------------------

## Characters who could still join.
static func absent_members() -> Array[StringName]:
	var out: Array[StringName] = []
	for file: String in DirAccess.get_files_at(GameState.CHARACTER_DIR):
		var id := StringName(file.trim_suffix(".remap").get_basename())
		if file.trim_suffix(".remap").ends_with(".tres") and GameState.party.get_member(id) == null:
			out.append(id)
	return out


static func add_member(id: StringName) -> bool:
	return allowed() and GameState.join_party(id) != null


static func set_level(member: CharacterState, level: int) -> bool:
	if not allowed():
		return false
	return set_xp(member, member.curve.get_xp_for(clampi(level, 1, member.curve.get_max_level())))


static func set_xp(member: CharacterState, xp: int) -> bool:
	if not allowed():
		return false
	if xp > member.xp:
		member.gain_xp(xp - member.xp)
	else:
		member.xp = xp
		member.health_changed.emit(member.health, member.get_max_health())
	return true


static func full_heal(member: CharacterState) -> bool:
	if not allowed():
		return false
	member.revive(member.get_max_health())
	member.heal(member.get_max_health())
	member.restore_stamina(member.get_max_stamina())
	return true


static func knock_out(member: CharacterState) -> bool:
	if not allowed():
		return false
	member.take_damage(member.health)
	return true


# ---- inventory -------------------------------------------------------------------

## Every item that isn't equipment, by name.
static func all_items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for dir: String in ItemCatalog.DIRS:
		for file: String in DirAccess.get_files_at(dir):
			var name: String = file.trim_suffix(".remap")
			var item: ItemData = load(dir + name) as ItemData if name.ends_with(".tres") else null
			if item != null and item.id != &"" and not item is EquipmentData:
				out.append(item)
	out.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.display_name < b.display_name)
	return out


## False for a unique piece the party already has.
static func add_item(item: ItemData, count: int = 1) -> bool:
	return allowed() and GameState.party.acquire(item, count)


static func remove_item(item: ItemData) -> bool:
	return allowed() and GameState.inventory.remove(item)


# ---- encounters ------------------------------------------------------------------

## Every encounter file, dev ones included.
static func encounter_paths(dir: String = ENCOUNTER_DIR) -> Array[String]:
	var out: Array[String] = []
	for file: String in DirAccess.get_files_at(dir):
		var name: String = file.trim_suffix(".remap")
		if name.ends_with(".tres"):
			out.append(dir + name)
	for sub: String in DirAccess.get_directories_at(dir):
		out.append_array(encounter_paths(dir + sub + "/"))
	return out


## Sets the fight up from where the player stands. The caller changes the scene.
static func start_encounter(path: String, at: Vector2, facing: Vector2) -> bool:
	if not allowed() or not ResourceLoader.exists(path):
		return false
	var fight: EncounterData = load(path) as EncounterData
	if fight == null:
		return false
	GameState.start_encounter(fight, at, facing)
	return true


# ---- save file -------------------------------------------------------------------

## What is in the save file on disk, a line each.
static func save_summary() -> PackedStringArray:
	var data: Dictionary = SaveGame.read()
	if data.is_empty():
		return PackedStringArray(["No readable save."])
	var place: Dictionary = data["location"]
	var members := PackedStringArray()
	for entry: Dictionary in data["members"]:
		members.append("%s L%d HP %d SP %d" % [entry["id"],
				LevelCurve.get_default().get_level(int(entry.get("xp", 0))), int(entry["health"]), int(entry["stamina"])])
	var money: int = int(data["money"])
	return PackedStringArray([
		"Version %d" % int(data["version"]),
		"Location %s (%d, %d)" % [String(place["level"]).get_file().get_basename(), int(place["x"]), int(place["y"])],
		"Party: %s" % ", ".join(members),
		"Flags: %d" % (data["flags"] as Array).size(),
		"Money $%d.%02d · played %d min" % [money / 100, money % 100, int(float(data.get("playtime", 0.0)) / 60.0)],
	])


static func save_now(position: Vector2, facing: Vector2) -> bool:
	if not allowed():
		return false
	return SaveGame.write(SaveGame.snapshot(GameState, position, facing))
