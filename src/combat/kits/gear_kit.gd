class_name GearKit
extends CombatKit
## A fighter's equipment passives during one fight (docs/COMBAT_DESIGN.md,
## "Equipment", "Grail items"; ADR 0013). Built by [Battle] for anyone
## wearing a passive and listed before the character kits, so the Rosary
## resolves before Tina's Emergency Response. The strongest duplicate
## applies ([method CharacterState.get_passive]). Ettore's Watch's automatic
## interception lives in [Battle], next to deliberate cover.
##
## Character-kit passives (Signet Ring, The International, Dee's First
## Chain, Jamaica Avenue Exclusive, First Responder Badge) are read by those
## kits through [method Combatant.passive_amount].

## Moves that count as unarmed attacks: basic attacks and these tags.
const UNARMED_TAGS: Array[StringName] = [&"strike", &"kick"]
## Kinds of action that count as "normal" for the Lucky MetroCard.
const NORMAL_KINDS: Array[int] = [BattleAction.Kind.ATTACK, BattleAction.Kind.SPECIAL,
		BattleAction.Kind.GUARD, BattleAction.Kind.ITEM]

## Consecutive connecting attacks (The Golden Gloves).
var streak: int = 0
## Passive groups whose once-per-battle save is spent.
var _spent: Dictionary[StringName, bool] = {}


func amount(effect: StringName) -> int:
	return owner.passive_amount(effect)


func points(kind: StringName) -> int:
	return amount(&"crit_points") if kind == &"crit" else 0


func damage_percent(ability: AbilityData, _single: bool) -> int:
	var percent: int = 0
	if owner.is_unarmed() and _is_unarmed_move(ability):
		percent += amount(&"unarmed_damage")
	if ability != null and ability.tags.has(&"call"):
		percent += amount(&"call_power")
	var gloves: PassiveData = owner.passive(&"streak_damage")
	if gloves != null:
		percent += mini(streak * gloves.amount, gloves.limit)
	return percent


## Percent more healing and SP from [param ability] (Swiss Automatic on calls).
func support_percent(ability: AbilityData) -> int:
	return amount(&"call_power") if ability != null and ability.tags.has(&"call") else 0


## Percent more HP from healing items the owner uses (EMS Trauma Shears).
func item_health_percent() -> int:
	return amount(&"item_heal")


## Added to the owner's targeting weight (Gold Cuban Link).
func threat_bonus() -> int:
	return amount(&"threat")


## Rosary: survive a fatal blow at 1 HP once per battle. The Morales Family
## Rosary shares the save and also refills SP.
func fatal_guard(hit: BattleAction.Hit, damage: int) -> int:
	if hit.target != owner or damage < owner.state.health:
		return damage
	var save: PassiveData = owner.passive(&"survive_fatal")
	if save == null:
		return damage
	var group: StringName = save.group if save.group != &"" else save.effect
	if _spent.get(group, false):
		return damage
	_spent[group] = true
	hit.survived = true
	hit.saved_note = save.display_name
	if save.amount > 0:
		owner.state.restore_stamina(owner.state.get_max_stamina())
	return owner.state.health - 1


func on_action(action: BattleAction) -> void:
	if owner.is_out():
		streak = 0
		return
	if action.actor == owner:
		_count_streak(action)
		_strip_refund(action)
		_maybe_bonus(action)
	_counter_advance(action)
	_last_train(action)


func _is_unarmed_move(ability: AbilityData) -> bool:
	return ability == null or ability.id == &"attack" or ability.tags.any(
			func(t: StringName) -> bool: return UNARMED_TAGS.has(t))


func _count_streak(action: BattleAction) -> void:
	if owner.passive(&"streak_damage") == null:
		return
	var tried: bool = false
	var landed: bool = false
	for hit: BattleAction.Hit in action.hits:
		if hit.source(action) == owner and not hit.counter and hit.target.is_enemy_of(owner):
			tried = true
			landed = landed or (not hit.missed and hit.damage > 0)
	if landed:
		streak += 1
	elif tried:
		streak = 0


## King of Main Street: SP back for stripping an enemy buff.
func _strip_refund(action: BattleAction) -> void:
	var sp: int = amount(&"sp_on_strip")
	if sp <= 0:
		return
	var stripped: bool = action.hits.any(func(h: BattleAction.Hit) -> bool:
		return h.target.is_enemy_of(owner) and (h.buff_taken != null
				or (h.statuses_removed > 0 and action.ability != null and action.ability.dispel)))
	if stripped and owner.state.restore_stamina(sp) > 0:
		action.notes.append("%s: %s SP +%d." % [owner.passive(&"sp_on_strip").display_name, owner.get_display_name(), sp])


## Lucky MetroCard: a chance of a bonus action after a normal action. A
## bonus action can't grant another.
func _maybe_bonus(action: BattleAction) -> void:
	var chance: int = amount(&"bonus_action")
	if chance <= 0 or not NORMAL_KINDS.has(action.kind) or action.bonus or owner.on_bonus_turn \
			or owner.bonus_pending:
		return
	if battle.roll(chance):
		owner.bonus_pending = true
		action.notes.append("%s: %s goes again." % [owner.passive(&"bonus_action").display_name, owner.get_display_name()])


## The Golden Gloves: a successful counter advances the wearer, once per
## incoming action.
func _counter_advance(action: BattleAction) -> void:
	var work: int = amount(&"counter_advance")
	if work <= 0:
		return
	if action.hits.any(func(h: BattleAction.Hit) -> bool: return h.counter and h.by == owner and not h.missed):
		if battle.shift_turn(owner, -work) != 0.0:
			action.notes.append("%s: %s moves up." % [owner.passive(&"counter_advance").display_name, owner.get_display_name()])


## Last Train Home: advance the wearer when a teammate falls (once per action).
func _last_train(action: BattleAction) -> void:
	var work: int = amount(&"advance_on_fall")
	if work <= 0:
		return
	if action.knocked_out.any(func(c: Combatant) -> bool: return c != owner and not c.is_enemy_of(owner)):
		if battle.shift_turn(owner, -work) != 0.0:
			action.notes.append("%s: %s moves up." % [owner.passive(&"advance_on_fall").display_name, owner.get_display_name()])
