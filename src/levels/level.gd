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

@onready var player: Player = %Player
@onready var camera: GameCamera = %GameCamera
## Shared by everyone in the level who talks (NPCs, shops).
@onready var dialogue_box: DialogueBox = get_node_or_null(^"%DialogueBox")
@onready var shop_menu: ShopMenu = get_node_or_null(^"%ShopMenu")
@onready var item_menu: ItemMenu = get_node_or_null(^"%ItemMenu")
## The contextual interact prompt. Made here, not saved in level scenes, so
## every level (built by tools or by hand) gets the same one.
var interact_prompt: InteractPrompt


func _ready() -> void:
	interact_prompt = InteractPrompt.new()
	interact_prompt.name = "InteractPrompt"
	interact_prompt.player = player
	add_child(interact_prompt)
	# Announces achievements wherever they unlock.
	add_child(AchievementToast.new())
	if GameState.level_path == scene_file_path and GameState.has_return_point:
		# Back from a fight: stand where it started.
		GameState.has_return_point = false
		player.global_position = GameState.return_position
		player.facing = GameState.return_facing
		player.reset_physics_interpolation()
		camera.snap_to_target()
		player.hold_over_input()
	elif GameState.level_path == scene_file_path and not GameState.spawn.is_empty():
		var spawn: SpawnPoint = find_spawn(GameState.spawn)
		if spawn != null:
			place_player(spawn)
		else:
			push_warning("%s has no spawn point %s" % [scene_file_path, GameState.spawn])
	elif not scene_file_path.is_empty():
		GameState.set_location(scene_file_path, &"")
	if GameState.is_flag_set(CarArrival.PENDING):
		GameState.clear_flag(CarArrival.PENDING)
		var arrival := CarArrival.new()
		arrival.name = "CarArrival"
		get_node(^"World").add_child(arrival)
		arrival.play(self)
	MusicManager.play_area(music_cue)
	_play_after_fight.call_deferred()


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


func place_player(spawn: SpawnPoint) -> void:
	player.global_position = spawn.global_position
	player.facing = spawn.facing
	player.reset_physics_interpolation()
	camera.snap_to_target()
	player.hold_over_input()
