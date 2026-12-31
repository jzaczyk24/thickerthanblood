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


## Starts [param id] from the beginning. Returns the scene to change to, "" if
## there is no such slice.
static func start(id: StringName) -> String:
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
