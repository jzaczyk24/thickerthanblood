class_name ItemData
extends Resource
## A consumable: food restores health, drinks restore stamina (James,
## 2026-12-16). One item may do both.
## Authored in data/items/, read-only at runtime.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var restore_health: int = 0
@export var restore_stamina: int = 0
## Brings a knocked-out ally back with this much health (0: can't revive).
## A revive item only works on the fallen.
@export var revive_health: int = 0
## Health it takes away when used, after restoring: energy drinks
## (James, 2026-12-16). Never drops the user below 1 HP.
@export var cost_health: int = 0
## Default shop price, in cents.
@export var price: int = 0
@export var usable_in_combat: bool = true
## Drinks say "drank" rather than "ate" in menus and combat.
@export var is_drink: bool = false
@export var icon: Texture2D
## Field-only spray for the wearer's next encounter. One active per member.
@export var fragrance: PassiveData
## Kept for good: never sold or thrown away (Sergio's secondhand stereo).
@export var keepsake: bool = false
## Needed by a story: never sold or thrown away while carried.
@export var quest_item: bool = false
## Shown instead of using it, which never happens (The Good Towels: "Those
## are for company."). Empty: the item is used as normal.
@export var refuse_use_line: String = ""


## True if using it on [param target] would do anything.
func would_help(target: CharacterState) -> bool:
	if target.is_defeated() or revive_health > 0:
		return target.is_defeated() and revive_health > 0
	if fragrance != null:
		return target.scent == null
	return (restore_health > 0 and not target.is_full_health()) \
		or (restore_stamina > 0 and not target.is_full_stamina())


## Applies the item to [param target]. Returns false and does nothing if it
## wouldn't help, so food isn't wasted at full health.
## "Drank" or "Ate", for messages.
func get_use_verb() -> String:
	if fragrance != null:
		return "Applied"
	return "Drank" if is_drink else "Ate"


## What using it did, such as "HP +30", "SP +10" or "SP +40, HP -15", for
## messages. Takes the change in each, so a loss shows as negative.
static func describe_restored(health: int, stamina: int) -> String:
	var parts := PackedStringArray()
	if health > 0:
		parts.append("HP +%d" % health)
	if stamina > 0:
		parts.append("SP +%d" % stamina)
	if health < 0:
		parts.append("HP %d" % health)
	return ", ".join(parts)


func use_on(target: CharacterState) -> bool:
	if not would_help(target):
		return false
	if fragrance != null:
		target.scent = self
		return true
	if target.is_defeated():
		target.revive(revive_health)
		return true
	if restore_health > 0:
		target.heal(restore_health)
	if restore_stamina > 0:
		target.restore_stamina(restore_stamina)
	if cost_health > 0:
		target.take_damage(mini(cost_health, target.health - 1))
	return true
