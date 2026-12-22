class_name Door
extends Area2D
## Walk into it to go to another level, FFVI-style: no button press needed.
##
## Records the destination in [code]GameState[/code] and changes scene; the
## destination [Level] then places the player at [member target_spawn].
## Give it a CollisionShape2D child; keep spawn points outside the shape so
## arriving players don't bounce straight back.

signal used(target_level: String, target_spawn: StringName)

## Physics layer 2, the player.
const PLAYER_LAYER_BIT: int = 1 << 1

@export_file("*.tscn") var target_level: String = ""
@export var target_spawn: StringName = &""

var _used: bool = false


func _init() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER_BIT
	monitorable = false


func _ready() -> void:
	add_to_group(Player.EXIT_GROUP)
	body_entered.connect(_on_body_entered)


## Sends the player through. Runs once per door instance.
func use() -> void:
	if _used or target_level.is_empty():
		return
	_used = true
	GameState.set_location(target_level, target_spawn)
	used.emit(target_level, target_spawn)
	get_tree().change_scene_to_file.call_deferred(target_level)


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_before_use(body as Player)
		use()


## For doors that carry something over with the player ([StreetSeam]).
func _before_use(_player: Player) -> void:
	pass
