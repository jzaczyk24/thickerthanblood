class_name WalkOnEvent
extends Node
## Walks its parent [Npc] over when a conversation reaches
## [code]~ do <event>[/code]: someone who speaks up from across a yard
## comes closer while they talk.

@export var dialogue_box: DialogueBox
@export var event: StringName
## Corners on the way, in level coordinates, before [member to].
@export var via: PackedVector2Array
## Where they stop, in level coordinates.
@export var to: Vector2
## Which way they face once there, as a [Direction8] index.
@export_range(0, 7) var facing_after: int = Direction8.SOUTH


func _ready() -> void:
	# They came over once: they are still there after leaving and coming back,
	# or loading a save.
	var npc: Npc = get_parent() as Npc
	if npc != null and GameState.is_flag_set(moved_flag()):
		_stand.call_deferred()
	if dialogue_box != null:
		dialogue_box.event_raised.connect(_on_event)


func moved_flag() -> StringName:
	return StringName("moved_" + String(event))


func _stand() -> void:
	var npc: Npc = get_parent() as Npc
	npc.global_position = to
	npc.face(facing_after)


func _on_event(event_name: StringName) -> void:
	if event_name != event:
		return
	var npc: Npc = get_parent() as Npc
	if npc == null:
		return
	GameState.set_flag(moved_flag())
	for corner: Vector2 in via:
		await npc.walk_to(corner)
	await npc.walk_to(to)
	npc.face(facing_after)
