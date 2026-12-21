class_name Duos
extends RefCounted
## Pair attacks and Thicker Than Blood (docs/COMBAT_DESIGN.md,
## "Relationships"; ADR 0017). Stateless helpers over a [Battle].
##
## A duo spends the initiator's turn and delays the partner by
## [constant PARTNER_DELAY] work. Both must be standing and able to act.
## Once per pair per encounter. Unlocked by the pair's relationship arc
## ([Progression]). Thicker Than Blood needs all six arcs complete, all four
## conscious and every ultimate ready, and empties all four meters.

const PARTNER_DELAY: float = 35.0
const CREW: Array[StringName] = [&"player", &"alex", &"darius", &"tina"]
const GOT_YOUR_BACK_COUNTER: String = "res://data/statuses/kits/knock_it_off.tres"
const PROTECTION: String = "res://data/statuses/kits/golden_hour.tres"
## The four parts, in order (the design's sequence, as stage banners).
const TTB_BEATS: PackedStringArray = ["Alex calls backup.", "Tina prepares the crew.", "Darius opens.", "Sergio finishes."]
const TTB_OPEN_POWER: int = 300
const TTB_FINISH_POWER: int = 1200
const TTB_NAME: String = "Thicker Than Blood"
## Frequent Flyer's exchange, as written in the design.
const FLYER_LINES: Array[Array] = [["Tina", "I’m not taking you to the hospital again."],
	["Darius", "You say that every time."], ["Tina", "AND YET."]]


static func _id(c: Combatant) -> StringName:
	return c.state.data.id


static func _member(battle: Battle, character: StringName) -> Combatant:
	for c: Combatant in battle.party:
		if _id(c) == character:
			return c
	return null


static func _able(c: Combatant) -> bool:
	return c != null and not c.is_out() and not c.is_stunned() and not c.is_incapacitated()


## Pair attacks the current actor could start: {"bond": BondData, "ability":
## AbilityData, "partner": Combatant, "why": String ("" if usable)}. Only
## arcs that have unlocked their duo are listed.
static func options(battle: Battle) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var actor: Combatant = battle.get_current_actor()
	if battle.progression == null or actor == null or not actor.is_party():
		return out
	for bond: BondData in Progression.get_bonds():
		if not bond.has_member(_id(actor)) or not battle.progression.duo_unlocked(bond):
			continue
		var partner: Combatant = _member(battle, bond.partner_of(_id(actor)))
		if partner == null:
			continue
		out.append({"bond": bond, "ability": bond.get_duo(), "partner": partner, "why": why_not(battle, bond)})
	return out


static func why_not(battle: Battle, bond: BondData) -> String:
	var actor: Combatant = battle.get_current_actor()
	if battle.progression == null or not battle.progression.duo_unlocked(bond):
		return "Not unlocked yet."
	if battle.duos_used.has(bond.id):
		return "Already used this fight."
	if battle.duos_disabled:
		return "Isolated: no pair attacks right now."
	var partner: Combatant = _member(battle, bond.partner_of(_id(actor)))
	if not _able(partner):
		return "%s can't act." % (partner.get_display_name() if partner != null else "The partner")
	if actor.is_sealed():
		return "Sealed."
	if targets(battle, bond).is_empty() and bond.get_duo().is_single_target():
		return "No target."
	return ""


static func targets(battle: Battle, bond: BondData) -> Array[Combatant]:
	var move: AbilityData = bond.get_duo()
	return battle.targets_for(battle.get_current_actor(), move.target) if move.is_single_target() else [] as Array[Combatant]


static func use(battle: Battle, bond_id: StringName, target: Combatant = null) -> BattleAction:
	var bond: BondData = Progression.find_bond(bond_id)
	if bond == null or why_not(battle, bond) != "":
		return null
	var actor: Combatant = battle.get_current_actor()
	var partner: Combatant = _member(battle, bond.partner_of(_id(actor)))
	var move: AbilityData = bond.get_duo()
	if move.is_single_target():
		var valid: Array[Combatant] = targets(battle, bond)
		if target == null or not valid.has(target):
			target = valid[0]
	battle.duos_used[bond.id] = true
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, actor, target)
	action.ability = move
	action.title = move.display_name
	# Two people visibly moving together (what an observer can see).
	action.set_meta(&"duo_partner", partner)
	action.notes.append("%s and %s: %s." % [actor.get_display_name(), partner.get_display_name(), move.display_name])
	var sergio: Combatant = _member(battle, &"player")
	var darius: Combatant = _member(battle, &"darius")
	var tina: Combatant = _member(battle, &"tina")
	match move.effect:
		&"since_90":
			battle.strike(action, actor, target, move)
			if not target.is_out():
				battle.strike(action, partner, target, move)
		&"loose_wire":
			battle.strike(action, sergio, target, move)
		&"got_your_back":
			var hit := BattleAction.Hit.new(target)
			hit.healed = battle.heal(target, target.state.get_max_health() * move.heal_percent / 100)
			if target != sergio:
				sergio.covering = target
				action.notes.append("%s has %s's back." % [sergio.get_display_name(), target.get_display_name()])
			var counter: StatusData = load(GOT_YOUR_BACK_COUNTER) as StatusData
			if counter != null and sergio.add_status(counter, tina):
				hit.statuses_added.append(counter)
			action.add_hit(hit)
		&"supply_and_demand":
			var hit: BattleAction.Hit = battle.strike(action, actor, target, move)
			if not hit.missed:
				battle.loot(actor, target, hit)
		&"old_friends":
			for ally: Combatant in battle.get_living_party():
				var hit := BattleAction.Hit.new(ally)
				hit.healed = battle.heal(ally, ally.state.get_max_health() * move.heal_percent / 100)
				hit.stamina = ally.state.restore_stamina(move.restore_stamina)
				if ally != actor and ally != partner:
					hit.work_shift = battle.shift_turn(ally, move.shift_work)
				action.add_hit(hit)
		&"frequent_flyer":
			for line: Array in FLYER_LINES:
				action.cut_ins.append(CombatKit.cut_in(line[0], null, line[1]))
			battle.strike(action, darius, target, move)
			# Lasts until Darius's next action: one more than the tick at the end of this turn.
			var cover: StatusData = (load(PROTECTION) as StatusData).duplicate() as StatusData
			cover.duration += 1
			if not darius.is_out():
				darius.add_status(cover, tina)
				action.notes.append("%s keeps an eye on %s." % [tina.get_display_name(), darius.get_display_name()])
	var delay: float = battle.shift_turn(partner, PARTNER_DELAY)
	action.notes.append("%s is delayed (%d)." % [partner.get_display_name(), roundi(delay)])
	return battle.finish(action, move.get_recovery())


# ---- Thicker Than Blood -----------------------------------------------------------

static func ttb_why_not(battle: Battle) -> String:
	if battle.progression == null or not battle.progression.all_complete():
		return "Complete all six relationship arcs."
	var actor: Combatant = battle.get_current_actor()
	if actor == null or not actor.is_party() or not CREW.has(_id(actor)):
		return "Only the crew."
	for character: StringName in CREW:
		var c: Combatant = _member(battle, character)
		if c == null:
			return "All four must be in the fight."
		if c.is_out() or c.is_stunned() or c.is_incapacitated():
			return "%s must be conscious." % c.get_display_name()
		if c.kit == null or not c.kit.ultimate_ready():
			return "%s's ultimate isn't ready." % c.get_display_name()
	if battle.duos_disabled:
		return "Isolated."
	return ""


## The four-person finish on [param target]: Alex calls backup, Tina
## prepares the crew, Darius opens, Sergio finishes. Empties all four meters.
static func use_ttb(battle: Battle, target: Combatant = null) -> BattleAction:
	if ttb_why_not(battle) != "":
		return null
	var foes: Array[Combatant] = battle.get_living_enemies()
	if target == null or not foes.has(target):
		target = foes[0]
	var actor: Combatant = battle.get_current_actor()
	var action := BattleAction.new(BattleAction.Kind.ULTIMATE, actor, target)
	action.title = TTB_NAME
	for c: Combatant in battle.party:
		if CREW.has(_id(c)):
			c.kit.empty_meter()
	for beat: String in TTB_BEATS:
		action.cut_ins.append(CombatKit.cut_in("", null, beat))
	var open := AbilityData.new()
	open.id = &"ttb_open"
	open.display_name = TTB_NAME
	open.power_percent = TTB_OPEN_POWER
	open.never_misses = true
	open.counterable = false
	var finish: AbilityData = open.duplicate() as AbilityData
	finish.id = &"ttb_finish"
	finish.power_percent = TTB_FINISH_POWER
	finish.always_crit = true
	# Party recovery first (Tina prepares the crew), then the hits.
	for ally: Combatant in battle.party:
		if ally.is_out():
			continue
		var hit := BattleAction.Hit.new(ally)
		hit.healed = battle.heal(ally, ally.state.get_max_health())
		hit.stamina = ally.state.restore_stamina(ally.state.get_max_stamina())
		action.add_hit(hit)
	var darius: Combatant = _member(battle, &"darius")
	for foe: Combatant in foes:
		if not foe.is_out():
			battle.strike(action, darius, foe, open, {"never_miss": true})
	if not target.is_out():
		battle.strike(action, _member(battle, &"player"), target, finish, {"never_miss": true, "force_crit": true})
	return battle.finish(action, TurnTimeline.HEAVY)
