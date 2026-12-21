class_name RewardData
extends Resource
## One relationship or training reward (ADR 0017). Earned once, recorded as
## the flag "reward_" + id. Flags and items are handed out when earned;
## everything else is read from the earned set when a fight starts
## ([method Progression.prepare_kit]), so nothing is applied twice.

@export var id: StringName = &""
@export var title: String = ""
@export_multiline var description: String = ""
## Bond rank that earns it (training rewards: 0, earned on completion).
@export var rank: int = 1
## &"duo" (unlock [member ability] as a pair attack), &"teach" (Sergio learns
## [member ability]), &"contact" (Alex's network gains [member contact_id]),
## &"contact_power" ([member amount] percent stronger calls), &"kit" (add
## [member amount] to [member field] on [member character]'s kit data),
## &"style_rank" (Sergio's style [member index] up by [member amount]),
## &"flag" (set [member field] as a story flag), &"item" (receive
## [member item] once), &"wholesale_discount" ([member amount] percent off at
## shops), &"wholesale_item" ([member item] stocked by equipment shops).
@export var kind: StringName = &""
## Character id the reward is for (&"player", &"alex", &"darius", &"tina").
@export var character: StringName = &""
@export var field: StringName = &""
@export var amount: int = 0
@export var index: int = 0
@export var ability: AbilityData
@export var item: ItemData
@export var contact_id: StringName = &""


## The flag that records it.
func get_flag() -> StringName:
	return StringName("reward_" + String(id))
