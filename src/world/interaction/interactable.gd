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
## The verb on the contextual prompt ("Talk", "Push"). Empty asks the owner
## (see [method get_prompt_verb]), then falls back to [constant DEFAULT_VERB].
@export var prompt_verb: String = ""

## Shown on the prompt for things that don't say otherwise.
const DEFAULT_VERB: String = "Check"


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


## The verb shown on the [InteractPrompt] while this is targeted. The owner
## can answer with a [code]get_prompt_verb()[/code] method of its own.
func get_prompt_verb() -> String:
	if not prompt_verb.is_empty():
		return prompt_verb
	var owner_node: Node = get_parent()
	if owner_node != null and owner_node.has_method(&"get_prompt_verb"):
		var verb: String = owner_node.call(&"get_prompt_verb")
		if not verb.is_empty():
			return verb
	return DEFAULT_VERB


## Global point the prompt sits just above: the top of whatever the player
## sees. The owner can answer with [code]get_prompt_anchor()[/code];
## otherwise it is the top of this area's first shape.
func get_prompt_anchor() -> Vector2:
	var owner_node: Node = get_parent()
	if owner_node != null and owner_node.has_method(&"get_prompt_anchor"):
		return owner_node.call(&"get_prompt_anchor")
	for child: Node in get_children():
		var shape_node: CollisionShape2D = child as CollisionShape2D
		if shape_node != null and shape_node.shape != null:
			var rect: Rect2 = shape_node.shape.get_rect()
			return shape_node.global_position + Vector2(0.0, rect.position.y)
	return global_position
