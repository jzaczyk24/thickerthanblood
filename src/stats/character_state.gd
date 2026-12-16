class_name CharacterState
extends RefCounted
## A character's current condition: health and stamina within the limits of
## their stats. Pure logic, no scene, so combat and menus share it.

signal health_changed(current: int, maximum: int)
signal stamina_changed(current: int, maximum: int)
signal defeated

var data: CharacterData
var health: int
var stamina: int


## Starts at full health and stamina.
func _init(character: CharacterData) -> void:
	data = character
	health = get_max_health()
	stamina = get_max_stamina()


## Final stats. Equipment modifiers join here in task 12.
func get_stats() -> StatBlock:
	return data.base_stats


func get_max_health() -> int:
	return get_stats().max_health


func get_max_stamina() -> int:
	return get_stats().max_stamina


func is_defeated() -> bool:
	return health <= 0


func is_full_health() -> bool:
	return health >= get_max_health()


func is_full_stamina() -> bool:
	return stamina >= get_max_stamina()


## Removes up to [param amount] health. Returns the amount actually lost.
func take_damage(amount: int) -> int:
	assert(amount >= 0, "use heal to add health")
	var before: int = health
	health = maxi(health - amount, 0)
	if health != before:
		health_changed.emit(health, get_max_health())
		if health == 0:
			defeated.emit()
	return before - health


## Adds up to [param amount] health, never past the maximum and never to a
## defeated character. Returns the amount actually restored.
func heal(amount: int) -> int:
	assert(amount >= 0, "use take_damage to remove health")
	if is_defeated():
		return 0
	var before: int = health
	health = mini(health + amount, get_max_health())
	if health != before:
		health_changed.emit(health, get_max_health())
	return health - before


func can_spend_stamina(amount: int) -> bool:
	return amount <= stamina


## Spends [param amount] stamina if there's enough; otherwise changes nothing.
func spend_stamina(amount: int) -> bool:
	assert(amount >= 0, "cost can't be negative")
	if not can_spend_stamina(amount):
		return false
	stamina -= amount
	if amount > 0:
		stamina_changed.emit(stamina, get_max_stamina())
	return true


## Adds up to [param amount] stamina, never past the maximum. Returns the
## amount actually restored.
func restore_stamina(amount: int) -> int:
	assert(amount >= 0, "use spend_stamina to remove stamina")
	var before: int = stamina
	stamina = mini(stamina + amount, get_max_stamina())
	if stamina != before:
		stamina_changed.emit(stamina, get_max_stamina())
	return stamina - before
