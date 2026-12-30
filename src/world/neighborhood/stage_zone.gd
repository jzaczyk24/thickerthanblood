class_name StageZone
extends Area2D
## Discovery by walking there (ADR 0043): while [member quest_id] is at
## [member at_stage], the player stepping in sets [member once_flag], plays
## [member sound], sets [member set_flags] and can move the story on. Once.
## Give it a CollisionShape2D child.

signal reached

## Physics layer 2, the player.
const PLAYER_LAYER_BIT: int = 1 << 1

@export var quest_id: StringName = &""
## The stage it listens at; 0 means before the story has started.
@export var at_stage: int = 0
## Set the first time, so it never fires again.
@export var once_flag: StringName = &""
@export var sound: StringName = &""
@export var set_flags: Array[StringName] = []
## The stage to move to; 0 leaves the story where it is.
@export var advance_to: int = 0


func _init() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER_BIT
	monitorable = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func is_armed() -> bool:
	return Quests.stage(quest_id) == at_stage and not Quests.is_done(quest_id) \
			and Quests.is_available(quest_id) \
			and (once_flag == &"" or not GameState.is_flag_set(once_flag))


## Fires if armed. True if it did.
func reach() -> bool:
	if not is_armed() or not PartyGate.missing([&"player"]).is_empty():
		return false
	if once_flag != &"":
		GameState.set_flag(once_flag)
	for flag: StringName in set_flags:
		GameState.set_flag(flag)
	if sound != &"" and is_inside_tree():
		Sfx.play(get_tree(), sound)
	if advance_to > 0:
		Quests.advance(quest_id, advance_to)
	reached.emit()
	return true


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		reach()
