class_name FlagLook
extends Node
## Dresses its parent [Npc] differently while a story flag holds a value (the
## tenant without his cane while Alex has it). Follows the flag live, so a
## loaded save shows the right look too.

@export var flag: StringName = &""
## The flag, as text, that switches to [member look].
@export var value: String = ""
@export var look: SpriteFrames


func _ready() -> void:
	GameState.flag_changed.connect(_on_flag_changed)
	apply.call_deferred()


func apply() -> void:
	var npc := get_parent() as Npc
	if npc == null or npc.frames == null:
		return
	var sprite := npc.get_node(^"%Sprite") as DirectionalSprite
	sprite.sprite_frames = look if str(GameState.get_flag(flag)) == value else npc.frames
	sprite.show_state(npc.facing, false)


func _on_flag_changed(changed: StringName, _new_value: Variant) -> void:
	if changed == flag:
		apply()
