class_name EncounterTrigger
extends Area2D
## A visible enemy on the map: walk into it to start its
## [EncounterData] fight. Hidden until the encounter's required story flag is
## set, and gone for good once it's won. After a win the player comes back
## to where they stood.
##
## Give it a CollisionShape2D child.

signal triggered(encounter: EncounterData)

## Physics layer 2, the player.
const PLAYER_LAYER_BIT: int = 1 << 1
const FRAMES: SpriteFrames = preload("res://assets/placeholder/characters/player_frames.tres")
const SPRITE_SCRIPT: GDScript = preload("res://src/actors/directional_sprite.gd")
## A temporary slate silhouette for an enemy with no art yet.
const TINT := Color(0.35, 0.4, 0.5)

## Closer than this he squares up; he watches whoever is in sight.
const SQUARE_UP: float = 90.0
const WATCH: float = 320.0

@export var encounter: EncounterData
## How they stand on the street. Empty: the first enemy's battle frames.
@export var field_frames: SpriteFrames

var _started: bool = false
var _sprite: AnimatedSprite2D


func _init() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER_BIT
	monitorable = false


func _ready() -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	var foe: CharacterData = encounter.enemies[0] if encounter != null and not encounter.enemies.is_empty() else null
	var art: SpriteFrames = field_frames
	if art == null and foe != null:
		art = foe.battle_frames
	_sprite.sprite_frames = art if art != null else FRAMES
	_sprite.set_script(SPRITE_SCRIPT)
	var height: int = 48
	if art != null:
		height = art.get_frame_texture(art.get_animation_names()[0], 0).get_height()
	_sprite.offset = Vector2(0, -height / 2.0)
	_sprite.modulate = Color.WHITE if art != null else TINT
	add_child(_sprite)
	_sprite.call(&"show_state", Direction8.SOUTH, false)
	body_entered.connect(_on_body_entered)
	GameState.flag_changed.connect(func(_flag: StringName, _value: Variant) -> void: _refresh())
	_refresh()


func _physics_process(_delta: float) -> void:
	if not visible or _started:
		return
	var level: Level = get_tree().current_scene as Level
	if level == null or level.player == null:
		return
	var toward: Vector2 = level.player.global_position - global_position
	if toward.length() > WATCH:
		return
	_sprite.call(&"show_state", Direction8.EAST if toward.x >= 0.0 else Direction8.WEST, false)
	if toward.length() > SQUARE_UP or not _sprite.call(&"set_pose", &"guard", toward.x < 0.0):
		_sprite.call(&"clear_pose")


## True while it's on the map and can be walked into.
func is_active() -> bool:
	if encounter == null or GameState.is_flag_set(encounter.get_won_flag()):
		return false
	return encounter.requires_flag.is_empty() or GameState.is_flag_set(encounter.requires_flag)


## Starts the fight with [param player], once.
func start(player: Player) -> void:
	if _started or not is_active() or DevBuild.encounters_off:
		return
	var needed: Array[StringName] = PartyGate.missing_for_fight(encounter)
	if not needed.is_empty():
		PartyGate.explain(get_tree(), needed)
		return
	_started = true
	player.lock_controls(&"encounter")
	GameState.start_encounter(encounter, player.global_position, player.facing)
	triggered.emit(encounter)
	get_tree().change_scene_to_file.call_deferred(GameState.COMBAT_SCENE)


func _refresh() -> void:
	visible = is_active()


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		start(body as Player)
