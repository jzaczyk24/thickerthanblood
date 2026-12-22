class_name WalkOnEvent
extends Node
## Walks its parent [Npc] over when a conversation reaches
## [code]~ do <event>[/code]: someone who speaks up from across a yard
## comes closer while they talk.

@export var dialogue_box: DialogueBox
@export var event: StringName
## Where they stop, in level coordinates.
@export var to: Vector2
## Which way they face once there, as a [Direction8] index.
@export_range(0, 7) var facing_after: int = Direction8.SOUTH


func _ready() -> void:
	if dialogue_box != null:
		dialogue_box.event_raised.connect(_on_event)


func _on_event(event_name: StringName) -> void:
	if event_name != event:
		return
	var npc: Npc = get_parent() as Npc
	if npc == null:
		return
	await npc.walk_to(to)
	npc.face(facing_after)
