class_name ItemData
extends Resource
## A consumable: food and drink that restore health and/or stamina.
## Authored in data/items/, read-only at runtime.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var restore_health: int = 0
@export var restore_stamina: int = 0
## Default shop price, in cents.
@export var price: int = 0
@export var usable_in_combat: bool = true
@export var icon: Texture2D


## True if using it on [param target] would do anything.
func would_help(target: CharacterState) -> bool:
	if target.is_defeated():
		return false
	return (restore_health > 0 and not target.is_full_health()) \
		or (restore_stamina > 0 and not target.is_full_stamina())


## Applies the item to [param target]. Returns false and does nothing if it
## wouldn't help, so food isn't wasted at full health.
func use_on(target: CharacterState) -> bool:
	if not would_help(target):
		return false
	if restore_health > 0:
		target.heal(restore_health)
	if restore_stamina > 0:
		target.restore_stamina(restore_stamina)
	return true
