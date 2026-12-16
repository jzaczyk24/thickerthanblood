class_name EncounterTrigger
extends Area2D
## A visible placeholder enemy on the map: walk into it to start its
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
const TINT := Color(1, 0.55, 0.55)

@export var encounter: EncounterData

var _started: bool = false
var _sprite: AnimatedSprite2D


func _init() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER_BIT
	monitorable = false


func _ready() -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	_sprite.sprite_frames = FRAMES
	_sprite.set_script(SPRITE_SCRIPT)
	_sprite.offset = Vector2(0, -24)
	_sprite.modulate = TINT
	add_child(_sprite)
	_sprite.call(&"show_state", Direction8.SOUTH, false)
	body_entered.connect(_on_body_entered)
	GameState.flag_changed.connect(func(_flag: StringName, _value: Variant) -> void: _refresh())
	_refresh()


## True while it's on the map and can be walked into.
func is_active() -> bool:
	if encounter == null or GameState.is_flag_set(encounter.get_won_flag()):
		return false
	return encounter.requires_flag.is_empty() or GameState.is_flag_set(encounter.requires_flag)


## Starts the fight with [param player], once.
func start(player: Player) -> void:
	if _started or not is_active():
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
