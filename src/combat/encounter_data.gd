class_name EncounterData
extends Resource
## A fight that can start from exploration: who you fight and what you get
## for winning. Authored in data/encounters/, read-only at runtime.

@export var id: StringName = &""
@export var enemies: Array[CharacterData] = []
## Paid once, on the first win, in cents.
@export var reward_money: int = 0
## Given once, on the first win.
@export var reward_items: Array[ItemData] = []
## The trigger only appears once this story flag is set; empty for always.
@export var requires_flag: StringName = &""


## Story flag set when it's won, so it isn't fought or paid twice.
func get_won_flag() -> StringName:
	return StringName("encounter_%s_won" % id)
