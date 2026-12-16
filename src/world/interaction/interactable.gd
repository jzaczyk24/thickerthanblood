class_name Interactable
extends Area2D
## Something the player can face and interact with: a door, an NPC, a sign.
##
## Lives on physics layer 4 ("interactable"). The player's facing probe finds
## it and calls [method interact]; whatever owns it listens to [signal interacted]
## and decides what happens. Give it a CollisionShape2D child for its reach.

## Emitted once per successful interaction. [param by] is usually the player.
signal interacted(by: Node2D)

## Physics layer 4 as a bit mask.
const LAYER_BIT: int = 1 << 3

## When false the probe still finds it, but nothing happens.
@export var enabled: bool = true


func _init() -> void:
	collision_layer = LAYER_BIT
	collision_mask = 0
	monitoring = false
	monitorable = true


## Returns true if the interaction happened.
func interact(by: Node2D) -> bool:
	if not enabled:
		return false
	interacted.emit(by)
	return true
