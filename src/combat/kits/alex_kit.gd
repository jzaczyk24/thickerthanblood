class_name AlexKit
extends CombatKit
## Alex during a fight: Influence, contact cooldowns and Everybody Eats.
##
## +1 Influence for a successful command, assist or negotiation, +2 for the
## first successful buff theft; one award per action, nothing for calls or
## Everybody Eats. Calls cost 1-3 Influence and cool down for 2-4 Alex
## turns, counted at the start of each of his turns.

var influence: int = 0
## Contact id -> Alex turns left before it can be called again.
var cooldowns: Dictionary[StringName, int] = {}
var stole_buff: bool = false
## After the funeral, the first call got an answer.
var answered: bool = false


## The International's discount went on an earlier call this fight.
var _discount_used: bool = false


func kit() -> AlexKitData:
	return data as AlexKitData


func on_battle_start() -> void:
	influence = clampi(kit().start_influence, 0, kit().max_influence)
	# Ettore's Signet Ring: start at full Influence.
	if owner.passive(&"full_influence") != null:
		influence = kit().max_influence


## Influence [param contact] costs now: The International takes one off
## Alex's first call of the fight, never below zero.
func cost_of_call(contact: ContactData) -> int:
	var off: int = 0 if _discount_used else owner.passive_amount(&"first_call_discount")
	return maxi(contact.influence_cost - off, 0)


func on_turn_start() -> void:
	for id_: StringName in cooldowns.keys():
		cooldowns[id_] = maxi(cooldowns[id_] - 1, 0)


func get_cooldown(contact: ContactData) -> int:
	return cooldowns.get(contact.id, 0)


func on_action(action: BattleAction) -> void:
	_im_here(action)
	if action.actor != owner or action.kind != BattleAction.Kind.SPECIAL or action.ability == null:
		return
	var landed: bool = action.hits.any(func(h: BattleAction.Hit) -> bool: return h.landed())
	if not landed:
		return
	var gain: int = 0
	if action.hits.any(func(h: BattleAction.Hit) -> bool: return h.buff_taken != null) and not stole_buff:
		stole_buff = true
		gain = kit().first_theft_award
	elif action.ability.tags.any(func(t: StringName) -> bool: return kit().award_tags.has(t)):
		gain = kit().award
	if gain > 0 and influence < kit().max_influence:
		influence = mini(influence + gain, kit().max_influence)
		action.notes.append("Influence %d/%d." % [influence, kit().max_influence])


## The Walking Stick's I'm Here: if Alex took the hit he chose to cover
## (with Guard), one Influence and the contact he named ticks down one Alex
## turn, never below zero. A miss spends the cover and earns nothing. Never
## for Ettore's Watch. Once per action.
func _im_here(action: BattleAction) -> void:
	if not owner.guard_cover:
		return
	for hit: BattleAction.Hit in action.hits:
		if hit.target != owner or hit.intercepted_for == null or hit.by_watch:
			continue
		owner.guard_cover = false
		if hit.missed:
			return
		if influence < kit().max_influence:
			influence += 1
		var note: String = "I'm Here: Influence %d/%d." % [influence, kit().max_influence]
		var contacts: Array[ContactData] = kit().get_equipped()
		var pick: int = owner.guard_contact
		if pick >= 0 and pick < contacts.size() and get_cooldown(contacts[pick]) > 0:
			var contact: ContactData = contacts[pick]
			cooldowns[contact.id] = maxi(cooldowns[contact.id] - 1, 0)
			note += " %s %s." % [contact.contact_name,
					"ready" if cooldowns[contact.id] == 0 else "%d more" % cooldowns[contact.id]]
		action.notes.append(note)
		return


## The contacts still cooling, for the guard's phonebook pick: index into
## [method AlexKitData.get_equipped] -> turns left.
func get_cooling() -> Dictionary[int, int]:
	var cooling: Dictionary[int, int] = {}
	var contacts: Array[ContactData] = kit().get_equipped()
	for i: int in contacts.size():
		if get_cooldown(contacts[i]) > 0:
			cooling[i] = get_cooldown(contacts[i])
	return cooling


func get_signature() -> Array[KitOption]:
	var options: Array[KitOption] = []
	for contact: ContactData in kit().get_equipped():
		var call: AbilityData = contact.ability
		var cooling: int = get_cooldown(contact)
		var cost: int = cost_of_call(contact)
		var label: String = "%s  %d Inf" % [call.display_name, cost]
		if cost < contact.influence_cost:
			label += " (was %d)" % contact.influence_cost
		if cooling > 0:
			label += "  (%d)" % cooling
		# The cost is on the row itself, and in the shortfall when there is one.
		var info: String = "%s (%s): %s Cooldown %d Alex turns." % [
				call.display_name, contact.contact_name, call.description, contact.cooldown]
		var option := KitOption.make(label, info)
		option.target = call.target
		option.ability = call
		# Every restriction that applies, and "Ready" only when none does.
		var blocked := PackedStringArray()
		if influence < cost:
			blocked.append(_short_of_influence(cost))
		if cooling > 0:
			blocked.append("Available in %d Alex turn%s." % [cooling, "" if cooling == 1 else "s"])
		if battle.get_targets(call).is_empty():
			blocked.append("Nobody to send them after.")
		option.enabled = blocked.is_empty()
		option.why = " ".join(blocked)
		if option.enabled:
			option.detail += " Ready."
		options.append(option)
	return options


func use_signature(index: int, target: Combatant) -> BattleAction:
	var contacts: Array[ContactData] = kit().get_equipped()
	if index < 0 or index >= contacts.size():
		return null
	var contact: ContactData = contacts[index]
	var cost: int = cost_of_call(contact)
	if get_cooldown(contact) > 0 or influence < cost:
		return null
	influence -= cost
	if cost < contact.influence_cost:
		_discount_used = true
	cooldowns[contact.id] = contact.cooldown
	# A charged call was made, and said, when the charge began.
	var lines: Array[Dictionary] = []
	if not battle.is_running_charge():
		lines = _opening(contact)
	return battle._run_skill(owner, contact.ability, target, {
		"free": true, "kind": BattleAction.Kind.CALL, "title": contact.contact_name, "cut_ins": lines,
		"notes": PackedStringArray(["Influence %d/%d." % [influence, kit().max_influence]]),
	})


## A call with a charge is on the phone now and pays, cools and lands when
## the charge is done.
func on_charge(ability: AbilityData) -> Array[Dictionary]:
	var contact: ContactData = contact_of(ability)
	return _opening(contact) if contact != null else ([] as Array[Dictionary])


## The contact whose call is [param ability], or null.
func contact_of(ability: AbilityData) -> ContactData:
	if ability != null:
		for contact: ContactData in kit().contacts:
			if contact.ability != null and contact.ability.id == ability.id:
				return contact
	return null


## What's said on the phone: the same opening every call, until after the
## funeral, when the first call gets an answer and later ones need none.
func _opening(contact: ContactData) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	if not kit().after_funeral:
		lines.append(cut_in(owner.get_display_name(), kit().call_portrait, kit().before_funeral_line))
	elif not answered:
		answered = true
		lines.append(cut_in(owner.get_display_name(), kit().call_portrait, kit().after_funeral_line))
		lines.append(cut_in(contact.contact_name, null, kit().answer_line))
	return lines


func meter_text() -> String:
	return "Inf %d/%d" % [influence, kit().max_influence]


func describe() -> String:
	var cooling := PackedStringArray()
	for contact: ContactData in kit().get_equipped():
		if get_cooldown(contact) > 0:
			cooling.append("%s %d" % [contact.ability.display_name, get_cooldown(contact)])
	return "Influence %d/%d.%s" % [influence, kit().max_influence,
			(" Cooling: " + ", ".join(cooling) + ".") if not cooling.is_empty() else ""]


func empty_meter() -> void:
	influence = 0


func ultimate_ready() -> bool:
	return influence >= kit().max_influence


func why_no_ultimate() -> String:
	if ultimate_ready():
		return ""
	return _short_of_influence(kit().max_influence)


func _short_of_influence(needed: int) -> String:
	return "Requires %d Influence. Available %d." % [needed, influence]


## The whole roster, cooling contacts included, as one area attack, one
## party heal and one stat boost, scaled by relationship progress. Clears
## cooldowns. No Influence from this.
func run_ultimate(_target: Combatant) -> BattleAction:
	var action := BattleAction.new(BattleAction.Kind.ULTIMATE, owner, null)
	action.title = kit().ultimate_name
	action.cut_ins.append(cut_in(owner.get_display_name(), kit().eats_portrait, kit().eats_line))
	# The Walking Stick: the cane against the wall, the phone in his pocket.
	var stick: PassiveData = owner.passive(&"ultimate_note")
	if stick != null:
		for line: String in stick.description.split("\n", false):
			action.cut_ins.append(cut_in("", null, line))
	var power: int = 0
	var heal_percent: int = 0
	for contact: ContactData in kit().get_equipped():
		var banner: Dictionary = cut_in("", null, "%s: %s" % [contact.contact_name, contact.ability.display_name])
		banner["contact"] = contact
		action.cut_ins.append(banner)
		power += contact.eats_power
		heal_percent += contact.eats_heal
	var scale: int = maxi(kit().relationship_percent, 0)
	power = power * scale / 100
	heal_percent = mini(heal_percent * scale / 100, 100)
	influence = 0
	cooldowns.clear()
	var move := AbilityData.new()
	move.display_name = kit().ultimate_name
	move.power_percent = maxi(power, 1)
	move.never_misses = true
	move.tags.assign([&"call"])
	for foe: Combatant in battle.get_living_enemies():
		battle.strike(action, owner, foe, move, {"single": false})
	for ally: Combatant in battle.get_living_party():
		var hit := BattleAction.Hit.new(ally)
		var healing: int = ally.state.get_max_health() * heal_percent / 100
		if owner.gear != null:
			healing += healing * owner.gear.charisma_percent() / 100
		hit.healed = battle.heal(ally, healing)
		if kit().eats_boost != null and ally.add_status(kit().eats_boost, owner):
			hit.statuses_added.append(kit().eats_boost)
		action.add_hit(hit)
	action.effects.append(&"convoy")
	return battle.finish(action, TurnTimeline.STANDARD)
