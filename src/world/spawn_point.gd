class_name SpawnPoint
extends Marker2D
## A named place where the player appears when entering a level, such as the
## inside of a door. [Level] looks it up by [member id].

const GROUP: StringName = &"spawn_points"

## Unique within its level. Doors name it as their target_spawn.
@export var id: StringName = &""
## Which way the player faces on arrival.
@export var facing: Vector2 = Vector2.DOWN


func _init() -> void:
	add_to_group(GROUP)
