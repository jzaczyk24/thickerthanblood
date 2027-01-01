extends RefCounted
## The "Development" page of the pause menu, shown in a development slice
## (brief FL01 section 2). Up, down and interact only, so a pad does it all.

const Transit: GDScript = preload("res://src/dev/transit.gd")
const Slices: GDScript = preload("res://src/dev/dev_slices.gd")
const Overlay: GDScript = preload("res://src/dev/flushing_overlay.gd")
const Hud: GDScript = preload("res://src/dev/dev_hud.gd")
const Malba: GDScript = preload("res://src/dev/malba_dev.gd")
const Density: GDScript = preload("res://src/world/pedestrians/pedestrian_density.gd")
const SELECT_SCENE: String = "res://src/dev/dev_select.tscn"
const PARTY: Array[StringName] = [&"alex", &"tina", &"darius"]
const ENCOUNTERS: Array[Array] = [
	["Fight: two", "res://data/dev/flushing/two.tres"],
	["Fight: three, mixed weapons", "res://data/dev/flushing/three.tres"],
	["Fight: four, crowd control", "res://data/dev/flushing/four.tres"],
	["Bout: Flushing mastery", "res://data/encounters/challenges/flushing_mastery.tres"],
]

enum Row { BACK, SELECT, RESTART, RESTORE, MONEY, ENCOUNTERS, COLLISION, TRIGGERS, STATS, DENSITY, PARTY_ROW, FIGHT, GUIDES, TRAVEL, MALBA_ERA, MALBA_MARKERS, LIGHT }

var _rows: Array[Array] = []


## The labels of the page, in order.
func rows(tree: SceneTree) -> PackedStringArray:
	var hud: Node = Hud.get_or_make(tree)
	_rows = [[Row.BACK, 0], [Row.SELECT, 0], [Row.RESTART, 0], [Row.RESTORE, 0], [Row.MONEY, 0], [Row.ENCOUNTERS, 0],
			[Row.COLLISION, 0], [Row.TRIGGERS, 0], [Row.STATS, 0], [Row.DENSITY, 0]]
	for i: int in PARTY.size():
		_rows.append([Row.PARTY_ROW, i])
	if DevBuild.slice == &"flushing":
		_rows.append([Row.GUIDES, 0])
		for i: int in ENCOUNTERS.size():
			_rows.append([Row.FIGHT, i])
	if Transit.active() and tree.current_scene is Level and (tree.current_scene is QueensStreet or tree.current_scene is EstateRoom or CarStops.stops_in(tree.current_scene.scene_file_path)):
		for id: String in Transit.STOPS:
			_rows.append([Row.TRAVEL, id])
	if tree.current_scene is EstateRoom:
		_rows.append([Row.MALBA_ERA, 0])
		_rows.append([Row.MALBA_MARKERS, 0])
	if tree.current_scene is GantryPark:
		_rows.append([Row.LIGHT, 0])
	var out := PackedStringArray()
	for row: Array in _rows:
		out.append(_label(row, hud))
	return out


func _label(row: Array, hud: Node) -> String:
	match row[0]:
		Row.MALBA_ERA:
			return "Malba year: " + String(Malba.call(&"era_label"))
		Row.MALBA_MARKERS:
			return "Malba door markers: %s" % _on(Malba.get(&"show_markers"))
		Row.LIGHT:
			return "Gantry light: %s" % String(GantryPark.current_time()).replace("night", "midnight")
		Row.TRAVEL:
			return "Travel: " + String(Transit.STOPS[row[1]][0])
		Row.BACK:
			return "Back"
		Row.SELECT:
			return "Return to slice selector"
		Row.RESTART:
			return "Restart this slice"
		Row.RESTORE:
			return "Restore party HP and SP"
		Row.MONEY:
			return "Add $500 (now $%d)" % (GameState.money / 100)
		Row.ENCOUNTERS:
			return "Encounters: %s" % ("off" if DevBuild.encounters_off else "on")
		Row.COLLISION:
			return "Collision shapes: %s" % _on(hud.get(&"show_collision"))
		Row.TRIGGERS:
			return "Interaction and trigger shapes: %s" % _on(hud.get(&"show_triggers"))
		Row.STATS:
			return "Performance and position: %s" % _on(hud.get(&"show_stats"))
		Row.DENSITY:
			return "Pedestrians: %s" % Density.call(&"label")
		Row.GUIDES:
			return "Flushing guides: %s" % _on(Overlay.shown)
		Row.PARTY_ROW:
			return "%s fights: %s" % [String(PARTY[row[1]]).capitalize(), _on(fighting().has(PARTY[row[1]]))]
	return ENCOUNTERS[row[1]][0]


static func _on(value: bool) -> String:
	return "on" if value else "off"


static func fighting() -> Array[StringName]:
	if not DevBuild.party_override.is_empty():
		return DevBuild.party_override.filter(func(id: StringName) -> bool: return id != &"none")
	var out: Array[StringName] = []
	for member: CharacterState in GameState.party.members:
		if member != GameState.player:
			out.append(member.data.id)
	return out


## Who fights beside Sergio. "none" stands for an empty list, which would
## otherwise mean "as the encounter says".
static func toggle_member(id: StringName) -> void:
	var now: Array[StringName] = fighting()
	if now.has(id):
		now.erase(id)
	else:
		GameState.join_party(id)
		now.append(id)
	if now.is_empty():
		now.append(&"none")
	DevBuild.party_override = now


## Does what row [param index] says. Returns "close" to close the pause menu,
## "back" for its first page, "" to stay.
func pick(index: int, tree: SceneTree) -> String:
	if index < 0 or index >= _rows.size():
		return ""
	var row: Array = _rows[index]
	var hud: Node = Hud.get_or_make(tree)
	match row[0]:
		Row.BACK:
			return "back"
		Row.LIGHT:
			var times: Array[StringName] = GantryParkPlan.TIMES
			GantryPark.forced_time = times[(times.find(GantryPark.current_time()) + 1) % times.size()]
			(tree.current_scene as GantryPark).apply_time()
		Row.TRAVEL:
			if Transit.travel(tree, row[1]):
				return "close"
		Row.MALBA_ERA:
			Malba.call(&"cycle_era")
			# The room is set out again for the new year, where he stands.
			var room: EstateRoom = tree.current_scene as EstateRoom
			GameState.set_location(room.scene_file_path, &"")
			GameState.return_position = room.player.global_position
			GameState.return_facing = room.player.facing
			GameState.has_return_point = true
			tree.paused = false
			tree.reload_current_scene.call_deferred()
			return "close"
		Row.MALBA_MARKERS:
			Malba.set(&"show_markers", not Malba.get(&"show_markers"))
			var markers: Node2D = tree.current_scene.get_node_or_null(^"DevMarkers") as Node2D
			if markers != null:
				markers.visible = Malba.get(&"show_markers")
		Row.SELECT:
			Slices.set(&"gallery_return", String(DevBuild.slice).begins_with("bp_"))
			_leave_for(tree, SELECT_SCENE)
			return "close"
		Row.RESTART:
			_leave_for(tree, Slices.start(DevBuild.slice))
			return "close"
		Row.RESTORE:
			for member: CharacterState in GameState.party.members:
				if member.is_defeated():
					member.revive(1)
				member.heal(member.get_max_health())
				member.restore_stamina(member.get_max_stamina())
		Row.MONEY:
			GameState.add_money(50000)
		Row.ENCOUNTERS:
			DevBuild.encounters_off = not DevBuild.encounters_off
		Row.COLLISION:
			hud.set(&"show_collision", not hud.get(&"show_collision"))
		Row.TRIGGERS:
			hud.set(&"show_triggers", not hud.get(&"show_triggers"))
		Row.STATS:
			hud.set(&"show_stats", not hud.get(&"show_stats"))
		Row.DENSITY:
			Density.call(&"cycle")
		Row.GUIDES:
			Overlay.toggle()
		Row.PARTY_ROW:
			toggle_member(PARTY[row[1]])
		Row.FIGHT:
			if fight(tree, ENCOUNTERS[row[1]][1]):
				return "close"
	return ""


## Sets up a fight from where the player stands.
static func fight(tree: SceneTree, path: String) -> bool:
	var level: Level = tree.current_scene as Level
	if level == null or level.player == null or not ResourceLoader.exists(path):
		return false
	GameState.start_encounter(load(path) as EncounterData, level.player.global_position, level.player.facing)
	_leave_for(tree, GameState.COMBAT_SCENE)
	return true


static func _leave_for(tree: SceneTree, scene: String) -> void:
	if scene != "":
		tree.paused = false
		tree.change_scene_to_file.call_deferred(scene)
