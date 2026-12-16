class_name Combatant
extends RefCounted
## One side's fighter in a [Battle]: a [CharacterState] plus which side
## it's on. The player's state is GameState.player, so health carries over.

enum Side { PLAYER, ENEMY }

var state: CharacterState
var side: Side


## [param on_side] is a [enum Side]; typed int because Godot 4.8 rejects
## Combatant.Side passed to this class's own constructor.
func _init(character: CharacterState, on_side: int) -> void:
	state = character
	side = on_side as Side


func get_display_name() -> String:
	return state.data.display_name


func get_speed() -> int:
	return state.get_stats().speed


func get_special() -> AbilityData:
	return state.data.special


func can_use_special() -> bool:
	var special: AbilityData = get_special()
	return special != null and state.can_spend_stamina(special.stamina_cost)


func is_out() -> bool:
	return state.is_defeated()
