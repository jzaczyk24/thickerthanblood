extends RefCounted
## The development slices (brief FL01 section 2): each starts from a clean,
## deterministic state and saves to its own file, never the player's.

const SAVE_DIR: String = "user://dev/"
const FLAG: StringName = &"dev_slice"
const START_MONEY: int = 25000
const QA_SEED: int = 2002
const BLOCKOUT: String = "Blockout"
const IN_DEVELOPMENT: String = "In Development"
const PLAYABLE: String = "Playable"
## {item file, count}
const RESTORATIVES: Array[Array] = [["sandwich", 3], ["pizza_slice", 2], ["spark_cola", 3], ["chillsteep_lemon", 2]]

## In menu order. {id, label, status}
const SLICES: Array[Dictionary] = [
	{"id": &"prologue", "label": "Prologue 1990", "status": PLAYABLE},
	{"id": &"whitestone", "label": "Whitestone 2002", "status": PLAYABLE},
	{"id": &"malba", "label": "Malba (the house)", "status": PLAYABLE},
	{"id": &"flushing", "label": "Flushing", "status": IN_DEVELOPMENT},
	{"id": &"astoria", "label": "Astoria", "status": IN_DEVELOPMENT},
	{"id": &"long_island_city", "label": "Long Island City", "status": IN_DEVELOPMENT},
	{"id": &"jamaica", "label": "Jamaica", "status": IN_DEVELOPMENT},
	{"id": &"jackson_heights", "label": "Jackson Heights", "status": IN_DEVELOPMENT},
	{"id": &"malba_grounds", "label": "Malba estate", "status": PLAYABLE},
	{"id": &"hands", "label": "His Father's Hands (memory)", "status": IN_DEVELOPMENT},
	{"id": &"gantry", "label": "Gantry Plaza lab", "status": IN_DEVELOPMENT},
	{"id": &"combat_lab", "label": "Combat Sandbox", "status": IN_DEVELOPMENT},
]
## Slices that are a testing room of their own: no save file, no state.
const LABS: Dictionary[StringName, String] = {
	&"gantry": "res://src/debug/gantry_lab.tscn",
	&"combat_lab": "res://src/debug/combat_lab.tscn",
}


## Which movement the selector's next fight starts in, and whether it is the
## whole encounter with its conversation (read by gantry_fight.gd).
static var gantry_movement: int = 0
static var gantry_whole: bool = false
## Gantry Plaza's entries (GP01), in menu order: {id, label}.
const GANTRY_ENTRIES: Array[Dictionary] = [
	{"id": &"gp01_day", "label": "Day exploration"},
	{"id": &"gp01_sunset", "label": "Sunset exploration"},
	{"id": &"gp01_night", "label": "Midnight exploration"},
	{"id": &"gp01_before", "label": "Before the confrontation"},
	{"id": &"gp01_i", "label": "Movement I · Just Business"},
	{"id": &"gp01_ii", "label": "Movement II · Collateral Damage"},
	{"id": &"gp01_iii", "label": "Movement III · His Father's Son"},
	{"id": &"gp01_fight", "label": "Full final encounter"},
	{"id": &"gp01_review", "label": "Cinematic review (13 shots)"},
	{"id": &"gp01_finale", "label": "Complete finale, arrival to ending"},
]


## The Boss Gallery (docs/bosses/BOSS_ART.md): which fight boss_preview.gd
## runs, and whether the selector should open on the gallery again.
static var boss_preview: StringName = &""
static var gallery_return: bool = false
const PREVIEW_SCENE: String = "res://src/dev/boss_preview.tscn"
const CHALLENGE_DIR: String = "res://data/encounters/challenges/"
## The chapter renders, in the order of [constant BossArt.CHAPTER].
const CHAPTER_PREVIEWS: Array[StringName] = [&"bp_chapter_1", &"bp_chapter_2", &"bp_chapter_3", &"bp_chapter_4"]
const CHAPTER_LABELS: PackedStringArray = ["pipe wrench", "boxer", "burgundy suit", "green coat"]
const VIKTOR_MOVEMENTS: Array[StringName] = [&"bp_viktor_i", &"bp_viktor_ii", &"bp_viktor_iii"]
const VIKTOR_FULL: StringName = &"bp_viktor_full"
const VIKTOR_LABELS: PackedStringArray = ["Viktor I · Just Business", "Viktor II · Collateral Damage",
		"Viktor III · His Father's Son", "Viktor, complete encounter"]


## The gallery's own bosses, in menu order: {id, label}.
static func boss_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in CHAPTER_PREVIEWS.size():
		out.append({"id": CHAPTER_PREVIEWS[i], "label": "Chapter boss %d (%s)" % [i + 1, CHAPTER_LABELS[i]]})
	var viktor: Array[StringName] = VIKTOR_MOVEMENTS.duplicate()
	viktor.append(VIKTOR_FULL)
	for i: int in viktor.size():
		out.append({"id": viktor[i], "label": VIKTOR_LABELS[i]})
	return out


## The existing challenge bouts: {id, label, foe}, one row per opponent. The
## rows of a bout with several opponents all start that bout.
static func challenge_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for file: String in ResourceLoader.list_directory(CHALLENGE_DIR):
		if file.ends_with(".tres"):
			var name: String = file.trim_suffix(".tres")
			var encounter: EncounterData = load(CHALLENGE_DIR + file) as EncounterData
			for i: int in encounter.enemies.size():
				out.append({"id": StringName("bp_" + name),
						"label": name.capitalize() + ("" if i == 0 else " · %d" % (i + 1)),
						"foe": encounter.enemies[i]})
	return out


## The challenge encounter a preview id stands for, "" if it isn't one.
static func challenge_path(id: StringName) -> String:
	var path: String = CHALLENGE_DIR + String(id).trim_prefix("bp_") + ".tres"
	return path if String(id).begins_with("bp_") and ResourceLoader.exists(path) else ""


## Starts a gallery fight in a slot of its own. "" if there is no such one.
static func start_boss(id: StringName) -> String:
	if challenge_path(id) == "" and not boss_entries().any(func(e: Dictionary) -> bool: return e["id"] == id):
		return ""
	_enter(id)
	_clean()
	boss_preview = id
	return PREVIEW_SCENE


## Starts a Gantry Plaza entry. Returns the scene to change to, "" if there
## is no such entry. The explorations and the finale save to their own slot.
static func start_gantry(id: StringName) -> String:
	if not GANTRY_ENTRIES.any(func(entry: Dictionary) -> bool: return entry["id"] == id):
		return ""
	_enter(id)
	_clean()
	match id:
		&"gp01_review":
			return "res://src/dev/gantry_review.tscn"
		&"gp01_i", &"gp01_ii", &"gp01_iii", &"gp01_fight":
			gantry_movement = maxi([&"gp01_i", &"gp01_ii", &"gp01_iii"].find(id), 0)
			gantry_whole = id == &"gp01_fight"
			return "res://src/dev/gantry_fight.tscn"
	SaveGame.delete()
	_gantry_party()
	var map: StringName = &"approach"
	match id:
		&"gp01_day", &"gp01_sunset", &"gp01_night":
			GantryPark.forced_time = StringName(String(id).trim_prefix("gp01_"))
		&"gp01_before", &"gp01_finale":
			for flag: StringName in GantryGate.FREE_NIGHT_FLAGS.values():
				GameState.set_flag(flag)
			if id == &"gp01_before":
				map = &"arena"
	GameState.set_flag(FLAG, String(id))
	var scene: String = GantryParkPlan.scene_of(map)
	GameState.set_location(scene, &"entrance")
	return scene


## All four, dressed and stocked as the main story's preset has them.
static func _gantry_party() -> void:
	var preset: GantryPreset = GantrySetup.load_preset(&"main_story")
	for id: StringName in TravelingParty.IDS:
		var member: CharacterState = GameState.join_party(id)
		GameState.travel.join(id)
		var loadout: LoadoutData = preset.loadouts.get(id) as LoadoutData
		if loadout != null:
			GameState.party.apply_loadout(member, loadout)
		member.heal(member.get_max_health())
		member.restore_stamina(member.get_max_stamina())
	for path: String in preset.bag:
		GameState.award_item(load(path) as ItemData, preset.bag[path])


## Where a custom party can start (Party 01).
const CUSTOM_HOODS: Array[StringName] = [&"whitestone", &"flushing", &"astoria", &"jackson_heights",
		&"jamaica", &"long_island_city"]
## {label, ids}
const PRESETS: Array[Dictionary] = [
	{"label": "Sergio only", "ids": [&"player"]},
	{"label": "The brothers", "ids": [&"player", &"alex"]},
	{"label": "All four", "ids": [&"player", &"alex", &"tina", &"darius"]},
]


static func custom_slot(hood: StringName) -> StringName:
	return StringName("custom_%s" % hood)


## [param cast] with [param leader] in front, keeping the others' order. Empty
## when the cast is empty, holds a stranger, or lacks the leader.
static func lineup(cast: Array, leader: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for value: Variant in cast:
		var id := StringName(value)
		if not TravelingParty.IDS.has(id):
			return []
		if not out.has(id):
			out.append(id)
	if not out.has(leader):
		return []
	out.erase(leader)
	out.push_front(leader)
	return out


## Starts [param hood] with exactly [param cast], [param leader] in front, in a
## save slot of its own. "" if the choice isn't valid.
static func start_custom(hood: StringName, cast: Array, leader: StringName) -> String:
	var order: Array[StringName] = lineup(cast, leader)
	if order.is_empty() or not CUSTOM_HOODS.has(hood):
		return ""
	_enter(custom_slot(hood))
	DevBuild.slice = hood
	SaveGame.delete()
	_clean()
	for id: StringName in order:
		GameState.join_party(id)
	GameState.travel.custom = true
	GameState.travel.set_order(order)
	var scene: String = _supply(hood)
	GameState.set_flag(FLAG, String(custom_slot(hood)))
	if hood == &"flushing":
		TrafficDirector.qa_seed = QA_SEED
	return scene


## Continues the custom start's own save. "" if there is none.
static func resume_custom(hood: StringName) -> String:
	var scene: String = resume(custom_slot(hood))
	if scene != "":
		DevBuild.slice = hood
		if hood == &"flushing":
			TrafficDirector.qa_seed = QA_SEED
	return scene


static func find(id: StringName) -> Dictionary:
	for entry: Dictionary in SLICES:
		if entry["id"] == id:
			return entry
	return {}


static func save_path(id: StringName) -> String:
	return SAVE_DIR + "slice_%s.json" % id


static func has_save(id: StringName) -> bool:
	if LABS.has(id):
		return false
	var before: String = SaveGame.path
	SaveGame.path = save_path(id)
	var found: bool = SaveGame.exists()
	SaveGame.path = before
	return found


## Points saving at the slice's own slot.
static func _enter(id: StringName) -> void:
	DevBuild.leave()
	DevBuild.production_save_path = SaveGame.path
	DevBuild.slice = id
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	SaveGame.path = save_path(id)


## Puts every runtime switch back where a fresh launch has it, so nothing
## carries from one slice to the next.
static func _clean() -> void:
	GameState.reset()
	Challenges.pending = PackedStringArray()
	WorldEvents.requested_fight = null
	RunSettings.toggled_on = false
	(load("res://src/world/pedestrians/pedestrian_density.gd") as GDScript).call(&"reset")
	BusService.just_arrived = false
	TrafficDirector.qa_seed = 0
	(load("res://src/dev/malba_dev.gd") as GDScript).call(&"reset")
	GantryPark.forced_time = &""


## Starts [param id] from the beginning. Returns the scene to change to, "" if
## there is no such slice.
static func start(id: StringName) -> String:
	if String(id).begins_with("gp01_"):
		return start_gantry(id)
	if String(id).begins_with("bp_"):
		return start_boss(id)
	if find(id).is_empty():
		return ""
	if LABS.has(id):
		_enter(id)
		_clean()
		return LABS[id]
	_enter(id)
	# A restart forgets the slice's save.
	SaveGame.delete()
	_clean()
	var scene: String = _set_up(id)
	GameState.set_flag(FLAG, String(id))
	# The same crowd and traffic every run, for comparing captures.
	if id == &"flushing":
		TrafficDirector.qa_seed = QA_SEED
	return scene


## Continues [param id]'s own save. "" if there is none.
static func resume(id: StringName) -> String:
	if not has_save(id):
		return ""
	_enter(id)
	_clean()
	if not SaveGame.restore(GameState, SaveGame.read()):
		return ""
	return GameState.level_path


static func _set_up(id: StringName) -> String:
	match id:
		&"prologue":
			return GameState.NEW_GAME_LEVEL
		&"whitestone":
			return GameState.FIRST_LEVEL
		&"malba":
			GameState.set_flag(PrologueScene.STAGE_FLAG, "2002")
			GameState.set_location(PrologueScene.MALBA_HOUSE, &"back_step")
			return PrologueScene.MALBA_HOUSE
		&"hands":
			DevUnlocks.ready_fathers_hands_memory()
			return "res://src/levels/prologue/fathers_hands_memory.tscn"
		&"malba_grounds":
			GameState.set_flag(PrologueScene.STAGE_FLAG, "done")
			GameState.set_flag(&"pro_complete")
			GameState.join_party(&"alex")
			GameState.travel.join(&"alex")
			var scene: String = _supply(&"malba")
			GameState.set_location(EstatePlan.scene("gate"), &"car")
			return EstatePlan.scene("gate") if scene != "" else ""
	return _set_up_neighborhood(id)


## Sergio and Alex, rested, with a little money and food, arriving where the
## neighborhood's first arrival point is.
static func _set_up_neighborhood(id: StringName) -> String:
	GameState.join_party(&"alex")
	GameState.travel.join(&"alex")
	return _supply(id)


## Outfits, rest, money and food, and the neighborhood's first arrival.
static func _supply(id: StringName) -> String:
	var hood: Neighborhood = null
	for each: Neighborhood in Neighborhood.get_all():
		if each.id == id:
			hood = each
	GameState.ensure_starting_outfits()
	for member: CharacterState in GameState.party.members:
		member.heal(member.get_max_health())
		member.restore_stamina(member.get_max_stamina())
	GameState.money = START_MONEY
	for row: Array in RESTORATIVES:
		var item: ItemData = ItemCatalog.find(StringName(String(row[0])))
		if item != null:
			GameState.award_item(item, int(row[1]))
	var point: Dictionary = hood.arrival()
	var scene: String = String(hood.maps[point["map"]]["scene"])
	GameState.set_location(scene, StringName(String(point["spawn"])))
	return scene
