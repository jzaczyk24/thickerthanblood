class_name Combatant
extends RefCounted
## One fighter in a [Battle]: a [CharacterState] plus which side it's on and
## everything that only lasts for this fight (statuses, guard, stagger,
## cover, its kit's meters). The party's states are the real ones, so health
## carries over.

enum Side { PLAYER, ENEMY }

var state: CharacterState
var side: Side
## Party slot or enemy index, for stable ordering and display.
var slot: int = 0
## "A", "B"... among enemies who share a name, "" otherwise. [Battle] sets it.
var letter: String = ""
## This fight's copy of the character's kit (styles, Influence, Heat,
## Triage), or null. [Battle] creates it when the fight starts.
var kit: CombatKit
## Equipment passives for this fight ([GearKit]), or null when nothing worn
## has one. [Battle] creates it when the fight starts.
var gear: GearKit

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
## Read the Room has revealed this enemy's weaknesses and next move.
var revealed: bool = false
## Left the fight without being knocked out: towed, surrendered.
var departed: bool = false
## Who this fighter is dueling (Take It Outside), while the duel lasts.
var duel_partner: Combatant = null
## A boss's next single-target attack goes here (Take It Outside on a boss).
var forced_target: Combatant = null
## An enemy's next move once revealed: {"ability": AbilityData or null,
## "target": Combatant}. Empty until Read the Room.
var plan: Dictionary = {}
## Turns this fighter has finished in this fight.
var turns_taken: int = 0
## This turn is a bonus action (it can't grant another).
var on_bonus_turn: bool = false
## Granted a bonus action, taken right after this turn ends.
var bonus_pending: bool = false
## The next turn starts as a bonus action.
var next_is_bonus: bool = false
## Loses its next turn (Double or Nothing).
var skip_next: bool = false
## Five Finger Discount already lifted this fighter's item.
var stolen_from: bool = false
## Put It on My Tab: this fighter's next ordinary damaging action against
## [member tab_target] is a guaranteed critical; [member tab_from] is Darius.
var tab_target: Combatant = null
var tab_from: Combatant = null
## Firearms (ADR 0015): what's in this fighter's hand (&"" holstered,
## &"handgun", &"taser"), tracked separately for everyone.
var in_hand: StringName = &""
## Disarmed of a handgun this fight: it never comes back.
var gun_lost: bool = false
## An enemy handgun was readied when the party had made this many
## decisions; it can fire only after one more ([member Battle.party_decisions]).
var readied_at: int = -1
## Enemies' rounds for this fight (the party's live in [member CharacterState.loaded_rounds]).
var enemy_rounds: int = 0
## The player has seen this enemy's handgun (drawn once).
var gun_revealed: bool = false
## Taser incapacitation: target turns still lost.
var incapacitated_turns: int = 0
## Cuando Lleguemos a Casa: turns left (counting this fighter's own) before
## the Dread hit lands; 0 for none.
var dread_turns: int = 0
var dread_by: Combatant = null
var dread_power: int = 0
## Who this enemy last attacked (The Shop Steward reads it).
var last_target: Combatant = null
## This fighter's Guard covers [member covering] (The Walking Stick, Night
## Shift); [member guard_contact] is the phonebook row Alex named.
var guard_cover: bool = false
var guard_contact: int = -1
## Skills learned from the crew (ADR 0017), added for this fight.
var extra_skills: Array[AbilityData] = []
## Enemy intelligence (ADR 0016): ability id -> own turns left on cooldown.
var cooldowns: Dictionary[StringName, int] = {}
## A telegraphed move: {"ability": AbilityData, "target": Combatant or
## null, "at": the party decision count when it was announced}. It lands
## once the party has made another decision.
var commitment: Dictionary = {}
## Showing a willingness to quit (the target panel says so).
var wavering: bool = false
## Fallen allies this fighter has taken personally.
var rage: int = 0
## How it left the fight: &"surrender", &"flee", &"retreat" or &"".
var left_how: StringName = &""


## [param on_side] is a [enum Side]; typed int because Godot 4.8 rejects
## Combatant.Side passed to this class's own constructor.
func _init(character: CharacterState, on_side: int, index: int = 0) -> void:
	state = character
	side = on_side as Side
	slot = index


## The name in logs, notes and menus: namesakes are told apart by letter.
func get_display_name() -> String:
	return state.data.display_name if letter.is_empty() else "%s %s" % [state.data.display_name, letter]


func is_party() -> bool:
	return side == Side.PLAYER


func is_enemy_of(other: Combatant) -> bool:
	return side != other.side


func is_boss() -> bool:
	return state.data.is_boss


## A [StatBlock] field before statuses and kit bonuses: permanent
## stats (level growth included) plus equipment, unless equipment is disabled.
func base_stat(field: StringName) -> int:
	var stats: StatBlock = state.get_base_stats() if is_equipment_disabled() else state.get_stats()
	return stats.get(field)


## Effective value of a [StatBlock] field after statuses and kit bonuses, at
## least 0.
func get_stat(field: StringName) -> int:
	var base: int = base_stat(field)
	var percent: int = 0
	for effect: StatusEffect in statuses:
		percent += effect.data.get_percent(field)
	if kit != null:
		percent += kit.stat_percent(field)
	return maxi(base + base * percent / 100, 0)


## Percentage points from statuses and the kit: &"crit", &"evasion" or
## &"counter".
func get_points(kind: StringName) -> int:
	var total: int = 0
	for effect: StatusEffect in statuses:
		match kind:
			&"crit":
				total += effect.data.crit_points
			&"evasion":
				total += effect.data.evasion_points
			&"counter":
				total += effect.data.counter_points
			&"accuracy":
				total += effect.data.accuracy_points
	total += int(state.data.innate_points.get(kind, 0)) if state != null and state.data != null else 0
	if kit != null:
		total += kit.points(kind)
	if gear != null:
		total += gear.points(kind)
	return total


## The strongest worn passive with [param effect], or null (none while
## equipment is disabled).
func passive(effect: StringName) -> PassiveData:
	return null if is_equipment_disabled() else state.get_passive(effect)


## [member PassiveData.amount] of [method passive], or 0.
func passive_amount(effect: StringName) -> int:
	var found: PassiveData = passive(effect)
	return found.amount if found != null else 0


## Fighting unarmed (empty weapon slot, The Golden Gloves, or equipment
## disabled).
func is_unarmed() -> bool:
	return is_equipment_disabled() or state.is_unarmed()


## Shrugs off stagger and turn delay (Local 912 Work Boots).
func resists_displacement() -> bool:
	return passive(&"steady_footing") != null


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
	for learned: AbilityData in extra_skills:
		if not skills.has(learned):
			skills.append(learned)
	if not is_equipment_disabled():
		for extra: AbilityData in state.get_weapon_skills():
			if not skills.has(extra):
				skills.append(extra)
	return skills


func get_special() -> AbilityData:
	return state.data.special


func can_use_special() -> bool:
	return can_afford(get_special())


## SP [param ability] costs this fighter (Long Shift makes Tina's cheaper).
func cost_of(ability: AbilityData) -> int:
	var percent: int = kit.cost_percent(ability) if kit != null else 100
	return ability.stamina_cost * percent / 100


func can_afford(ability: AbilityData) -> bool:
	return ability != null and state.can_spend_stamina(cost_of(ability))


## Turns before [param ability] is ready again (enemy cooldowns).
func cooldown_left(ability: AbilityData) -> int:
	return cooldowns.get(ability.id, 0) if ability != null else 0


func has_trait(id: StringName) -> bool:
	return state.data.traits.has(id)


func is_out() -> bool:
	return departed or state.is_defeated()


## A harmful status that ticks damage (bleeding).
func is_bleeding() -> bool:
	return statuses.any(func(e: StatusEffect) -> bool: return e.data.harmful and e.data.tick_percent > 0)


func is_stunned() -> bool:
	return statuses.any(func(e: StatusEffect) -> bool: return e.data.stun)


func is_sealed() -> bool:
	return statuses.any(func(e: StatusEffect) -> bool: return e.data.seal)


func is_taunting() -> bool:
	return statuses.any(func(e: StatusEffect) -> bool: return e.data.taunt)


func is_equipment_disabled() -> bool:
	return statuses.any(func(e: StatusEffect) -> bool: return e.data.disable_equipment)


## In a duel whose partner is still standing.
func is_dueling() -> bool:
	return duel_partner != null and not duel_partner.is_out() \
			and statuses.any(func(e: StatusEffect) -> bool: return e.data.duel)


func has_status(id: StringName) -> bool:
	return statuses.any(func(e: StatusEffect) -> bool: return e.data.id == id)


func get_status(id: StringName) -> StatusEffect:
	for effect: StatusEffect in statuses:
		if effect.data.id == id:
			return effect
	return null


## The first status with [member StatusData.auto_dodge] or
## [member StatusData.survive_fatal] set, as [param flag] names, or null.
func find_status(flag: StringName) -> StatusEffect:
	for effect: StatusEffect in statuses:
		if effect.data.get(flag):
			return effect
	return null


## Why [param status] wouldn't land on this fighter, or "" if it would:
## stun immunity, a boss shrugging off a seal, or an immunity status.
func why_immune(status: StatusData) -> String:
	if status.stun and stun_immune:
		return "stun immune"
	if status.seal and is_boss():
		return "boss"
	for effect: StatusEffect in statuses:
		for tag: StringName in status.tags:
			if effect.data.immune_tags.has(tag):
				return effect.data.display_name
	if not is_equipment_disabled():
		var gear_tags: Array[StringName] = state.get_immune_tags()
		for tag: StringName in status.tags:
			if gear_tags.has(tag):
				for passive: PassiveData in state.get_passives():
					if passive.effect == &"immune" and passive.tags.has(tag):
						return passive.display_name
	return ""


## Puts on [param status], or refreshes it if already there. Returns false
## if it bounced off (see [method why_immune]). A status granting
## immunities also clears what it's immune to.
func add_status(status: StatusData, from: Combatant) -> bool:
	if why_immune(status) != "":
		return false
	# A disarm takes a readied handgun for good (never returned).
	if status.tags.has(&"disarm") and in_hand == &"handgun":
		in_hand = &""
		gun_lost = true
	if not status.immune_tags.is_empty():
		statuses = statuses.filter(func(e: StatusEffect) -> bool:
				return not e.data.tags.any(func(t: StringName) -> bool: return status.immune_tags.has(t)))
	for effect: StatusEffect in statuses:
		if effect.data.id == status.id:
			effect.turns_left = status.enemy_actions if status.enemy_actions > 0 else status.duration
			effect.source = from
			return true
	statuses.append(StatusEffect.new(status, from))
	return true


## Moves [param effect] onto this fighter with the turns it had left
## (Hostile Takeover).
func take_status(effect: StatusEffect, from: Combatant) -> void:
	statuses = statuses.filter(func(e: StatusEffect) -> bool: return e.data.id != effect.data.id)
	var copy := StatusEffect.new(effect.data, from)
	copy.turns_left = effect.turns_left
	statuses.append(copy)


func remove_status(effect: StatusEffect) -> void:
	statuses.erase(effect)


## Beneficial statuses, oldest first (what Hostile Takeover can take).
func get_buffs() -> Array[StatusEffect]:
	return statuses.filter(func(e: StatusEffect) -> bool: return not e.data.harmful)


## Removes harmful (or, with [param harmful] false, beneficial) statuses.
## Returns how many went.
func clear_statuses(harmful: bool) -> int:
	var before: int = statuses.size()
	statuses = statuses.filter(func(e: StatusEffect) -> bool: return e.data.harmful != harmful)
	return before - statuses.size()


## Removes the newest harmful status. Returns how many went (0 or 1).
func clear_one_harmful() -> int:
	for i: int in range(statuses.size() - 1, -1, -1):
		if statuses[i].data.harmful:
			statuses.remove_at(i)
			return 1
	return 0


## End of this fighter's turn: every turn-counted status ticks down; spent
## ones go. Statuses counted in enemy actions or beats wait for those.
func tick_statuses() -> void:
	for effect: StatusEffect in statuses:
		if effect.data.enemy_actions == 0 and not effect.data.permanent and not effect.data.runs_on_time():
			effect.turns_left -= 1
	_drop_spent()


## A beat of the ATB clock passed: statuses that run on time tick down
## (ADR 0037).
func tick_time_statuses() -> void:
	var any: bool = false
	for effect: StatusEffect in statuses:
		if effect.data.runs_on_time():
			effect.turns_left -= 1
			any = true
	if any:
		_drop_spent()


## How fast this fighter's ATB gauge fills: SPD, then kit modifiers such as
## Running on Fumes (ADR 0037).
func get_atb_rate() -> float:
	var percent: int = kit.atb_rate_percent() if kit != null else 0
	return float(get_speed()) * (100 + percent) / 100.0


## Percent change to the work this fighter refills after acting, from
## statuses (His Father's Son), at least -50.
func recovery_percent() -> int:
	var total: int = 0
	for effect: StatusEffect in statuses:
		total += effect.data.recovery_percent
	return maxi(total, -50)


## An enemy just acted: statuses counted in enemy actions tick down.
func tick_enemy_action_statuses() -> void:
	for effect: StatusEffect in statuses:
		if effect.data.enemy_actions > 0:
			effect.turns_left -= 1
	_drop_spent()


func _drop_spent() -> void:
	statuses = statuses.filter(func(e: StatusEffect) -> bool: return e.turns_left > 0)
	if duel_partner != null and not statuses.any(func(e: StatusEffect) -> bool: return e.data.duel):
		duel_partner = null


## Knocked out: everything that only lasts while standing goes.
func clear_for_knockout() -> void:
	statuses.clear()
	in_hand = &""
	readied_at = -1
	incapacitated_turns = 0
	guarding = false
	exposed = false
	staggered = false
	covering = null
	duel_partner = null
	forced_target = null
	plan = {}
	bonus_pending = false
	next_is_bonus = false
	skip_next = false
	tab_target = null
	tab_from = null
	dread_turns = 0
	dread_by = null
	guard_cover = false
	commitment = {}


## Carries a handgun that's still holstered and wasn't taken this fight.
func has_holstered_handgun() -> bool:
	if gun_lost or in_hand == &"handgun":
		return false
	return state.get_handgun() != null if is_party() else state.data.carries_handgun


## Has a handgun at all this fight (holstered or drawn, not taken).
func carries_handgun() -> bool:
	return not gun_lost and (state.get_handgun() != null if is_party() else state.data.carries_handgun)


## Rounds ready to fire.
func get_rounds() -> int:
	return state.loaded_rounds if is_party() else enemy_rounds


func spend_round() -> void:
	if is_party():
		state.loaded_rounds = maxi(state.loaded_rounds - 1, 0)
	else:
		enemy_rounds = maxi(enemy_rounds - 1, 0)


## Lost turns to an incapacitation (a stun or the Taser).
func is_incapacitated() -> bool:
	return incapacitated_turns > 0 or is_stunned()

