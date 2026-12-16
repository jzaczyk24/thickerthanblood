class_name CharacterData
extends Resource
## Who a character is: authored, read-only at runtime. Mutable values
## (current health and stamina) live in [CharacterState].

@export var id: StringName = &""
@export var display_name: String = ""
@export var base_stats: StatBlock = StatBlock.new()
