class_name VolkovKit
extends BossKit
## Viktor Volkov at Gantry Plaza (docs/COMBAT_DESIGN.md, "Gantry Plaza";
## ADRs 0021, 0023): the action executor of his intelligence, plus the
## movement's presentation and numbers.
##
## His decisions come from [VolkovMind], which only ever receives what the
## observation gateway ([VolkovPerception]) lets through: handles, apparent
## injury and exhaustion, visible gear and conditions, observed events. This
## kit turns the mind's intent (a move id and handles) into combat actions
## through the ordinary rules. If an intent isn't legal now (a move not
## ready, a target no longer standing, a piece no longer worn), the mind is
## told only that, and offers its next best.
##
## I · Just Business: makes the party watch him undo their work. II ·
## Collateral Damage: takes their time away, at most four actions in a row.
## III · His Father's Son: no healing; Sergio gets His Father's Son.

## Where his generator's seed comes from: the fight's seed, mixed.
const SEED_MIX: int = 0x5EED_2002

var perception: VolkovPerception
var mind: VolkovMind
## Tina got someone back on their feet in II (staged once).
var _watched_tina: bool = false
## Last Resort used, and the recovery it still owes.
var _recovery_owed: float = 0.0
## Party turn numbers on which Sergio's committed style change paid SP.
var _composure_paid: int = -1
## Sergio drew first in III (the quiet line played).
var _asked_about_gun: bool = false
## Disruptions the party landed since his last Contingency Plan (I).
var disruptions: int = 0
## A slow already cost him ground since his last action.
var _off_balance: bool = false
## An announced move is landing now (set around [method land]).
var _landing: bool = false
## He was already slowed before the party's last action.
var _slowed_before: bool = false


func vk() -> VolkovKitData:
	return data as VolkovKitData


func move(id_: StringName) -> AbilityData:
	return vk().moves.get(id_) as AbilityData


func on_battle_start() -> void:
	perception = VolkovPerception.new(battle, owner)
	mind = VolkovMind.new(hash(battle.get_seed()) ^ SEED_MIX)
	mind.decision.contingency_every = vk().contingency_every
	mind.decision.crossfire_after = vk().crossfire_after_covers
	battle.action_resolved.connect(_saw)
	super.on_battle_start()


func on_phase_start(action: BattleAction) -> void:
	mind.on_phase(phase)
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


## Everything resolved goes through the gateway to his mind.
func _saw(action: BattleAction) -> void:
	var seen: Array[VolkovObservation] = perception.observe(action)
	mind.observe(seen)
	for o: VolkovObservation in seen:
		if o.kind == VolkovObservation.BACK_UP:
			mind.noticed_back_up(o.on)


# ---- characters (presentation only, never decisions) ----------------------------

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


# ---- the turn: carrying out the intent ----------------------------------------

func take_turn() -> BattleAction:
	var held: BattleAction = follow_through()
	if held != null:
		return held
	# His call, between moves, never in the middle of a telegraph: a decisive
	# advantage in what he sees makes him weigh the gun.
	var gun: BattleAction = consider_draw()
	if gun != null:
		return gun
	var view: VolkovScene = perception.scene()
	var intent: Dictionary = mind.decide(view)
	for attempt: int in 6:
		var done: BattleAction = _execute(intent)
		if done != null:
			return done
		intent = mind.rejected(intent)
		if intent.is_empty():
			break
	return _act(&"volkov_dismissal", _first_living())


func consider_draw() -> BattleAction:
	var prompted: int = 1 if mind.sees_decisive_advantage(perception.scene()) else 0
	return battle.firearms.decide_to_draw(owner, prompted)


## True when his next personal action is the heal (shown one action ahead).
func heal_next() -> bool:
	return mind != null and mind.heal_next(perception.scene())


## The intent as a combat action, or null if it isn't legal right now.
func _execute(intent: Dictionary) -> BattleAction:
	var skill: AbilityData = move(intent["move"])
	if skill == null or not owner.get_skills().has(skill) or not owner.can_afford(skill) \
			or owner.cooldown_left(skill) > 0:
		return null
	var target: Combatant = null
	var handle: int = int(intent["target"])
	if handle >= 0:
		target = perception.fighter(handle)
		if target == null or target.is_out():
			return null
	var notes := PackedStringArray(intent["notes"])
	if String(intent["line"]) != "":
		notes.insert(0, "%s %s" % [owner.get_display_name(), intent["line"]])
	var work: float = float(intent["work"])
	match String(intent["mode"]):
		"contingency":
			return _contingency_plan()
		"suppression":
			return _suppression(target)
		"divide":
			var aimed: Array[Combatant] = _fighters(intent["marks"])
			return _divide_and_conquer(aimed) if not aimed.is_empty() else null
		"stance":
			notes.append("%s settles into a counter stance." % owner.get_display_name())
			mind.memory.blows_since_stance = 0
			return _act(skill.id, owner, notes)
		"initiative":
			notes.append("If it lands: %s." % projected_names())
			return telegraph(skill, null, notes, [] as Array[Combatant])
		"field_dressing":
			return _field_dressing()
		"no_time":
			return _no_time(target)
		"isolation":
			return _act(skill.id, null, notes)
		"crack_shot":
			return _crack_shot(target, String(intent["gear"]), notes)
		"telegraph":
			if skill.id == &"volkov_last_resort":
				return telegraph(skill, null, notes, [] as Array[Combatant], int(intent["need"]))
			return telegraph(skill, target, notes, [] as Array[Combatant], vk().mark_window,
					work if work > 0.0 else TurnTimeline.QUICK)
		"telegraph_area":
			return telegraph(skill, null, notes, [] as Array[Combatant], 1, work if work > 0.0 else TurnTimeline.QUICK)
		"crossfire":
			var pair: Array[Combatant] = _fighters(intent["marks"])
			if pair.size() < 2:
				return null
			mind.memory.covers = 0
			return telegraph(skill, pair[0], notes, pair, vk().mark_window, work if work > 0.0 else TurnTimeline.QUICK)
	if skill.id == &"volkov_follow_through" and target != null \
			and target.statuses.any(func(e: StatusEffect) -> bool: return e.data.harmful):
		# The bonus strike only works on a debuffed target: checked when it
		# lands, since on the ATB clock a held move can outlast the debuff.
		owner.bonus_pending = true
	return _act(skill.id, target if target != null else (owner if skill.target == AbilityData.Target.SELF else null), notes)


func _fighters(handles: Variant) -> Array[Combatant]:
	var out: Array[Combatant] = []
	for h: int in (handles as PackedInt32Array):
		var f: Combatant = perception.fighter(h)
		if f != null and not f.is_out():
			out.append(f)
	return out


## Rules of the fight still apply: a taunt, a duel or Take It Outside decide
## an offensive move's target (Battle aims it).
func _act(id_: StringName, target: Combatant, notes: PackedStringArray = []) -> BattleAction:
	return battle.enemy_act(owner, move(id_), target, notes)


func _first_living() -> Combatant:
	var living: Array[Combatant] = battle.get_living_party()
	return living[0] if not living.is_empty() else null


## Contingency Plan (I): the heal he built his setup for. Every disruption
## the party landed since the last one (a buff taken, a slow, a stagger or a
## stun) takes [member VolkovKitData.disruption_percent] off it; enough of
## them and it falls through.
func _contingency_plan() -> BattleAction:
	var skill: AbilityData = move(&"volkov_contingency_plan")
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, owner, owner)
	action.ability = skill
	var hit := BattleAction.Hit.new(owner)
	var percent: int = contingency_percent_now()
	if percent > 0:
		hit.healed = battle.heal(owner, owner.state.get_max_health() * percent / 100)
	if disruptions > 0:
		action.notes.append("%s's plan is off: %s." % [owner.get_display_name(),
				"it only buys him %d%%" % percent])
		action.field_notes.append({"on": owner, "text": "Plan off"})
	disruptions = 0
	action.add_hit(hit)
	action.amount = hit.healed
	var result: BattleAction = battle.finish(action, skill.get_recovery())
	end_cycle()
	return result


## What Contingency Plan would restore now, in percent of the bar.
func contingency_percent_now() -> int:
	return maxi(vk().contingency_percent - vk().disruption_percent * disruptions, vk().contingency_floor_percent)


## Suppression drains SP from whoever he believes hurts him most. Someone
## covering them (I Got You) takes the drain instead.
func _suppression(on: Combatant) -> BattleAction:
	var skill: AbilityData = move(&"volkov_suppression")
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, owner, on)
	action.ability = skill
	var reached: Combatant = battle._intercept(on)
	var hit := BattleAction.Hit.new(reached)
	if reached != on:
		hit.intercepted_for = on
	var drained: int = mini(reached.state.stamina, vk().suppression_drain)
	reached.state.stamina -= drained
	action.add_hit(hit)
	action.notes.append("%s loses %d SP." % [reached.get_display_name(), drained])
	return battle.finish(action, skill.get_recovery())


func _divide_and_conquer(aimed: Array[Combatant]) -> BattleAction:
	var skill: AbilityData = move(&"volkov_divide_and_conquer")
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
		var buffs: Array[StatusEffect] = on.get_buffs().filter(func(e: StatusEffect) -> bool:
				return not e.data.permanent and not e.data.tags.has(VolkovPerception.UNSEEN_TAG))
		if not buffs.is_empty():
			var gone: StatusEffect = buffs[buffs.size() - 1]
			on.remove_status(gone)
			notes.append("%s loses %s." % [on.get_display_name(), gone.data.display_name])
	return _act(&"volkov_no_time", on, notes)


func _field_dressing() -> BattleAction:
	var skill: AbilityData = move(&"volkov_field_dressing")
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, owner, owner)
	action.ability = skill
	var hit := BattleAction.Hit.new(owner)
	hit.healed = battle.heal(owner, owner.state.get_max_health() * vk().field_dressing_percent / 100)
	action.amount = hit.healed
	action.add_hit(hit)
	return battle.finish(action, skill.get_recovery())


## Crack Shot (James, 2026-12-20): "low damage but guaranteed to disable an
## accessory for the rest of the battle". It never misses (Juke still takes
## it: Darius's guarantee is about the next attack, whatever it is). If a
## kit's usual skills already deny it ([method CombatKit.denies_gear_disable],
## Tina's preventive care) the piece stays in play; otherwise it's out until
## the fight ends. Null if the piece isn't worn any more.
func _crack_shot(on: Combatant, piece: String, notes: PackedStringArray) -> BattleAction:
	var slot: int = -1
	for s: int in VolkovPerception.VISIBLE_SLOTS:
		var worn: EquipmentData = on.state.get_equipped(s as EquipmentData.Slot)
		if worn != null and worn.display_name == piece:
			slot = s
	if slot < 0:
		return null
	var skill: AbilityData = move(&"volkov_crack_shot")
	if skill.cooldown_turns > 0:
		owner.cooldowns[skill.id] = skill.cooldown_turns + 1
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, owner, on)
	action.ability = skill
	action.notes.append_array(notes)
	var hit: BattleAction.Hit = battle.strike(action, owner, on, skill, {"single": true})
	if not hit.missed:
		var item: EquipmentData = on.state.get_equipped(slot as EquipmentData.Slot)
		var denier: Combatant = null
		for kit_: CombatKit in battle.get_kits():
			if kit_.denies_gear_disable(on, item, action):
				denier = kit_.owner
				break
		if denier != null:
			action.notes.append("%s got there first: %s stays in play." % [denier.get_display_name(), piece])
			mind.observe([perception.gear_denied(perception.handle_of(on), piece, perception.handle_of(denier))]
					as Array[VolkovObservation])
		else:
			battle.disable_gear(on, slot as EquipmentData.Slot)
			action.notes.append("%s's %s is out for the rest of the fight." % [on.get_display_name(), piece])
	return battle.finish(action, skill.get_recovery())


# ---- II presentation -------------------------------------------------------------

## The turn order if Initiative landed now (the preview shown with it, for
## the player; his mind never sees it).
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


func _harm(c: Combatant) -> int:
	return c.statuses.filter(func(e: StatusEffect) -> bool: return e.data.harmful).size()


# ---- III ---------------------------------------------------------------------

func land(skill: AbilityData, target: Combatant, marks: Array) -> BattleAction:
	_landing = true
	var done: BattleAction = _land(skill, target, marks)
	_landing = false
	return done


func _land(skill: AbilityData, target: Combatant, marks: Array) -> BattleAction:
	var notes := PackedStringArray()
	if skill.is_single_target() and (target == null or target.is_out()):
		# The locked target fell before it landed: he turns on whoever is
		# left (said out loud, never a silent switch).
		var next: Combatant = perception.fighter(mind.repick(perception.scene()))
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
		var next: Combatant = perception.fighter(mind.repick(perception.scene()))
		if next == null:
			return null
		aimed.append(next)
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, owner, aimed[0])
	action.ability = skill
	for on: Combatant in aimed:
		var reached: Combatant = battle._intercept(on)
		var hit: BattleAction.Hit = battle.strike(action, owner, reached, skill,
				{"single": true, "intercepted": reached != on})
		if reached != on:
			hit.intercepted_for = on
	return battle.finish(action, skill.get_recovery())


## III: a heavy blow leaves him recovering, open (ADR 0037).
func recovering_extra(action: BattleAction) -> float:
	if phase == 2 and action.ability != null and action.ability.is_offensive() \
			and action.ability.weight == AbilityData.Weight.HEAVY and action.kind != BattleAction.Kind.WINDUP:
		return vk().iii_recovery_work
	return 0.0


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
	# A prepared party: Tina's preventive care blunts what he throws.
	if on.is_party() and ability != null and ability.is_offensive() and _prepared(on):
		percent -= vk().prepared_percent
	return percent


## Under Tina's preventive care (Scene Safe, I've Seen Worse: prevent-tagged).
static func _prepared(on: Combatant) -> bool:
	return on.statuses.any(func(e: StatusEffect) -> bool: return e.data.tags.has(&"prevent"))


## I · Just Business: his damage can't take anyone below 1 HP.
func fatal_guard(hit: BattleAction.Hit, damage: int) -> int:
	if not phase_data().spares_party or not hit.target.is_party():
		return damage
	var from: Combatant = hit.by if hit.by != null else battle.get_current_actor()
	if from != owner:
		return damage
	hit.survived = true
	return maxi(hit.target.state.health - 1, 0)


# ---- presentation and upkeep (engine side) ---------------------------------------

func on_action(action: BattleAction) -> void:
	super.on_action(action)
	_openings(action)
	var tina: Combatant = _tina()
	for hit: BattleAction.Hit in action.hits:
		# Calculated Risk counters one physical attack, then drops.
		if hit.counter and hit.by == owner:
			var stance: StatusEffect = owner.get_status(&"volkov_calculated_risk")
			if stance != null:
				owner.remove_status(stance)
		if hit.revived and action.actor == tina and phase == 1 and not _watched_tina:
			_watched_tina = true
			action.cut_ins.append(staging_line("Volkov watches Tina get somebody back on their feet."))
	# Follow Through: a miss loses the bonus.
	if action.actor == owner and action.ability != null and action.ability.id == &"volkov_follow_through" \
			and (action.hits.is_empty() or action.hits[0].missed):
		owner.bonus_pending = false
	# Isolation lasts while anyone carries it.
	if phase == 1:
		battle.duos_disabled = battle.get_living_party().any(func(c: Combatant) -> bool:
				return c.statuses.any(func(e: StatusEffect) -> bool: return e.data.tags.has(&"isolation")))
	if phase == 2:
		_composure(action)


## What the party earns by reading him right (balance pass, 2026-12-20):
## - a disruption (buff taken, slow, stagger, stun) weakens I's next
##   Contingency Plan;
## - a slow costs him ground once between his turns;
## - a blow someone steps in front of, and an announced blow that's
##   answered (missed, dodged, guarded, covered, shielded), leave him
##   exposed, and the announced ones push his next turn back;
## - a hit on someone Tina already protected brings her next turn forward.
## All of it follows from what happened on the field; his decisions don't
## read it.
func _openings(action: BattleAction) -> void:
	if owner.is_out():
		return
	if action.actor == owner:
		if action.is_normal():
			_off_balance = false
		_his_blow(action)
		return
	if not action.actor.is_party():
		return
	var was_slowed: bool = _slowed_before
	_slowed_before = owner.has_status(&"slowed")
	for hit: BattleAction.Hit in action.hits:
		if hit.target != owner or hit.missed:
			continue
		var slowed: bool = hit.statuses_added.any(func(st: StatusData) -> bool: return st.id == &"slowed")
		var stunned: bool = hit.statuses_added.any(func(st: StatusData) -> bool: return st.id == &"stunned")
		if phase == 0 and (hit.buff_taken != null or slowed or stunned or hit.staggered):
			disruptions += 1
		# Only a fresh slow costs him ground: refreshing one he's already
		# fighting through doesn't chain (no crowd-control lock).
		if slowed and not was_slowed and not _off_balance and battle.timeline.has(owner):
			_off_balance = true
			battle.shift_turn(owner, vk().off_balance_work)
			action.notes.append("%s loses his footing: his next turn comes later." % owner.get_display_name())
			action.field_notes.append({"on": owner, "text": "Off balance"})


func _his_blow(action: BattleAction) -> void:
	if action.ability == null or not action.ability.is_offensive() or action.kind == BattleAction.Kind.WINDUP:
		return
	var stepped_in: bool = false
	var answered: int = 0
	var aimed: int = 0
	var protected_by_tina: bool = false
	for hit: BattleAction.Hit in action.hits:
		if hit.target == null or not hit.target.is_party():
			continue
		aimed += 1
		if hit.intercepted_for != null:
			stepped_in = true
		# A single marked blow is answered by a response aimed at it (a
		# cover, a guard, a dodge, a miss); party-wide preparation counts
		# against the wide ones.
		var shielded: bool = not action.ability.is_single_target() and _prepared(hit.target)
		if hit.missed or hit.auto_dodged or hit.guarded or hit.intercepted_for != null or shielded:
			answered += 1
		if hit.damage > 0 and (_prepared(hit.target) or hit.target.has_status(&"second_wind")):
			protected_by_tina = true
	if aimed == 0:
		return
	var failed: bool = _landing and answered * 2 >= aimed
	if failed and battle.timeline.has(owner):
		battle.shift_turn(owner, vk().overextend_work)
	# III: an announced blow nobody answered lands clean, and he presses on
	# (a bonus action). Last Resort spends everything he has; never after it.
	var dealt: int = 0
	for hit: BattleAction.Hit in action.hits:
		if hit.target != null and hit.target.is_party():
			dealt += hit.damage
	if _landing and phase == 2 and answered == 0 and dealt > 0 and vk().press_unanswered \
			and action.ability.id != &"volkov_last_resort" and not owner.next_is_bonus:
		owner.bonus_pending = true
		action.notes.append("%s presses the advantage." % owner.get_display_name())
		action.field_notes.append({"on": owner, "text": "Presses"})
	if stepped_in or failed:
		owner.exposed = true
		action.notes.append("%s overcommits: he's open%s." % [owner.get_display_name(),
				", and his next turn comes later" if failed else ""])
		action.field_notes.append({"on": owner, "text": "Open"})
	var tina: Combatant = _tina()
	if protected_by_tina and tina != null and not tina.is_out() and battle.timeline.has(tina):
		battle.shift_turn(tina, -vk().anticipation_work)
		action.notes.append("%s was ready for it: her turn comes sooner." % tina.get_display_name())
		action.field_notes.append({"on": tina, "text": "Ready"})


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


# ---- developer view (never read by his decisions) ---------------------------------

## Lines for the F6 inspector: what he believes, what he weighed last, what
## the gateway kept from him, and how long deciding took.
func explain_mind(top: int = 8) -> PackedStringArray:
	var lines := PackedStringArray()
	if mind == null:
		return lines
	lines.append("  Mind: movement %d, memory %d/%d (%d seen), %d beliefs, last %d us, max %d us" % [phase + 1,
			mind.memory.size(), VolkovMemory.CAPACITY, mind.memory.total, mind.beliefs.size(), mind.last_usec,
			mind.max_usec])
	var beliefs: PackedStringArray = mind.belief_lines()
	for i: int in mini(top, beliefs.size()):
		lines.append("  believes " + beliefs[i])
	for e: Dictionary in mind.trace.slice(maxi(mind.trace.size() - 12, 0)):
		if String(e["kind"]) == "chose":
			lines.append("  chose %s -> %s (%s)" % [e["move"], e["target"], e["why"]])
	var last: Array[Dictionary] = mind.decision.last_candidates
	for c: Dictionary in last.slice(0, 5):
		lines.append("    %6.1f %s -> %s" % [c["utility"], c["move"], mind._name(int(c["target"]))])
	for f: String in perception.filtered.slice(maxi(perception.filtered.size() - 4, 0)):
		lines.append("  kept from him: " + f)
	return lines


## The checklist's report plus his mind's (developer view).
func report() -> Dictionary:
	var out: Dictionary = super.report()
	if mind != null:
		out["mind"] = {"beliefs": mind.belief_lines(), "memory": mind.memory.size(), "seen": mind.memory.total,
				"decisions": mind.decisions, "avg_usec": mind.total_usec / maxi(mind.decisions, 1),
				"max_usec": mind.max_usec, "trace": mind.trace_text()}
	return out


func intent_text() -> String:
	var told: String = super.intent_text()
	if told != "":
		return told
	if heal_next():
		return "Contingency Plan next"
	return ""
