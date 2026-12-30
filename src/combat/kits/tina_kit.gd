class_name TinaKit
extends CombatKit
## Tina during a fight: Triage charges, standing orders and Golden Hour.
##
## Orders react on their own after an incoming action, each once per
## action: Emergency Response (fatal hit: leave the ally at 1 HP) resolves
## first, during the hit; then Stabilize, Clear Head and Keep Moving in the
## priority she set, never spending below the reserve. No interventions
## while she's down. Charges come back after her normal actions (+1, +1
## more for preventing damage or cleansing); reactions never recharge.

var charges: int = 0
var golden: int = 0
var priority: Array[StringName] = []
var enabled: Array[StringName] = []
var reserve: int = 0
## Her turns taken (Long Shift).
var turns: int = 0
## Emergency Response already used on the action resolving now.
var _emergency_used: bool = false
## The First Responder Badge's free Emergency Response is spent.
var _badge_used: bool = false
## Interventions made during the action resolving now, for the message.
var _pending: Array[Dictionary] = []


func kit() -> TinaKitData:
	return data as TinaKitData


func on_battle_start() -> void:
	charges = clampi(kit().start_charges, 0, kit().max_charges)
	golden = clampi(kit().start_golden, 0, kit().golden_marks)
	priority = kit().priority.duplicate()
	enabled = kit().enabled_orders.duplicate()
	reserve = clampi(kit().reserve, 0, kit().max_charges)


func can_act() -> bool:
	return not owner.is_out()


func cost_percent(_ability: AbilityData) -> int:
	return kit().long_shift_cost_percent if turns >= kit().long_shift_after_turns else 100


func item_bonus_percent() -> int:
	return kit().item_bonus_percent


func is_nonlethal() -> bool:
	return kit().nonlethal


## Emergency Response: an otherwise fatal hit on an ally leaves them at 1 HP.
func fatal_guard(hit: BattleAction.Hit, damage: int) -> int:
	var on: Combatant = hit.target
	# Tina's First Responder Badge: the first Emergency Response each battle
	# is free, even at zero charges.
	var free: bool = not _badge_used and owner.passive(&"free_first_emergency") != null
	if not can_act() or on == owner or not on.is_party() or _emergency_used \
			or not enabled.has(&"emergency_response") or (charges < kit().emergency_cost and not free):
		return damage
	_emergency_used = true
	if free:
		_badge_used = true
	else:
		charges -= kit().emergency_cost
	hit.saved_by = owner
	_pending.append({"order": &"emergency_response", "who": on})
	return on.state.health - 1


## Crack Shot (James, 2026-12-20): "it's not a save. it's her usual skillset
## pre-empting and denying crack shot". Her preventive care already on the
## target (a status of hers tagged [member TinaKitData.prevent_tag]: Scene
## Safe, I've Seen Worse) keeps the piece in play. No charges, no reaction.
func denies_gear_disable(on: Combatant, _item: EquipmentData, _action: BattleAction) -> bool:
	if not can_act() or not on.is_party():
		return false
	return on.statuses.any(func(e: StatusEffect) -> bool: return e.data.tags.has(kit().prevent_tag))


func on_action(action: BattleAction) -> void:
	if action.actor != owner or not action.is_normal() or action.kind == BattleAction.Kind.ULTIMATE:
		return
	turns += 1
	var cared: bool = false
	var helped: bool = false
	for hit: BattleAction.Hit in action.hits:
		if hit.target.is_party():
			if hit.statuses_removed > 0:
				cared = true
				helped = true
			if hit.statuses_added.any(func(s: StatusData) -> bool: return s.tags.has(kit().prevent_tag)):
				cared = true
				helped = true
			if hit.healed > 0:
				helped = true
	var gain: int = kit().charges_per_action + (kit().charges_for_care if cared else 0)
	charges = mini(charges + gain, kit().max_charges)
	var phone: PassiveData = owner.passive(&"triage_recharge")
	if phone != null:
		# Only normal recovery rolls, never a bonus charge or a reaction.
		for _point: int in gain:
			if charges >= kit().max_charges:
				break
			if battle.roll(phone.amount):
				charges += 1
				action.notes.append("%s: Triage %d." % [phone.display_name, charges])
	_night_shift(action)
	if helped:
		_mark(action)


## Night Shift: a successful incapacitation (a stun her own action added; a
## boss delay alone never counts) restores one Triage charge, up to three;
## a successful disarm restores 5 SP. Once per action each; counters and
## other reactions never get here.
func _night_shift(action: BattleAction) -> void:
	var incap: PassiveData = owner.passive(&"incap_charge")
	var disarm: PassiveData = owner.passive(&"sp_on_disarm")
	if incap == null and disarm == null:
		return
	var stunned: bool = false
	var disarmed: bool = false
	for hit: BattleAction.Hit in action.hits:
		if hit.counter or hit.source(action) != owner or not hit.target.is_enemy_of(owner):
			continue
		for st: StatusData in hit.statuses_added:
			stunned = stunned or st.stun
			disarmed = disarmed or st.tags.has(&"disarm")
	if stunned and incap != null:
		var cap: int = mini(incap.limit if incap.limit > 0 else kit().max_charges, kit().max_charges)
		if charges < cap:
			charges = mini(charges + incap.amount, cap)
			action.notes.append("%s: Triage %d." % [incap.display_name, charges])
	if disarmed and disarm != null:
		var back: int = owner.state.restore_stamina(disarm.amount)
		if back > 0:
			action.notes.append("%s: +%d SP." % [disarm.display_name, back])


func react(action: BattleAction) -> void:
	var intervened: bool = not _pending.is_empty()
	for done: Dictionary in _pending:
		var who: Combatant = done["who"]
		action.notes.append("Emergency Response: %s holds on at 1 HP." % who.get_display_name())
		var shown: Dictionary = cut_in(owner.get_display_name(),
				kit().exhausted_portrait if charges == 0 else kit().order_portrait, "")
		shown["title"] = "Emergency Response"
		action.cut_ins.append(shown)
	_pending.clear()
	_emergency_used = false
	if can_act():
		for order: StringName in priority:
			if enabled.has(order) and _can_pay(order) and _respond(order, action):
				charges -= kit().cost_of_order(order)
				intervened = true
	if intervened:
		_mark(action)


func _can_pay(order: StringName) -> bool:
	var cost: int = kit().cost_of_order(order)
	return charges >= cost and charges - cost >= reserve


## Runs [param order] if this action triggered it. Returns true if it acted.
func _respond(order: StringName, action: BattleAction) -> bool:
	match order:
		&"stabilize":
			var crossed: bool = false
			for ally: Combatant in battle.get_living_party():
				var before: int = battle.health_at_turn_start(ally)
				if _percent(before, ally) >= kit().stabilize_threshold and _percent(ally.state.health, ally) < kit().stabilize_threshold:
					crossed = true
			if not crossed:
				return false
			var worst: Combatant = null
			for ally: Combatant in battle.get_living_party():
				if _percent(ally.state.health, ally) < kit().stabilize_threshold \
						and (worst == null or _percent(ally.state.health, ally) < _percent(worst.state.health, worst)):
					worst = ally
			var amount: int = worst.state.get_max_health() * kit().stabilize_heal_percent / 100
			amount = amount * (100 + owner.get_stat(&"technique")) / 100
			if owner.gear != null:
				amount += amount * owner.gear.charisma_percent() / 100
			var healed: int = battle.heal(worst, amount)
			if healed > 0:
				action.other_healing.append({"by": owner, "on": worst, "amount": healed})
			action.notes.append("Stabilize: %s recovers %d HP." % [worst.get_display_name(), healed])
			var shown: Dictionary = cut_in(owner.get_display_name(), kit().stabilize_portrait, "")
			shown["title"] = "Stabilize"
			action.cut_ins.append(shown)
			return true
		&"clear_head":
			var cleared := PackedStringArray()
			for hit: BattleAction.Hit in action.hits:
				var on: Combatant = hit.target
				if on.is_party() and not on.is_out() and hit.statuses_added.any(func(s: StatusData) -> bool: return s.stun):
					on.statuses = on.statuses.filter(func(e: StatusEffect) -> bool: return not e.data.stun)
					cleared.append(on.get_display_name())
			if cleared.is_empty():
				return false
			action.notes.append("Clear Head: %s shakes it off." % ", ".join(cleared))
			return true
		&"keep_moving":
			var moved := PackedStringArray()
			for hit: BattleAction.Hit in action.hits:
				var on: Combatant = hit.target
				if on.is_party() and not on.is_out() \
						and hit.statuses_added.any(func(s: StatusData) -> bool: return s.speed_percent < 0):
					on.statuses = on.statuses.filter(func(e: StatusEffect) -> bool:
							return not (e.data.harmful and e.data.speed_percent < 0))
					moved.append(on.get_display_name())
			if moved.is_empty():
				return false
			action.notes.append("Keep Moving: %s back up to speed." % ", ".join(moved))
			return true
	return false


static func _percent(health: int, who: Combatant) -> int:
	return health * 100 / maxi(who.state.get_max_health(), 1)


## One Golden Hour mark per resolved action.
func _mark(action: BattleAction) -> void:
	if golden >= kit().golden_marks or action.has_meta(&"golden_marked"):
		return
	action.set_meta(&"golden_marked", true)
	golden += 1
	action.notes.append("Golden Hour %d/%d." % [golden, kit().golden_marks])


func get_signature() -> Array[KitOption]:
	var options: Array[KitOption] = []
	for order: StringName in _all_orders():
		var on: bool = enabled.has(order)
		var option := KitOption.make("%s: %s (%d)" % [TinaKitData.order_name(order), "on" if on else "off",
				kit().cost_of_order(order)], _order_help(order) + " Free: turn it %s." % ("off" if on else "on"))
		option.free = true
		options.append(option)
	var names := PackedStringArray()
	for order: StringName in priority:
		names.append(TinaKitData.order_name(order))
	var cycle := KitOption.make("Priority: %s" % " > ".join(names),
			"Free: rotate which minor order answers first. Emergency Response always comes first.")
	cycle.free = true
	options.append(cycle)
	var keep := KitOption.make("Reserve: %d for Emergency" % reserve,
			"Free: minor orders won't spend charges below this many.")
	keep.free = true
	options.append(keep)
	return options


## Emergency Response, then the minor orders in priority order.
func _all_orders() -> Array[StringName]:
	var orders: Array[StringName] = [&"emergency_response"]
	orders.append_array(priority)
	return orders


func _order_help(order: StringName) -> String:
	match order:
		&"emergency_response":
			return "Otherwise fatal hit on an ally: leave them at 1 HP. Resolves first."
		&"stabilize":
			return "An ally drops below %d%% HP: heal the most injured." % kit().stabilize_threshold
		&"clear_head":
			return "Stun: remove it before the lost action."
		&"keep_moving":
			return "Speed penalty: clear it and redraw the queue."
	return ""


func use_signature(index: int, _target: Combatant) -> BattleAction:
	var orders: Array[StringName] = _all_orders()
	var action := BattleAction.new(BattleAction.Kind.FREE, owner, owner)
	if index < orders.size():
		var order: StringName = orders[index]
		if enabled.has(order):
			enabled.erase(order)
		else:
			enabled.append(order)
		action.notes.append("%s %s." % [TinaKitData.order_name(order), "on" if enabled.has(order) else "off"])
	elif index == orders.size():
		priority.push_back(priority.pop_front())
		action.notes.append("%s answers first." % TinaKitData.order_name(priority[0]))
	elif index == orders.size() + 1:
		reserve = wrapi(reserve + 1, 0, kit().max_charges + 1)
		action.notes.append("Keeping %d charge%s in reserve." % [reserve, "" if reserve == 1 else "s"])
	else:
		return null
	return action


func meter_text() -> String:
	return "Tri %d%s GH %d/%d" % [charges, ("r%d" % reserve) if reserve > 0 else "", golden, kit().golden_marks]


func describe() -> String:
	return "Triage %d/%d (reserve %d). Golden Hour %d/%d." % [charges, kit().max_charges, reserve,
			golden, kit().golden_marks]


func empty_meter() -> void:
	golden = 0


func ultimate_ready() -> bool:
	return golden >= kit().golden_marks


func why_no_ultimate() -> String:
	if ultimate_ready():
		return ""
	return "%s needs %d more mark%s (healing, cleansing, interventions)." % [kit().ultimate_name,
			kit().golden_marks - golden, "" if kit().golden_marks - golden == 1 else "s"]


## Revive everyone, refill HP, clear debuffs, refill charges; each ally
## survives one fatal hit until their next action. Zero damage.
func run_ultimate(_target: Combatant) -> BattleAction:
	var action := BattleAction.new(BattleAction.Kind.ULTIMATE, owner, null)
	action.title = kit().ultimate_name
	action.effects.append(&"drain_color")
	action.cut_ins.append(cut_in(owner.get_display_name(), kit().golden_portrait, kit().golden_line))
	golden = 0
	charges = kit().max_charges
	for ally: Combatant in battle.party:
		var hit := BattleAction.Hit.new(ally)
		if ally.state.is_defeated():
			battle.revive(ally, ally.state.get_max_health())
			hit.revived = true
			hit.healed = ally.state.health
		else:
			hit.healed = battle.heal(ally, ally.state.get_max_health())
		hit.statuses_removed = ally.clear_statuses(true)
		if kit().golden_status != null and ally.add_status(kit().golden_status, owner):
			hit.statuses_added.append(kit().golden_status)
			if ally == owner:
				# Her own turn ends right after this; keep it to her next one.
				ally.get_status(kit().golden_status.id).turns_left += 1
		action.add_hit(hit)
	return battle.finish(action, TurnTimeline.STANDARD)
