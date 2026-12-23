class_name DariusKit
extends CombatKit
## Darius during a fight: Heat and everything it unlocks.
##
## Resolved once per action: a clean hit on Darius resets Heat; guarded damage
## takes one level; damage over time leaves it alone; a successful attack,
## a dodge or a counter adds one each, a critical one more; capped at 5.
## Someone intercepting for him protects the streak (he isn't hit).

var heat: int = 0
## Set by [method spend_for_tab]: the handoff action gains no Heat.
var tab_spent: bool = false
## His last ordinary damaging skill, for Run It Back.
var last_skill: AbilityData


func kit() -> DariusKitData:
	return data as DariusKitData


func on_battle_start() -> void:
	heat = clampi(kit().start_heat, 0, kit().max_heat)
	# First Come, First Served.
	battle.shift_turn(owner, -kit().opening_advance)


func stat_percent(field: StringName) -> int:
	if field != &"speed":
		return 0
	var percent: int = kit().tier_speed_percent if heat >= 1 else 0
	if owner.state.has_equipment_tag(kit().sneaker_tag) and not owner.is_equipment_disabled():
		percent += kit().sneaker_speed_percent
	return percent


func points(kind: StringName) -> int:
	match kind:
		&"crit":
			return kit().tier_crit_points if heat >= 2 else 0
		&"evasion":
			return kit().tier_evasion_points if heat >= 4 else 0
		&"counter":
			return kit().tier_counter_points if heat >= 4 else 0
	return 0


func basic_attack_bonus() -> int:
	return kit().tier_extra_hit_power if heat >= 3 else 0


func basic_attack_hits() -> int:
	return 2 if heat >= 3 else 1


func damage_percent(_ability: AbilityData, _single: bool) -> int:
	return kit().tier_damage_percent if heat >= 5 else 0


func double_chance() -> int:
	return kit().double_chance


func why_not(ability: AbilityData) -> String:
	match ability.effect:
		&"run_it_back":
			if last_skill == null:
				return "Nothing to run back yet."
		&"final_sale":
			if heat < 1:
				return "No Heat to cash out."
		&"put_on_my_tab":
			if heat < TAB_COST:
				return "Needs Heat %d (%d now)." % [TAB_COST, heat]
	return ""


## Paid in Full's Put It on My Tab: spends exactly three Heat. Voluntary
## spending: Darius's First Chain never refunds it.
const TAB_COST: int = 3


func spend_for_tab() -> void:
	heat = maxi(heat - TAB_COST, 0)
	tab_spent = true


## The Heat bonuses Darius loses by spending three (shown before confirming).
func skill_note(ability: AbilityData) -> String:
	if ability.effect != &"put_on_my_tab" or heat < TAB_COST:
		return ""
	var lost := PackedStringArray()
	for i: int in range(heat - TAB_COST, mini(heat, kit().tier_text.size())):
		lost.append(kit().tier_text[i])
	return "Heat %d -> %d. Loses: %s." % [heat, heat - TAB_COST, ", ".join(lost)]


func resolve_skill(ability: AbilityData) -> AbilityData:
	match ability.effect:
		&"run_it_back":
			if last_skill != null:
				var repeat: AbilityData = last_skill.duplicate() as AbilityData
				repeat.power_percent = last_skill.power_percent * (100 + kit().run_it_back_bonus) / 100
				repeat.opening_power_percent = 0
				return repeat
		&"final_sale":
			var sale: AbilityData = ability.duplicate() as AbilityData
			sale.power_percent = kit().final_sale_base_power + kit().final_sale_heat_power * heat
			sale.hits = clampi(heat + 1, 1, 12)
			sale.never_misses = true
			return sale
	return ability


## Running on Fumes (ADR 0037): faster ATB the lower his HP, capped, and
## only below the threshold. Never heals, never prevents a knockout.
func atb_rate_percent() -> int:
	var max_health: int = owner.state.get_max_health()
	if owner.is_out() or max_health <= 0:
		return 0
	var percent: int = owner.state.health * 100 / max_health
	var top: int = kit().fumes_threshold_percent
	if percent >= top:
		return 0
	var floor_: int = mini(kit().fumes_floor_percent, top - 1)
	if percent <= floor_:
		return kit().fumes_max_percent
	return kit().fumes_max_percent * (top - percent) / (top - floor_)


## Easy Money (ADR 0037): more damage on an enemy that is vulnerable now.
func strike_percent(on: Combatant, _ability: AbilityData, _opts: Dictionary) -> int:
	if on != null and on.is_enemy_of(owner) and battle.is_vulnerable(on):
		return kit().easy_money_percent
	return 0


## Always Be Closing (ADR 0037): a knockout by his own action brings his
## next turn closer, once per action. Bounded: it can't make him ready at
## once, and a bonus action can't grant another.
func _always_be_closing(action: BattleAction) -> void:
	if action.actor != owner or owner.is_out() or not action.is_normal():
		return
	if not action.knocked_out.any(func(c: Combatant) -> bool: return c.is_enemy_of(owner)):
		return
	var moved: float = battle.shift_turn(owner, -float(kit().closing_refund_work))
	if moved < 0.0:
		action.notes.append("Always Be Closing: %s is right back." % owner.get_display_name())


func on_action(action: BattleAction) -> void:
	_always_be_closing(action)
	if action.kind == BattleAction.Kind.ULTIMATE and action.actor == owner:
		return
	if action.actor == owner and action.ability != null and action.ability.effect == &"final_sale":
		heat = 0
		action.notes.append("Heat cashed out.")
		return
	if action.actor == owner and action.ability != null and action.ability.effect == &"put_on_my_tab":
		if tab_spent:
			action.notes.append("Heat %d." % heat)
		tab_spent = false
		_remember(action)
		return
	var clean: bool = false
	var guarded: bool = false
	var attacked: bool = false
	var critical: bool = false
	var dodged: bool = false
	var countered: bool = false
	for hit: BattleAction.Hit in action.hits:
		var from: Combatant = hit.source(action)
		if hit.target == owner and from.is_enemy_of(owner):
			if hit.missed:
				dodged = true
			elif hit.damage > 0 and hit.guarded:
				guarded = true
			elif hit.damage > 0:
				clean = true
		elif from == owner and hit.target.is_enemy_of(owner) and not hit.missed and hit.damage > 0:
			if hit.counter:
				countered = true
			elif action.actor == owner:
				attacked = true
			if hit.critical:
				critical = true
	var before: int = heat
	if clean:
		# Darius's First Chain: keep half, rounded down.
		heat = heat / 2 if owner.passive(&"keep_half_heat") != null else 0
	else:
		# Jamaica Avenue Exclusive: one more on a critical.
		var gain: int = int(attacked) + int(dodged) + int(countered) + int(critical) \
				+ (owner.passive_amount(&"heat_on_crit") if critical else 0)
		heat = clampi(heat - int(guarded) + gain, 0, kit().max_heat)
	if heat != before:
		action.notes.append("Heat %d." % heat)
	_remember(action)


func _remember(action: BattleAction) -> void:
	if action.actor != owner or action.kind != BattleAction.Kind.SPECIAL or action.bonus:
		return
	var skill: AbilityData = action.ability
	if skill == null or skill.power_percent <= 0 or skill.tags.has(&"finisher") \
			or skill.effect in [&"run_it_back", &"final_sale"]:
		return
	last_skill = skill


func get_signature() -> Array[KitOption]:
	var option := KitOption.make("Heat check  %d/%d" % [heat, kit().max_heat], _heat_report())
	option.free = true
	var options: Array[KitOption] = [option]
	if kit().juke_status != null:
		var juke := KitOption.make("Juke  %d Heat" % kit().juke_cost,
				"Spend %d Heat and this turn: the next attack aimed at Darius misses." % kit().juke_cost)
		var why: String = why_not_juke()
		if why != "":
			juke.enabled = false
			juke.why = why
		options.append(juke)
	return options


func why_not_juke() -> String:
	if heat < kit().juke_cost:
		return "Needs Heat %d (%d now)." % [kit().juke_cost, heat]
	if owner.has_status(kit().juke_status.id):
		return "Already set to juke the next one."
	return ""


func use_signature(index: int, _target: Combatant) -> BattleAction:
	var action := BattleAction.new(BattleAction.Kind.FREE, owner, owner)
	if index == 1 and kit().juke_status != null:
		if why_not_juke() != "":
			return null
		# A Heat Action that takes his turn (James, 2026-12-20).
		heat -= kit().juke_cost
		owner.add_status(kit().juke_status, owner)
		var turn := BattleAction.new(BattleAction.Kind.SPECIAL, owner, owner)
		turn.title = "Juke"
		turn.notes.append("Juke: Heat %d." % heat)
		return battle.finish(turn, kit().juke_recovery)
	action.notes.append(_heat_report())
	return action


func _heat_report() -> String:
	var active := PackedStringArray()
	for i: int in mini(heat, kit().tier_text.size()):
		active.append(kit().tier_text[i])
	var look: String = kit().tier_look[heat] if heat < kit().tier_look.size() else ""
	return "Heat %d/%d (%s). %s. Clean hit resets it; guarded damage costs one." % [heat, kit().max_heat,
			look, ", ".join(active) if not active.is_empty() else "No bonuses yet"]


func meter_text() -> String:
	return "Heat %d" % heat


func describe() -> String:
	return _heat_report()


func empty_meter() -> void:
	heat = 0


func ultimate_ready() -> bool:
	return heat >= kit().max_heat


func why_no_ultimate() -> String:
	if ultimate_ready():
		return ""
	return "%s needs Heat %d (%d now)." % [kit().ultimate_name, kit().max_heat, heat]


func ultimate_target() -> int:
	return AbilityData.Target.ENEMY


## The chain handoff, a routine drawn from his moves (total power fixed,
## most of it on the chosen enemy, spare hits spread over the others; a lone
## enemy takes it all), then the scuff: one more hit, always critical.
## Heat back to 0.
func run_ultimate(target: Combatant) -> BattleAction:
	var action := BattleAction.new(BattleAction.Kind.ULTIMATE, owner, target)
	action.title = kit().ultimate_name
	heat = 0
	# Paid in Full: before the beat drops, he tightens the tape.
	var tape: PassiveData = owner.passive(&"ultimate_note")
	if tape != null:
		action.notes.append(tape.description)
		if tape.limit > 0 and not story_flag(&"seen_paid_in_full_tape"):
			action.callouts.append(owner.get_display_name().to_upper())
			set_story_flag(&"seen_paid_in_full_tape")
	var holder: Combatant = null
	for member: Combatant in battle.party:
		if member.state.data.id == kit().chain_holder and member != owner and not member.is_out():
			holder = member
	if holder != null:
		action.cut_ins.append(cut_in(owner.get_display_name(), kit().hot_portrait, kit().handoff_line))
	else:
		action.notes.append(kit().pocket_note)
	var moves: Array[AbilityData] = owner.get_skills().filter(
			func(a: AbilityData) -> bool: return a.power_percent > 0)
	var count: int = maxi(moves.size(), 1)
	var others: Array[Combatant] = battle.get_living_enemies().filter(func(c: Combatant) -> bool: return c != target)
	var focus: int = count if others.is_empty() else maxi(count * kit().emg_focus_percent / 100, 1)
	var per_hit: int = maxi(kit().emg_total_power / count, 1)
	# Hits per enemy; each enemy's share is worked out once, then divided.
	var shares: Dictionary[Combatant, int] = {}
	for i: int in count:
		var on: Combatant = target if i < focus or others.is_empty() else others[(i - focus) % others.size()]
		shares[on] = shares.get(on, 0) + 1
	for move: AbilityData in moves:
		action.callouts.append(move.display_name)
	for on: Combatant in shares:
		var foe: Combatant = on if not on.is_out() else _any_foe(target)
		if foe == null:
			break
		var routine := AbilityData.new()
		routine.display_name = kit().ultimate_name
		routine.power_percent = per_hit * shares[on]
		routine.hits = clampi(shares[on], 1, 12)
		routine.never_misses = true
		routine.tags.assign(Battle.BASIC_TAGS)
		battle.strike(action, owner, foe, routine, {"single": false})
	action.cut_ins.append(cut_in(owner.get_display_name(), kit().scuff_portrait, kit().scuff_line))
	var last: Combatant = target if not target.is_out() else _any_foe(target)
	if last != null:
		var scuff := AbilityData.new()
		scuff.display_name = "Scuff"
		scuff.power_percent = kit().scuff_power
		scuff.never_misses = true
		scuff.always_crit = true
		battle.strike(action, owner, last, scuff, {"single": true})
	action.effects.append(&"flash")
	return battle.finish(action, TurnTimeline.STANDARD)


func _any_foe(prefer: Combatant) -> Combatant:
	if prefer != null and not prefer.is_out():
		return prefer
	var foes: Array[Combatant] = battle.get_living_enemies()
	return foes[0] if not foes.is_empty() else null
