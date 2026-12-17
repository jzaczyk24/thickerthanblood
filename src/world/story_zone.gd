class_name StoryZone
extends Area2D
## A walk-in trigger for a story beat: reports the player stepping in.
## Give it a CollisionShape2D child. The scene's director listens to
## [signal entered] and turns zones on and off as the story moves.

signal entered(player: Player)

## Physics layer 2, the player.
const PLAYER_LAYER_BIT: int = 1 << 1

## While false, stepping in does nothing.
@export var enabled: bool = true:
	set(value):
		enabled = value
		if enabled and is_inside_tree():
			_check_inside.call_deferred()


func _init() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER_BIT
	monitorable = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## True if the player is standing in the zone now.
func has_player() -> bool:
	for body: Node2D in get_overlapping_bodies():
		if body is Player:
			return true
	return false


## A zone switched on while the player is already inside fires right away,
## so a beat can never be skipped by standing still.
func _check_inside() -> void:
	if not enabled or not is_inside_tree():
		return
	for body: Node2D in get_overlapping_bodies():
		if body is Player:
			entered.emit(body)
			return


func _on_body_entered(body: Node2D) -> void:
	if enabled and body is Player:
		entered.emit(body)
