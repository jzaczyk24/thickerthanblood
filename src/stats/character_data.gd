class_name CharacterData
extends Resource
## Who a character is: authored, read-only at runtime. Mutable values
## (current health and stamina) live in [CharacterState]. Enemies use it too.

@export var id: StringName = &""
@export var display_name: String = ""
@export var base_stats: StatBlock = StatBlock.new()
## The one special ability this character can use in combat, if any.
@export var special: AbilityData
## Enemies only: chance, 0 to 1, of using [member special] on a turn when
## there's enough stamina for it.
@export_range(0.0, 1.0) var special_chance: float = 0.0
