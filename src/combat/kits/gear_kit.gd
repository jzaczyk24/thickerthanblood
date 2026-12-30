class_name GearKit
extends CombatKit
## A fighter's equipment passives during one fight (docs/COMBAT_DESIGN.md,
## "Equipment", "Grail items"; ADR 0013). Built by [Battle] for anyone
## wearing a passive and listed before the character kits, so the Rosary
## resolves before Tina's Emergency Response. The strongest duplicate
## applies ([method CharacterState.get_passive]). Ettore's Watch's automatic
## interception lives in [Battle], next to deliberate cover.
##
## Character-kit passives (Signet Ring, The International, Darius's First
## Chain, Jamaica Avenue Exclusive, First Responder Badge) are read by those
## kits through [method Combatant.passive_amount].

## Moves that count as unarmed attacks: basic attacks and these tags.
const UNARMED_TAGS: Array[StringName] = [&"strike", &"kick"]
## Kinds of action that count as "normal" for the Lucky Subway Token.
const NORMAL_KINDS: Array[int] = [BattleAction.Kind.ATTACK, BattleAction.Kind.SPECIAL,
		BattleAction.Kind.GUARD, BattleAction.Kind.ITEM]

## Damage effects that count toward His Father's Hands' +20% cap when they
## come from inherited proficiency.
const DAMAGE_EFFECTS: Array[StringName] = [&"family_damage", &"combo_damage", &"counter_damage",
		&"area_damage", &"single_damage", &"vs_light_armor", &"vs_protected", &"vs_bleeding",
		&"vs_incapacitated"]
const WEAPON_STATUSES: String = "res://data/statuses/weapons/"

## Consecutive connecting attacks (The Golden Gloves, The Kid).
var streak: int = 0
## Fold the World: hits raise threat, one step per action, up to the limit.
var threat_steps: int = 0
## Sunday Best: a critical raised evasion until the wielder's next turn.
var evasion_window: bool = false
## Night Shift: already advanced since Tina's last normal turn.
var advanced_since_turn: bool = false
## This action: a guard break already splashed; a bleeding target was hit.
var _splashed: BattleAction = null
var _hit_bleeding: BattleAction = null
## Passive groups whose once-per-battle save is spent.
var _spent: Dictionary[StringName, bool] = {}


func amount(effect: StringName) -> int:
	return owner.passive_amount(effect)


func points(kind: StringName) -> int:
	match kind:
		&"crit":
			return amount(&"crit_points")
		&"evasion":
			return amount(&"evasion_points") + (owner.passive(&"crit_bleed_evasion").limit
					if evasion_window and owner.passive(&"crit_bleed_evasion") != null else 0)
		&"counter":
			return amount(&"counter_points")
		&"accuracy":
			return amount(&"accuracy")
	return 0


func stagger_bonus() -> int:
	return amount(&"stagger_points")


func crit_damage_percent() -> int:
	return amount(&"crit_damage")


func never_misses(_ability: AbilityData) -> bool:
	return owner.passive(&"never_miss") != null


func on_turn_start() -> void:
	evasion_window = false
	advanced_since_turn = false


## Weapon and proficiency damage against [param on]. Inherited proficiency
## under His Father's Hands adds at most +20% in all.
func strike_percent(on: Combatant, ability: AbilityData, opts: Dictionary) -> int:
	var single: bool = opts.get("single", true)
	var counter: bool = opts.get("counter", false)
	var hits: int = ability.hits if ability != null else 1
	var total: int = 0
	var inherited: int = 0
	var hands: bool = owner.state.has_fathers_hands()
	var seen: Dictionary = {}
	for passive: PassiveData in owner.state.get_passives():
		if not DAMAGE_EFFECTS.has(passive.effect) or not passive.dormant_reason.is_empty():
			continue
		var gain: int = 0
		match passive.effect:
			&"family_damage":
				gain = passive.amount
			&"combo_damage":
				gain = passive.amount if hits > 1 else 0
			&"counter_damage":
				gain = passive.amount if counter else 0
			&"area_damage":
				gain = passive.amount if not single else 0
			&"single_damage":
				gain = passive.amount if single else 0
			&"vs_light_armor":
				gain = passive.amount if on.get_stat(&"defense") <= passive.limit else 0
			&"vs_protected":
				gain = passive.amount if on.guarding or on.get_buffs().any(
						func(e: StatusEffect) -> bool: return e.data.vitality_percent > 0) else 0
			&"vs_bleeding":
				gain = passive.amount if on.is_bleeding() else 0
			&"vs_incapacitated":
				# Stunned foes; a staggered boss spends its finisher window.
				if on.is_stunned():
					gain = passive.amount
				elif on.is_boss() and on.staggered and not counter:
					gain = passive.amount
					on.staggered = false
		# The strongest duplicate applies.
		if gain <= seen.get(passive.effect, 0):
			continue
		var before: int = seen.get(passive.effect, 0)
		seen[passive.effect] = gain
		if hands and passive.group == &"proficiency":
			inherited += gain - before
		else:
			total += gain - before
	if hands:
		total += mini(inherited, CharacterState.FATHERS_HANDS_DAMAGE_CAP)
	# The Shop Steward: more against an enemy going after an ally below 25%.
	var hunter: int = amount(&"low_ally_hunter")
	if hunter > 0:
		var prey: Combatant = on.plan.get("target", on.last_target) if not on.plan.is_empty() else on.last_target
		if prey != null and prey != owner and not prey.is_out() and prey.is_party() \
				and prey.state.health * 4 < prey.state.get_max_health():
			total += hunter
	# The Kid: +5% STR per consecutive connection, up to 15%.
	var kid: PassiveData = owner.passive(&"str_streak")
	if kid != null:
		total += mini(streak * kid.amount, kid.limit)
	if on.is_bleeding() and owner.passive(&"advance_vs_bleeding") != null:
		_hit_bleeding = battle._acting
	return total


## The Kid: every fourth consecutive connection is a guaranteed critical.
func forces_crit(_on: Combatant, _ability: AbilityData) -> bool:
	var kid: PassiveData = owner.passive(&"fourth_crit")
	return kid != null and kid.amount > 0 and (streak + 1) % kid.amount == 0


## On-hit effects: statuses, disarms, guard damage, splash, Sunday Best,
## callouts.
func after_hit(on: Combatant, ability: AbilityData, hit: BattleAction.Hit) -> void:
	for passive: PassiveData in owner.state.get_passives():
		if not passive.dormant_reason.is_empty():
			continue
		match passive.effect:
			&"inflict", &"disarm":
				var id_: String = "disarmed" if passive.effect == &"disarm" else String(passive.tags[0])
				_inflict(on, id_, passive.amount, hit)
			&"guard_damage":
				if not hit.guard_broken and battle.roll(passive.amount):
					on.guarding = false
					on.exposed = true
					hit.guard_broken = true
			&"crit_bleed_evasion":
				if hit.critical:
					_inflict(on, "bleeding", 100, hit)
					evasion_window = true
			&"crit_callout":
				if hit.critical and battle._acting != null and not passive.tags.is_empty():
					battle._acting.callouts.append(String(passive.tags[0]))
	# The Heavyweight: a guard break splashes the other foes once.
	var splash: int = amount(&"splash_on_break")
	if splash > 0 and hit.guard_broken and battle._acting != null and _splashed != battle._acting:
		_splashed = battle._acting
		for other: Combatant in battle.get_living_enemies():
			if other != on:
				var extra := BattleAction.Hit.new(other)
				extra.by = owner
				extra.damage = other.state.take_damage(maxi(hit.damage * splash / 100, 1))
				extra.parts = PackedInt32Array([extra.damage])
				battle._acting.add_hit(extra)


func _inflict(on: Combatant, id_: String, chance: int, hit: BattleAction.Hit) -> void:
	var path: String = WEAPON_STATUSES + id_ + ".tres"
	if not ResourceLoader.exists(path):
		return
	var status: StatusData = load(path)
	if hit.statuses_added.has(status):
		return
	if chance < 100 and not battle.roll(battle._status_odds(owner, on, chance, status)):
		return
	if on.add_status(status, owner):
		hit.statuses_added.append(status)
	else:
		hit.resisted = true


func damage_percent(ability: AbilityData, _single: bool) -> int:
	var percent: int = 0
	if owner.is_unarmed() and _is_unarmed_move(ability):
		percent += amount(&"unarmed_damage")
	if ability != null and ability.tags.has(&"call"):
		percent += amount(&"call_power") + charisma_percent()
	var gloves: PassiveData = owner.passive(&"streak_damage")
	if gloves != null:
		percent += mini(streak * gloves.amount, gloves.limit)
	return percent


## One scent adds to the strongest worn Charisma bonus.
func charisma_percent() -> int:
	return amount(&"charisma") + amount(&"scent_charisma")


## Percent more healing and SP from [param ability] (Swiss Automatic on calls).
func support_percent(ability: AbilityData) -> int:
	return charisma_percent() + (amount(&"call_power") if ability != null and ability.tags.has(&"call") else 0)


## Percent more HP from healing items the owner uses (EMS Trauma Shears).
func item_health_percent() -> int:
	return amount(&"item_heal")


## Added to the owner's targeting weight (Gold Cuban Link, Fold the World).
func threat_bonus() -> int:
	return amount(&"threat") + threat_steps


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
		_hit_rewards(action)
	_counter_advance(action)
	_last_train(action)
	_contact_rewards(action)
	_night_shift(action)


## SP on contact, SP on a guard break (The Shop Steward), Fold the World's
## threat, The Kid's knockout crack, Sunday Best's advance: once per action.
func _hit_rewards(action: BattleAction) -> void:
	var connected: bool = action.hits.any(func(h: BattleAction.Hit) -> bool:
		return h.source(action) == owner and not h.counter and h.target.is_enemy_of(owner) and not h.missed and h.damage > 0)
	if not connected:
		return
	var sp: int = amount(&"sp_on_contact")
	if sp > 0:
		owner.state.restore_stamina(sp)
	var broke: int = amount(&"sp_on_guard_break")
	if broke > 0 and action.hits.any(func(h: BattleAction.Hit) -> bool: return h.guard_broken and h.source(action) == owner):
		if owner.state.restore_stamina(broke) > 0:
			action.notes.append("%s: SP +%d." % [owner.passive(&"sp_on_guard_break").display_name, broke])
	var heat: PassiveData = owner.passive(&"threat_on_hit")
	if heat != null and threat_steps < heat.limit:
		threat_steps += heat.amount
	var crack: PassiveData = owner.passive(&"ko_callout")
	if crack != null and not crack.tags.is_empty() and action.knocked_out.any(func(c: Combatant) -> bool: return c.is_enemy_of(owner)):
		action.callouts.append(String(crack.tags[0]))
	if _hit_bleeding == action:
		_hit_bleeding = null
		if battle.shift_turn(owner, -Battle.ADVANCE_WORK) != 0.0:
			action.notes.append("%s: %s moves up." % [owner.passive(&"advance_vs_bleeding").display_name, owner.get_display_name()])


## His Father's Hands: counters restore SP on contact (once per action).
func _contact_rewards(action: BattleAction) -> void:
	var sp: int = amount(&"counter_sp")
	if sp > 0 and action.hits.any(func(h: BattleAction.Hit) -> bool: return h.counter and h.by == owner and not h.missed):
		if owner.state.restore_stamina(sp) > 0:
			action.notes.append("%s: SP +%d." % [owner.passive(&"counter_sp").display_name, sp])


## Night Shift: when another ally crosses below 25% HP, advance the wearer
## once between normal turns (a group hit advances once).
func _night_shift(action: BattleAction) -> void:
	if advanced_since_turn or owner.passive(&"advance_on_ally_low") == null:
		return
	for ally: Combatant in battle.party:
		if ally == owner or ally.is_out():
			continue
		var top: int = ally.state.get_max_health()
		if ally.state.health * 4 < top and battle.health_at_turn_start(ally) * 4 >= top:
			advanced_since_turn = true
			if battle.shift_turn(owner, -Battle.ADVANCE_WORK) != 0.0:
				action.notes.append("%s: %s moves up." % [owner.passive(&"advance_on_ally_low").display_name, owner.get_display_name()])
			return


func _is_unarmed_move(ability: AbilityData) -> bool:
	return ability == null or ability.id == &"attack" or ability.tags.any(
			func(t: StringName) -> bool: return UNARMED_TAGS.has(t))


func _count_streak(action: BattleAction) -> void:
	if owner.passive(&"streak_damage") == null and owner.passive(&"str_streak") == null:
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


## Lucky Subway Token: a chance of a bonus action after a normal action. A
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
	if work <= 0 or owner.is_out():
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
