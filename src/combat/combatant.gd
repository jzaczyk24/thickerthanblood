class_name Combatant
extends RefCounted
## One fighter in a [Battle]: a [CharacterState] plus which side it's on and
## everything that only lasts for this fight (statuses, guard, stagger,
## cover). The party's states are the real ones, so health carries over.

enum Side { PLAYER, ENEMY }

var state: CharacterState
var side: Side
## Party slot or enemy index, for stable ordering and display.
var slot: int = 0

## Active statuses, oldest first.
var statuses: Array[StatusEffect] = []
## Guarding: incoming damage halved until this fighter's next turn.
var guarding: bool = false
## Guard broken: the next hit lands harder, then this clears.
var exposed: bool = false
## Staggered: delayed once, and open to finishers until its next action.
var staggered: bool = false
## Just lost an action to a stun: can't be stunned again for one action.
var stun_immune: bool = false
## Who this fighter is covering (intercepting for), until its next turn.
var covering: Combatant = null


## [param on_side] is a [enum Side]; typed int because Godot 4.8 rejects
## Combatant.Side passed to this class's own constructor.
func _init(character: CharacterState, on_side: int, index: int = 0) -> void:
	state = character
	side = on_side as Side
	slot = index


func get_display_name() -> String:
	return state.data.display_name


func is_party() -> bool:
	return side == Side.PLAYER


func is_enemy_of(other: Combatant) -> bool:
	return side != other.side


## Effective value of a [StatBlock] field after statuses, at least 0.
func get_stat(field: StringName) -> int:
	var base: int = state.get_stats().get(field)
	var percent: int = 0
	for effect: StatusEffect in statuses:
		percent += effect.data.get_percent(field)
	return maxi(base + base * percent / 100, 0)


## Effective SPD, which the turn queue reads.
func get_speed() -> int:
	return get_stat(&"speed")


## Skills this fighter can choose from: its list, or the single legacy
## [member CharacterData.special].
func get_skills() -> Array[AbilityData]:
	var skills: Array[AbilityData] = []
	skills.append_array(state.data.skills)
	if skills.is_empty() and state.data.special != null:
		skills.append(state.data.special)
	return skills


func get_special() -> AbilityData:
	return state.data.special


func can_use_special() -> bool:
	return can_afford(get_special())


func can_afford(ability: AbilityData) -> bool:
	return ability != null and state.can_spend_stamina(ability.stamina_cost)


func is_out() -> bool:
	return state.is_defeated()


func is_stunned() -> bool:
	return statuses.any(func(e: StatusEffect) -> bool: return e.data.stun)


func has_status(id: StringName) -> bool:
	return statuses.any(func(e: StatusEffect) -> bool: return e.data.id == id)


## Puts on [param status], or refreshes it if already there. Returns false
## if a stun bounced off stun immunity.
func add_status(status: StatusData, from: Combatant) -> bool:
	if status.stun and stun_immune:
		return false
	for effect: StatusEffect in statuses:
		if effect.data.id == status.id:
			effect.turns_left = status.duration
			effect.source = from
			return true
	statuses.append(StatusEffect.new(status, from))
	return true


## Removes harmful (or, with [param harmful] false, beneficial) statuses.
## Returns how many went.
func clear_statuses(harmful: bool) -> int:
	var before: int = statuses.size()
	statuses = statuses.filter(func(e: StatusEffect) -> bool: return e.data.harmful != harmful)
	return before - statuses.size()


## End of this fighter's turn: every status ticks down; spent ones go.
func tick_statuses() -> void:
	for effect: StatusEffect in statuses:
		effect.turns_left -= 1
	statuses = statuses.filter(func(e: StatusEffect) -> bool: return e.turns_left > 0)


## Knocked out: everything that only lasts while standing goes.
func clear_for_knockout() -> void:
	statuses.clear()
	guarding = false
	exposed = false
	staggered = false
	covering = null
