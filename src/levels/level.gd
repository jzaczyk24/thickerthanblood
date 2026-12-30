class_name Level
extends Node2D
## Root script for playable levels. On load, if [code]GameState[/code] says
## the player arrived here through a door, moves the player to that
## [SpawnPoint] and snaps the camera to them. Asks the [code]MusicManager[/code]
## for the level's music, which carries on (never restarts) if it's already
## playing, as it does through doors between a street and its shops.

## The area's music: a key from assets/music/v3/cues.json such as
## [code]&"150th_street"[/code]. Empty keeps whatever is playing, which is what
## interiors want. Give an interior a cue of its own to override the street's;
## the street picks up where it left off on the way back out. See docs/MUSIC.md.
@export var music_cue: StringName = &""

## Whether this build gets the development tools menu (docs/DEV_TOOLS.md).
## Overridable so tests can check a release build gets nothing.
static var dev_tools_allowed: Callable = OS.is_debug_build

@onready var player: Player = %Player
@onready var camera: GameCamera = %GameCamera
## Shared by everyone in the level who talks (NPCs, shops).
@onready var dialogue_box: DialogueBox = get_node_or_null(^"%DialogueBox")
@onready var shop_menu: ShopMenu = get_node_or_null(^"%ShopMenu")
@onready var item_menu: ItemMenu = get_node_or_null(^"%ItemMenu")
## The contextual interact prompt. Made here, not saved in level scenes, so
## every level (built by tools or by hand) gets the same one.
var interact_prompt: InteractPrompt
## The neighborhood map, in every level its street table knows
## ([Neighborhood]); null elsewhere, such as the 1990 prologue.
var neighborhood_map: NeighborhoodMap
## The same button everywhere else that can be walked: a page naming the
## place ([MapAreas]). Null where there is a neighborhood map.
var area_map: AreaMap
## The brothers' car, on the Whitestone streets ([CarStops]); null elsewhere.
var car_stops: CarStops
## The party walking together here; null where a story scene stages people or
## the place has no room for company.
var field_party: FieldParty


func _ready() -> void:
	# The party keep their faces in every 2002 conversation. A story scene
	# set in another year sets its own after this.
	if dialogue_box != null and dialogue_box.portraits.is_empty():
		dialogue_box.portraits = DialoguePortraits.PARTY_2002
	# The story scenes stage their own fades.
	if not has_method(&"cut_to_black"):
		FadeIn.over(self)
	interact_prompt = InteractPrompt.new()
	interact_prompt.name = "InteractPrompt"
	interact_prompt.player = player
	add_child(interact_prompt)
	var pause := PauseMenu.new()
	# Where the item menu has the button, pausing is its last row; over a
	# conversation that menu can't open, so the button pauses.
	pause.allowed = func() -> bool:
		# Something else (the development tools) already has the game paused.
		if get_tree().paused:
			return false
		# A press that is closing a map page is the map's.
		if (area_map != null and area_map.is_open()) or (neighborhood_map != null and neighborhood_map.is_open()):
			return false
		return item_menu == null or (dialogue_box != null and dialogue_box.is_open())
	add_child(pause)
	if item_menu != null:
		item_menu.pause_menu = pause
	# Announces achievements wherever they unlock.
	add_child(AchievementToast.new())
	if OS.is_debug_build():
		var inspector := WorldInspector.new()
		inspector.name = "WorldInspector"
		inspector.level = self
		add_child(inspector)
	if dev_tools_allowed.call():
		# Loaded by path so release builds never touch the menu's code.
		var tools: CanvasLayer = (load("res://src/debug/dev_menu.gd") as GDScript).new() as CanvasLayer
		tools.set(&"level", self)
		add_child(tools)
	_set_up_field_party()
	if DevBuild.enabled() and DevBuild.in_session():
		(load("res://src/dev/dev_party_talk.gd") as GDScript).call(&"apply", self)
	# Before the player is placed: a drive arrives at the car's own spawn.
	if CarStops.stops_in(scene_file_path):
		car_stops = CarStops.new()
		car_stops.name = "CarStops"
		add_child(car_stops)
		car_stops.setup(self)
	if not BusService.stop_in(scene_file_path).is_empty():
		var bus := BusService.new()
		bus.name = "BusService"
		add_child(bus)
		bus.setup(self)
	if DevBuild.enabled() and DevBuild.in_session():
		(load("res://src/dev/transit.gd") as GDScript).call(&"setup", self)
	if is_resuming():
		# Back from a fight: stand where it started.
		GameState.has_return_point = false
		player.global_position = _open_ground(GameState.return_position)
		player.facing = GameState.return_facing
		player.reset_physics_interpolation()
		camera.snap_to_target()
		player.hold_over_input()
	elif GameState.level_path == scene_file_path and not GameState.spawn.is_empty():
		var spawn: SpawnPoint = find_spawn(GameState.spawn)
		if spawn != null:
			place_player(spawn)
			_carry_on_across_seam(spawn)
			if car_stops != null and spawn.id == CarStops.SPAWN:
				car_stops.seat_companion()
		else:
			push_warning("%s has no spawn point %s" % [scene_file_path, GameState.spawn])
	elif not scene_file_path.is_empty():
		GameState.set_location(scene_file_path, &"")
	GameState.seam_crossing = {}
	var place: Neighborhood = Neighborhood.for_level(scene_file_path)
	if place != null:
		GameState.set_flag(place.found_flag())
		_count_visit(place)
		_apply_access(place)
		player.can_run = place.map_id_of(scene_file_path) != ""
		neighborhood_map = NeighborhoodMap.new()
		neighborhood_map.name = "NeighborhoodMap"
		neighborhood_map.setup(self, place)
		add_child(neighborhood_map)
	elif MapAreas.has(scene_file_path):
		area_map = AreaMap.new()
		area_map.name = "AreaMap"
		area_map.setup_area(self)
		add_child(area_map)
	if item_menu != null:
		item_menu.level = self
	if GameState.is_flag_set(CarArrival.PENDING):
		GameState.clear_flag(CarArrival.PENDING)
		var arrival := CarArrival.new()
		arrival.name = "CarArrival"
		get_node(^"World").add_child(arrival)
		arrival.play(self)
	if wears_2002_clothes():
		GameState.ensure_starting_outfits()
	var cue: StringName = music_cue
	# A street with no cue of its own takes its neighborhood's; rooms keep
	# whatever is playing, except the title screen's music (Continue).
	if cue == &"":
		if place != null and place.map_id_of(scene_file_path) != "":
			cue = place.music_cue
		elif _from_title():
			cue = _street_cue(place)
			# Nowhere to take one from: fade the title out all the same.
			if cue == &"" and MusicManager.get_current_key() == MusicManager.config.title_cue:
				MusicManager.stop(MusicManager.config.crossfade)
	MusicManager.play_area(cue)
	_play_after_fight.call_deferred()


## Story attendance (whoever follows here has joined and travels), then the
## actors for it. A development custom cast is left as it was chosen.
func _set_up_field_party() -> void:
	var first: Follower = get_node_or_null(^"World/Alex") as Follower
	var companion: StringName = companion_id()
	if first == null or companion == &"":
		return
	if not GameState.travel.custom:
		GameState.join_party(companion)
		GameState.travel.join(companion)
	var place: Neighborhood = Neighborhood.for_level(scene_file_path)
	player.can_run = place != null and place.map_id_of(scene_file_path) != ""
	field_party = FieldParty.new()
	field_party.name = "FieldParty"
	add_child(field_party)
	field_party.setup(self, first)


## Counts each time the party comes into a neighborhood from another one, in
## [code]hood_<id>_visits[/code]. Its own maps and rooms don't count again.
func _count_visit(place: Neighborhood) -> void:
	if String(GameState.get_flag(&"hood_current", "")) == String(place.id):
		return
	GameState.set_flag(&"hood_current", String(place.id))
	var visits: StringName = place.state_flag("visits")
	GameState.set_flag(visits, int(GameState.get_flag(visits, 0)) + 1)


## The brothers are dressed on arrival in any 2002 level; the 1990 prologue
## says otherwise.
func wears_2002_clothes() -> bool:
	return true


## True when this load puts the player back where they stood (Continue, the
## end of a fight) rather than visiting. Only good until [method Level._ready]
## spends the return point.
func is_resuming() -> bool:
	return GameState.has_return_point and GameState.level_path == scene_file_path


## Is the title screen's music, or its Continue cue, still what's playing?
func _from_title() -> bool:
	var key: StringName = MusicManager.get_current_key()
	return key == MusicManager.config.title_cue or key == MusicManager.config.continue_cue


## The street music this room would have been entered with: its
## neighborhood's, or for the venues outside it, that of the Whitestone street
## the car leaves from. Empty if neither.
func _street_cue(place: Neighborhood) -> StringName:
	if place == null and scene_file_path.begins_with(WhitestoneStreet.VENUES_DIR):
		place = Neighborhood.for_level(WhitestoneStreet.WEST_LEVEL)
	return place.music_cue if place != null else &""


## Whoever follows Sergio through this level is in the party: their HP, SP,
## gear and food can be managed from the item menu before they ever fight.
## Empty where the companion isn't a fighter (the 1990 prologue).
func companion_id() -> StringName:
	return &"alex"


## Tells each shop door what its table entry says: the name on its prompt and
## the story flag it needs, if any.
func _apply_access(hood: Neighborhood) -> void:
	for node: Node in get_tree().get_nodes_in_group(Player.EXIT_GROUP):
		var door: Door = node as Door
		if door == null or not is_ancestor_of(door):
			continue
		var target: Dictionary = hood.place_inside(door.target_level)
		if target.is_empty():
			continue
		if target.get("requires", "") != "":
			door.requires_flag = StringName(String(target["requires"]))
		door.offer_prompt("Enter %s" % target["name"])


## The lines that follow a first win (EncounterData.after_dialogue), once the
## level is up. Does nothing when there are none or this level has no box.
func _play_after_fight() -> void:
	var path: String = GameState.after_fight_dialogue
	if path.is_empty() or dialogue_box == null or dialogue_box.is_open():
		return
	GameState.after_fight_dialogue = ""
	var lines: DialogueScript = DialogueScript.load_file(path)
	if lines != null:
		dialogue_box.play(lines)


func find_spawn(id: StringName) -> SpawnPoint:
	for node: Node in get_tree().get_nodes_in_group(SpawnPoint.GROUP):
		var spawn: SpawnPoint = node as SpawnPoint
		if spawn != null and spawn.id == id and is_ancestor_of(spawn):
			return spawn
	return null


## Walked here along a street: same spot on the curb, same heading, and the
## companion where he was.
func _carry_on_across_seam(spawn: SpawnPoint) -> void:
	if GameState.seam_crossing.is_empty():
		return
	var at: Vector2 = GameState.seam_crossing[&"position"]
	if spawn.facing.x != 0.0:
		at.x = spawn.global_position.x
	else:
		at.y = spawn.global_position.y
	player.global_position = at
	player.facing = GameState.seam_crossing[&"facing"]
	player.reset_physics_interpolation()
	if field_party != null:
		var offsets: Array[Vector2] = []
		for key: StringName in [&"companion", &"companion1", &"companion2"]:
			if GameState.seam_crossing.has(key):
				offsets.append(GameState.seam_crossing[key])
		field_party.place(at, offsets)
	camera.snap_to_target()


## [param at], or the nearest open tile when the map has changed since (an
## old save made where a wall now stands).
func _open_ground(at: Vector2) -> Vector2:
	var walls: TileMapLayer = get_node_or_null(^"World/Buildings") as TileMapLayer
	if walls == null or walls.tile_set == null:
		return at
	# The feet circle's centre, 8 px above the origin.
	var home: Vector2i = walls.local_to_map(at + Vector2(0.0, -8.0))
	if walls.get_cell_source_id(home) == -1:
		return at
	var best: Vector2 = at
	var nearest: float = INF
	for dy: int in range(-8, 9):
		for dx: int in range(-8, 9):
			var cell: Vector2i = home + Vector2i(dx, dy)
			if walls.get_cell_source_id(cell) == -1 and walls.get_used_rect().has_point(cell):
				var spot: Vector2 = walls.map_to_local(cell) + Vector2(0.0, 8.0)
				if spot.distance_to(at) < nearest:
					nearest = spot.distance_to(at)
					best = spot
	return best


func place_player(spawn: SpawnPoint) -> void:
	player.global_position = spawn.global_position
	player.facing = spawn.facing
	player.reset_physics_interpolation()
	camera.snap_to_target()
	player.hold_over_input()
