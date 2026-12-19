class_name VolkovKit
extends BossKit
## Viktor Volkov's decisions at Gantry Plaza (docs/COMBAT_DESIGN.md, "Gantry
## Plaza"; ADR 0021). He picks only from the current movement's moves, reads
## only what has resolved or been announced, and never reads a highlighted
## command, private inventory or a future roll. The RNG is read only to pick
## a target in III (weighted), so a replay with the same seed and the same
## committed actions makes the same decisions.
##
## I · Just Business: makes the party watch him undo their work. Contingency
## Plan every third personal action while injured (shown one action ahead);
## between heals, missing defense first, then regeneration, then suppressing
## the strongest threat. No back-to-back cleanses. His hits can't knock anyone
## out. II · Collateral Damage: takes their time away. Initiative (shown with
## its projected queue before it lands), then Disorientation, Interruption of
## the next party actor, Exploit or Follow Through; at most four actions in a
## row. III · His Father's Son: no healing or buffs. Marks Tina first, weights
## Tina 8, Darius 4, Alex 2, Sergio 1, alternates single strikes with area
## attacks (never two area moves in a row), answers repeated interceptions
## with Crossfire, and leaves recovery after Last Resort. Sergio gets His
## Father's Son for the movement.

## III's marks are quick: a look, then the swing (work for the windup).
const MARK_WORK: float = 40.0

## Phase I: personal actions since the movement started.
var _acts: int = 0
## The last move he used, by id.
var _last: StringName = &""
## Phase II: Field Dressing used this movement.
var _dressed: bool = false
## Phase III: Tina has been marked once (her portrait is marked from then on).
var tina_marked: bool = false
## Phase III: the last move was an area attack.
var _last_area: bool = false
## Interceptions the party has made against him (Crossfire's trigger).
var covers_seen: int = 0
## Fighters he saw go critical, with the boss action count when they did.
var _critical_at: Dictionary[Combatant, int] = {}
## Tina got back up in III: reconsider her on the next decision.
var _tina_back: bool = false
## Tina got someone back on their feet in II (staged once).
var _watched_tina: bool = false
## Last Resort used, and the recovery it still owes.
var _last_resort_used: bool = false
var _recovery_owed: float = 0.0
## Party turn numbers on which Sergio's committed style change paid SP.
var _composure_paid: int = -1
## Sergio drew first in III (the quiet line played).
var _asked_about_gun: bool = false
## Single physical attacks on him since his last counter stance.
var _physical: int = 0


func vk() -> VolkovKitData:
	return data as VolkovKitData


func move(id_: StringName) -> AbilityData:
	return vk().moves.get(id_) as AbilityData


func on_phase_start(action: BattleAction) -> void:
	_acts = 0
	_last = &""
	_last_area = false
	_dressed = false
	battle.duos_disabled = false
	for member: Combatant in battle.party:
		member.statuses = member.statuses.filter(func(e: StatusEffect) -> bool:
				return not e.data.tags.has(&"isolation"))
	if phase == 2:
		_compose_sergio(action)


func on_phase_end(action: BattleAction) -> void:
	if phase == 1 and _tina() == null:
		# "His eyes stay on her": only with Tina in the party.
		var keep: Array[Dictionary] = action.cut_ins.filter(func(c: Dictionary) -> bool:
				return not String(c["text"]).contains("stay on her"))
		action.cut_ins = keep


# ---- characters ---------------------------------------------------------------

func _member(id_: StringName) -> Combatant:
	for member: Combatant in battle.party:
		if member.state.data.id == id_:
			return member
	return null


func _tina() -> Combatant:
	return _member(&"tina")


func sergio() -> Combatant:
	return _member(&"player")


## His Father's Son: Sergio's shoulders settle (III only).
func _compose_sergio(action: BattleAction) -> void:
	var s: Combatant = sergio()
	if s == null or s.is_out() or vk().composure_status == null:
		return
	if not s.has_status(vk().composure_status.id):
		s.add_status(vk().composure_status, s)
		if action != null:
			action.notes.append("%s: %s." % [s.get_display_name(), vk().composure_status.display_name])


func is_composed(c: Combatant) -> bool:
	return phase == 2 and vk().composure_status != null and c.has_status(vk().composure_status.id)


# ---- the turn ---------------------------------------------------------------

func take_turn() -> BattleAction:
	var held: BattleAction = follow_through()
	if held != null:
		return _after(held)
	# His call, between moves, never in the middle of a telegraph: a decisive
	# advantage makes him weigh the gun; he can leave it holstered.
	var gun: BattleAction = consider_draw()
	if gun != null:
		return gun
	match phase:
		0:
			return _after(_turn_i())
		1:
			return _after(_turn_ii())
	return _after(_turn_iii())


func _after(action: BattleAction) -> BattleAction:
	if action != null and action.ability != null:
		_last = action.ability.id
	return action


## Rules of the fight still apply: a taunt, a duel or Take It Outside decide
## an offensive move's target (Battle aims it).
func _act(id_: StringName, target: Combatant, notes: PackedStringArray = []) -> BattleAction:
	return battle.enemy_act(owner, move(id_), target, notes)


# ---- I · Just Business --------------------------------------------------------

func _injured() -> bool:
	return owner.state.health < owner.state.get_max_health()


## True when his next personal action is the heal (shown one action ahead).
func heal_next() -> bool:
	return phase == 0 and (_acts + 1) % vk().contingency_every == 0 and _injured()


func _turn_i() -> BattleAction:
	_acts += 1
	var notes := PackedStringArray()
	if _acts % vk().contingency_every == 0 and _injured():
		return _contingency_plan()
	var action: BattleAction = _pick_i(notes)
	if heal_next() and not action.notes.has("Next: Contingency Plan."):
		action.notes.append("Next: Contingency Plan.")
	return action


func _pick_i(notes: PackedStringArray) -> BattleAction:
	var harmful: bool = owner.statuses.any(func(e: StatusEffect) -> bool: return e.data.harmful)
	if harmful and _last != &"volkov_professional_courtesy":
		return _act(&"volkov_professional_courtesy", owner, notes)
	if not owner.has_status(&"volkov_posture"):
		return _act(&"volkov_defensive_posture", owner, notes)
	if not owner.has_status(&"volkov_second_opinion"):
		return _act(&"volkov_second_opinion", owner, notes)
	var threat: Combatant = strongest_threat()
	if threat != null and threat.state.stamina >= vk().suppression_drain and _last != &"volkov_suppression":
		return _suppression(threat)
	var dealers: Array[Combatant] = top_dealers(2).filter(func(c: Combatant) -> bool:
			return not c.has_status(&"volkov_divided"))
	if not dealers.is_empty() and _last != &"volkov_divide_and_conquer":
		return _divide_and_conquer()
	if not battle.get_living_party().any(func(c: Combatant) -> bool: return c.has_status(&"volkov_assessed")) \
			and _last != &"volkov_assessment":
		return _act(&"volkov_assessment", null, notes)
	if _attacking_him() and not owner.has_status(&"volkov_calculated_risk") and _last != &"volkov_calculated_risk":
		notes.append("%s settles into a counter stance." % owner.get_display_name())
		_physical = 0
		return _act(&"volkov_calculated_risk", owner, notes)
	return _act(&"volkov_dismissal", threat if threat != null else _first_living(), notes)


func _contingency_plan() -> BattleAction:
	var skill: AbilityData = move(&"volkov_contingency_plan")
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, owner, owner)
	action.ability = skill
	var hit := BattleAction.Hit.new(owner)
	hit.healed = battle.heal(owner, owner.state.get_max_health() * vk().contingency_percent / 100)
	action.add_hit(hit)
	action.amount = hit.healed
	var result: BattleAction = battle.finish(action, skill.get_recovery())
	end_cycle()
	return result


func _suppression(on: Combatant) -> BattleAction:
	var skill: AbilityData = move(&"volkov_suppression")
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, owner, on)
	action.ability = skill
	var hit := BattleAction.Hit.new(on)
	var drained: int = mini(on.state.stamina, vk().suppression_drain)
	on.state.stamina -= drained
	action.add_hit(hit)
	action.notes.append("%s loses %d SP." % [on.get_display_name(), drained])
	return battle.finish(action, skill.get_recovery())


func _divide_and_conquer() -> BattleAction:
	var skill: AbilityData = move(&"volkov_divide_and_conquer")
	var aimed: Array[Combatant] = top_dealers(2)
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, owner, aimed[0])
	action.ability = skill
	for on: Combatant in aimed:
		var hit := BattleAction.Hit.new(on)
		for status: StatusData in skill.statuses:
			if on.add_status(status, owner):
				hit.statuses_added.append(status)
			else:
				hit.resisted = true
		action.add_hit(hit)
	return battle.finish(action, skill.get_recovery())


## The living party member who hurt him most recently (ties: soonest in the
## party order).
func strongest_threat() -> Combatant:
	var dealers: Array[Combatant] = top_dealers(1)
	return dealers[0] if not dealers.is_empty() else null


## Up to [param count] living party members by recent damage to him; with
## nothing recorded, the strongest attackers.
func top_dealers(count: int) -> Array[Combatant]:
	var living: Array[Combatant] = battle.get_living_party()
	living.sort_custom(func(a: Combatant, b: Combatant) -> bool:
		var da: int = int(recent_damage.get(a, 0))
		var db: int = int(recent_damage.get(b, 0))
		if da != db:
			return da > db
		var sa: int = a.get_stat(&"attack")
		var sb: int = b.get_stat(&"attack")
		return sa > sb if sa != sb else a.slot < b.slot)
	return living.slice(0, count)


## The party keeps hitting him with single physical attacks (what Calculated
## Risk answers): two or more since he last took the stance.
func _attacking_him() -> bool:
	return _physical >= 2


func _first_living() -> Combatant:
	var living: Array[Combatant] = battle.get_living_party()
	return living[0] if not living.is_empty() else null


# ---- II · Collateral Damage ---------------------------------------------------

func _turn_ii() -> BattleAction:
	_acts += 1
	var notes := PackedStringArray()
	if not owner.has_status(&"volkov_initiative"):
		notes.append("If it lands: %s." % projected_names())
		return telegraph(move(&"volkov_initiative"), null, notes, [] as Array[Combatant])
	if not _dressed and health_percent() < 50:
		_dressed = true
		return _field_dressing()
	var next: Combatant = _next_party_actor()
	var clean: Array[Combatant] = battle.get_living_party().filter(func(c: Combatant) -> bool:
			return not c.has_status(&"volkov_disoriented"))
	if next != null and clean.has(next) and _last != &"volkov_disorientation":
		return _act(&"volkov_disorientation", next, notes)
	if next != null and _last != &"volkov_interruption" and not next.resists_displacement():
		return _act(&"volkov_interruption", next, notes)
	if battle.progression != null and not battle.duos_disabled and _last != &"volkov_isolation" and _acts % 4 == 0:
		return _isolation()
	var prepared: Combatant = _prepared()
	if prepared != null and battle.get_living_party().size() > 1 and _last != &"volkov_no_time":
		return _no_time(prepared)
	var debuffed: Combatant = _most_debuffed()
	if debuffed != null and _harm(debuffed) >= 2:
		return _act(&"volkov_exploit", debuffed, notes)
	if debuffed != null and _last != &"volkov_follow_through":
		# The bonus strike only works on a debuffed target.
		owner.bonus_pending = true
		return _act(&"volkov_follow_through", debuffed, notes)
	var guarded: Combatant = _guards_a_lot()
	if guarded != null and not guarded.has_status(&"volkov_pressured"):
		return _act(&"volkov_pressure", guarded, notes)
	if not clean.is_empty() and _last != &"volkov_disorientation":
		return _act(&"volkov_disorientation", clean[0], notes)
	return _act(&"volkov_exploit", debuffed if debuffed != null else _first_living(), notes)


## The turn order if Initiative landed now (the preview shown with it).
func projected_order() -> Array[Combatant]:
	var initiative: AbilityData = move(&"volkov_initiative")
	var added: Dictionary = {owner: initiative.statuses.duplicate()}
	var order: Array[Combatant] = []
	order.assign(battle.timeline.forecast(TurnTimeline.FORECAST_LENGTH, TurnTimeline.QUICK, {}, {},
			func(f: Object, turns: int) -> float: return battle._scheduled_speed(f, turns, added, {})))
	return order


func projected_names() -> String:
	return ", ".join(projected_order().map(func(c: Combatant) -> String:
			return c.get_display_name().get_slice(" ", 0)))


func _next_party_actor() -> Combatant:
	for who: Combatant in battle.get_turn_order():
		if who.is_party() and not who.is_out():
			return who
	return _first_living()


func _harm(c: Combatant) -> int:
	return c.statuses.filter(func(e: StatusEffect) -> bool: return e.data.harmful).size()


func _most_debuffed() -> Combatant:
	var best: Combatant = null
	for member: Combatant in battle.get_living_party():
		if _harm(member) > 0 and (best == null or _harm(member) > _harm(best)):
			best = member
	return best


## A party member with a visible preparation: a bonus action coming, a
## tab running or a buff of their own.
func _prepared() -> Combatant:
	for member: Combatant in battle.get_living_party():
		if member.bonus_pending or member.next_is_bonus or member.tab_target != null:
			return member
	for member: Combatant in battle.get_living_party():
		if not member.get_buffs().filter(func(e: StatusEffect) -> bool: return not e.data.permanent).is_empty():
			return member
	return null


func _guards_a_lot() -> Combatant:
	if battle.mind == null:
		return null
	for member: Combatant in battle.get_living_party():
		if battle.mind.count(owner, &"guard", member) >= 2:
			return member
	return null


func _no_time(on: Combatant) -> BattleAction:
	var notes := PackedStringArray()
	if on.bonus_pending or on.next_is_bonus:
		on.bonus_pending = false
		on.next_is_bonus = false
		notes.append("%s's extra action is gone." % on.get_display_name())
	elif on.tab_target != null:
		on.tab_target = null
		on.tab_from = null
		notes.append("%s's tab is cancelled." % on.get_display_name())
	else:
		var buffs: Array[StatusEffect] = on.get_buffs().filter(func(e: StatusEffect) -> bool: return not e.data.permanent)
		if not buffs.is_empty():
			var gone: StatusEffect = buffs[buffs.size() - 1]
			on.remove_status(gone)
			notes.append("%s loses %s." % [on.get_display_name(), gone.data.display_name])
	return _act(&"volkov_no_time", on, notes)


func _isolation() -> BattleAction:
	var action: BattleAction = _act(&"volkov_isolation", null)
	return action


func _field_dressing() -> BattleAction:
	var skill: AbilityData = move(&"volkov_field_dressing")
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, owner, owner)
	action.ability = skill
	var hit := BattleAction.Hit.new(owner)
	hit.healed = battle.heal(owner, owner.state.get_max_health() * vk().field_dressing_percent / 100)
	action.amount = hit.healed
	action.add_hit(hit)
	return battle.finish(action, skill.get_recovery())


# ---- III · His Father's Son -----------------------------------------------------

func _turn_iii() -> BattleAction:
	_acts += 1
	var notes := PackedStringArray()
	var tina: Combatant = _tina()
	if not tina_marked and tina != null and not tina.is_out():
		tina_marked = true
		return telegraph(move(&"volkov_neutralize"), tina, notes, [] as Array[Combatant], 1, MARK_WORK)
	if _tina_back and tina != null and not tina.is_out():
		_tina_back = false
		notes.append("%s notices Tina is back up." % owner.get_display_name())
		return telegraph(move(&"volkov_neutralize"), tina, notes, [] as Array[Combatant], 1, MARK_WORK)
	if not _last_resort_used and health_percent() < 34 and not _last_area:
		_last_resort_used = true
		return telegraph(move(&"volkov_last_resort"), null, notes, [] as Array[Combatant],
				battle.get_living_party().size())
	var wounded: Combatant = _follow_up_target()
	if wounded != null:
		return _act(&"volkov_follow_up", wounded, notes)
	var living: Array[Combatant] = battle.get_living_party()
	if covers_seen >= vk().crossfire_after_covers and living.size() >= 2 and _last != &"volkov_crossfire":
		covers_seen = 0
		var pair: Array[Combatant] = _pick_two()
		return telegraph(move(&"volkov_crossfire"), pair[0], notes, pair, 1, MARK_WORK)
	if not _last_area and living.size() >= 2 and _acts % 2 == 0:
		_last_area = true
		return telegraph(move(&"volkov_kill_zone"), null, notes, [] as Array[Combatant], 1, MARK_WORK)
	_last_area = false
	var target: Combatant = pick_target()
	if target != null and target.guarding:
		return _act(&"volkov_breakthrough", target, notes)
	if target != null and _last != &"volkov_neutralize":
		return telegraph(move(&"volkov_neutralize"), target, notes, [] as Array[Combatant], 1, MARK_WORK)
	return _act(&"volkov_breakthrough", target, notes)


## Weights for III's single-target choice: Tina 8, Darius 4, Alex 2, Sergio
## 1; a target he can finish or who is exposed counts for more. Fallen
## fighters are left out.
func target_weights() -> Dictionary[Combatant, int]:
	var weights: Dictionary[Combatant, int] = {}
	var power: AbilityData = move(&"volkov_neutralize")
	for member: Combatant in battle.get_living_party():
		var w: int = int(vk().target_weights.get(member.state.data.id, 1))
		if member.exposed or Battle.base_damage(owner, member, power) >= member.state.health:
			w += vk().finish_weight
		weights[member] = w
	return weights


## A weighted pick from [method target_weights] (reads the RNG once, only
## when there's a real choice).
func pick_target() -> Combatant:
	var forced: Combatant = battle.constrained_target(owner)
	if forced != null:
		return forced
	var weights: Dictionary[Combatant, int] = target_weights()
	var who: Array[Combatant] = []
	who.assign(weights.keys())
	if who.size() <= 1:
		return who[0] if not who.is_empty() else null
	var values: Array[int] = []
	for c: Combatant in who:
		values.append(weights[c])
	return who[battle.pick_weighted(values)]


func _pick_two() -> Array[Combatant]:
	var first: Combatant = pick_target()
	var rest: Array[Combatant] = battle.get_living_party().filter(func(c: Combatant) -> bool: return c != first)
	var weights: Dictionary[Combatant, int] = target_weights()
	rest.sort_custom(func(a: Combatant, b: Combatant) -> bool:
		return weights.get(a, 0) > weights.get(b, 0) if weights.get(a, 0) != weights.get(b, 0) else a.slot < b.slot)
	return [first, rest[0]] as Array[Combatant]


## A survivor who went critical before his last action (a later action).
func _follow_up_target() -> Combatant:
	for member: Combatant in battle.get_living_party():
		if _critical_at.has(member) and _critical_at[member] < phase_actions:
			return member
	return null


func land(skill: AbilityData, target: Combatant, marks: Array) -> BattleAction:
	var notes := PackedStringArray()
	if skill.is_single_target() and (target == null or target.is_out()):
		# The locked target fell before it landed: he turns on whoever is
		# left (said out loud, never a silent switch).
		var next: Combatant = pick_target()
		if next == null:
			return null
		notes.append("%s turns on %s." % [owner.get_display_name(), next.get_display_name()])
		target = next
	if skill.id == &"volkov_crossfire":
		return _crossfire(skill, marks)
	if skill.id == &"volkov_last_resort":
		_recovery_owed = vk().last_resort_recovery
	return battle.enemy_act(owner, skill, target, notes)


func _crossfire(skill: AbilityData, marks: Array) -> BattleAction:
	var aimed: Array[Combatant] = []
	for c: Variant in marks:
		var who: Combatant = c as Combatant
		if who != null and not who.is_out():
			aimed.append(who)
	if aimed.is_empty():
		aimed.append(pick_target())
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, owner, aimed[0])
	action.ability = skill
	for on: Combatant in aimed:
		var reached: Combatant = battle._intercept(on)
		var hit: BattleAction.Hit = battle.strike(action, owner, reached, skill,
				{"single": true, "intercepted": reached != on})
		if reached != on:
			hit.intercepted_for = on
	return battle.finish(action, skill.get_recovery())


func recovery_extra() -> float:
	var owed: float = _recovery_owed
	_recovery_owed = 0.0
	return owed


# ---- numbers ------------------------------------------------------------------

## Survival Instinct (III): more damage as his HP falls. Never heals.
func damage_percent(_ability: AbilityData, _single: bool) -> int:
	if phase != 2:
		return 0
	return vk().survival_percent * (100 - health_percent()) / 100


func strike_percent(on: Combatant, ability: AbilityData, opts: Dictionary) -> int:
	var percent: int = 0
	if ability != null and ability.id == &"volkov_exploit":
		percent += vk().exploit_percent_per_status * _harm(on)
	if opts.get("intercepted", false) and is_composed(on):
		percent -= vk().composure_intercept_percent
	return percent


## I · Just Business: his damage can't take anyone below 1 HP.
func fatal_guard(hit: BattleAction.Hit, damage: int) -> int:
	if not phase_data().spares_party or not hit.target.is_party():
		return damage
	var from: Combatant = hit.by if hit.by != null else battle.get_current_actor()
	if from != owner:
		return damage
	hit.survived = true
	return maxi(hit.target.state.health - 1, 0)


# ---- watching -------------------------------------------------------------------

func on_action(action: BattleAction) -> void:
	super.on_action(action)
	var tina: Combatant = _tina()
	if action.actor.is_party() and action.kind in [BattleAction.Kind.ATTACK, BattleAction.Kind.SPECIAL] \
			and action.target == owner and (action.ability == null or action.ability.is_single_target()):
		_physical += 1
	# Calculated Risk counters one physical attack, then drops.
	for hit: BattleAction.Hit in action.hits:
		if hit.counter and hit.by == owner:
			var stance: StatusEffect = owner.get_status(&"volkov_calculated_risk")
			if stance != null:
				owner.remove_status(stance)
		if hit.intercepted_for != null and hit.target.is_party() and action.actor == owner:
			covers_seen += 1
		if hit.revived and action.actor == tina and phase == 1 and not _watched_tina:
			_watched_tina = true
			action.cut_ins.append(staging_line("Volkov watches Tina get somebody back on their feet."))
	# Follow Through: a miss loses the bonus.
	if action.actor == owner and action.ability != null and action.ability.id == &"volkov_follow_through" \
			and (action.hits.is_empty() or action.hits[0].missed):
		owner.bonus_pending = false
	# Tina back up in III: he notices.
	if phase == 2 and tina != null and action.hits.any(func(h: BattleAction.Hit) -> bool:
			return h.revived and h.target == tina):
		_tina_back = true
	# Who's critical, and since when.
	for member: Combatant in battle.party:
		var low: bool = not member.is_out() and member.state.health * 100 <= member.state.get_max_health() * vk().critical_percent
		if low and not _critical_at.has(member):
			_critical_at[member] = phase_actions
		elif not low:
			_critical_at.erase(member)
	if action.actor == owner and action.ability != null and action.ability.id == &"volkov_follow_up":
		for hit: BattleAction.Hit in action.hits:
			_critical_at.erase(hit.target)
	# Isolation lasts while anyone carries it.
	if phase == 1:
		battle.duos_disabled = battle.get_living_party().any(func(c: Combatant) -> bool:
				return c.statuses.any(func(e: StatusEffect) -> bool: return e.data.tags.has(&"isolation")))
	if phase == 2:
		_composure(action)


## III: His Father's Son stays with Sergio (back on after a revive) and pays
## SP for a committed style change, once per normal turn.
func _composure(action: BattleAction) -> void:
	var s: Combatant = sergio()
	if s == null or s.is_out():
		return
	_compose_sergio(null)
	if action.actor == s and action.is_normal() and s.kit is SergioKit \
			and (s.kit as SergioKit).changed_this_turn and _composure_paid != battle.turn_count:
		_composure_paid = battle.turn_count
		var got: int = s.state.restore_stamina(vk().composure_sp)
		if got > 0:
			action.notes.append("%s steadies: +%d SP." % [s.get_display_name(), got])
	if action.actor == s and action.kind == BattleAction.Kind.FIREARM and action.firearm == &"draw" \
			and not _asked_about_gun and not battle.get_living_enemies().any(func(e: Combatant) -> bool:
				return e.in_hand == &"handgun"):
		_asked_about_gun = true
		action.cut_ins.append(staging_line("VOLKOV: Are you going to use it?"))


func intent_text() -> String:
	var told: String = super.intent_text()
	if told != "":
		return told
	if heal_next():
		return "Contingency Plan next"
	return ""
