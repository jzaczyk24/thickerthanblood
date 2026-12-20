class_name Firearms
extends RefCounted
## Firearm escalation and Tina's Taser for one fight (docs/COMBAT_DESIGN.md,
## "Firearms and escalation"; ADR 0015). Owned by [Battle].
##
## One shared encounter state: Unarmed, then Threatened when the first
## handgun clears its holster (one 50/50 morale coin for the whole
## encounter, against the side that didn't draw), then Shots Fired when the
## first shot leaves the barrel, even on a miss: everyone still standing
## with a holstered handgun draws for free, keeping their queue position.
## Draw, Fire, Reload and Holster are full turns. A newly readied enemy
## handgun can't fire until the party has made one actionable decision.
## Holstering, disarms, knockouts and phases never undo the state or reroll.
## The Taser never touches escalation.

enum State { UNARMED, THREATENED, SHOTS_FIRED }
enum Morale { NONE, PANIC, RESOLVE }

## Taser moves Tina alone may use (Sergio learns only the basic one).
const ADVANCED: Array[StringName] = [&"drop_it", &"contact_stun", &"stay_down"]
const TASER_MOVES: String = "res://data/abilities/taser/"
const AMMO: String = "res://data/items/handgun_rounds.tres"
const CARTRIDGES: String = "res://data/items/taser_cartridge.tres"
const STUNNED: String = "res://data/statuses/weapons/stunned.tres"
const TASED: String = "res://data/statuses/weapons/tased.tres"
const DISARMED: String = "res://data/statuses/weapons/disarmed.tres"

var battle: Battle
var rules: FirearmRules
var state: State = State.UNARMED
var morale: Morale = Morale.NONE
## Who drew first, and whether that was the party.
var first_drawer: Combatant = null
var party_drew_first: bool = false
## Actionable party decisions so far (normal party actions, not lost turns).
var party_decisions: int = 0
## Set before the first draw to fix the coin (tests, the lab).
var forced_morale: Morale = Morale.NONE
## Escalation rolls for tests and the lab: -1 roll, 0 a prompted enemy
## never draws, 1 it always draws.
var forced_draw: int = -1
## The encounter's lean toward a shootout, in percent (EncounterData.escalation).
var escalation_bias: int = 0
## Enemy -> the highest fear band it has already rolled in.
var _rolled_band: Dictionary = {}
## Enemy -> its last escalation roll, for the inspector: draw_odds() plus
## "drew" (bool) and "turn".
var draw_reports: Dictionary = {}


func _init(owner_battle: Battle) -> void:
	battle = owner_battle
	rules = FirearmRules.get_rules()


func start() -> void:
	for enemy: Combatant in battle.enemies:
		if enemy.state.data.carries_handgun:
			enemy.enemy_rounds = rules.capacity


static func state_name(which: State) -> String:
	return ["Unarmed", "Threatened", "Shots Fired"][which]


static func morale_name(which: Morale) -> String:
	return ["", "Panic", "Resolve"][which]


## The escalation line for the screen: "THREATENED · Panic (party drew)".
func describe() -> String:
	var text: String = state_name(state).to_upper()
	if morale != Morale.NONE:
		text += " · %s (%s drew first)" % [morale_name(morale), "party" if party_drew_first else "enemy"]
	return text


# ---- the party's holster menu -----------------------------------------------

## What [param by] can do with the Holster slot now: draw, fire, reload,
## holster, and the Taser moves. Each option's [member KitOption.ability]
## carries its id in [member AbilityData.effect].
func get_options(by: Combatant) -> Array[KitOption]:
	var options: Array[KitOption] = []
	var gun: EquipmentData = by.state.get_handgun()
	var taser: EquipmentData = by.state.get_taser()
	if gun != null:
		if by.in_hand != &"handgun":
			options.append(_option(&"draw", "Draw %s" % gun.display_name, -1, _why_draw(by),
					"Full turn. %s" % (_draw_warning() if state == State.UNARMED else "Clears the holster.")))
		else:
			options.append(_option(&"fire", "Fire  (%d/%d)" % [by.get_rounds(), rules.capacity],
					AbilityData.Target.ENEMY, why_cannot_fire(by), "Full turn. One round."))
			options.append(_option(&"holster", "Holster", -1, "", "Full turn. The encounter stays %s." % state_name(state)))
		options.append(_option(&"reload", "Reload  (%d in the bag)" % _count(AMMO), -1, _why_reload(by),
				"Full turn. Fills to %d from the party's rounds." % rules.capacity))
	elif taser != null:
		if by.in_hand != &"taser":
			options.append(_option(&"draw_taser", "Draw Taser", -1, "", "Full turn. Doesn't change the encounter."))
		else:
			for id_: StringName in [&"ride_the_lightning", &"drop_it", &"contact_stun", &"stay_down"]:
				var move: AbilityData = taser_move(id_)
				if move == null:
					continue
				options.append(_option(id_, "%s%s" % [move.display_name,
						"  (%d)" % by.state.taser_cartridges if id_ in [&"ride_the_lightning", &"drop_it"] else ""],
						AbilityData.Target.ENEMY, why_not_taser(by, id_), move.description))
			options.append(_option(&"holster", "Holster", -1, "", "Full turn."))
		options.append(_option(&"reload_taser", "Reload  (%d cartridges in the bag)" % _count(CARTRIDGES), -1,
				_why_reload_taser(by), "Full turn. Fills to %d." % rules.taser_capacity))
	return options


func _option(id_: StringName, label: String, target: int, why: String, detail: String) -> KitOption:
	var option := KitOption.make(label, detail, why == "", why)
	option.target = target
	var tag := AbilityData.new()
	tag.effect = id_
	tag.display_name = label
	tag.target = AbilityData.Target.ENEMY if target >= 0 else AbilityData.Target.SELF
	tag.power_percent = 0
	option.ability = tag
	return option


func _count(path: String) -> int:
	return battle.inventory.get_count(load(path)) if ResourceLoader.exists(path) else 0


func _why_draw(by: Combatant) -> String:
	if by.gun_lost:
		return "Disarmed: the gun's gone for this fight."
	return ""


func _why_reload(by: Combatant) -> String:
	if by.get_rounds() >= rules.capacity:
		return "Already full."
	if _count(AMMO) <= 0:
		return "No rounds left."
	return ""


func _why_reload_taser(by: Combatant) -> String:
	if by.state.taser_cartridges >= rules.taser_capacity:
		return "Already full."
	if _count(CARTRIDGES) <= 0:
		return "No cartridges left."
	return ""


## Why [param by] can't fire now ("" if they can).
func why_cannot_fire(by: Combatant) -> String:
	if by.in_hand != &"handgun":
		return "Draw first."
	if by.get_rounds() <= 0:
		return "Empty: reload."
	if not by.is_party() and by.readied_at >= party_decisions:
		return "The party gets a decision first."
	return ""


func taser_move(id_: StringName) -> AbilityData:
	var path: String = TASER_MOVES + String(id_) + ".tres"
	return load(path) as AbilityData if ResourceLoader.exists(path) else null


func why_not_taser(by: Combatant, id_: StringName) -> String:
	if by.in_hand != &"taser":
		return "Draw the Taser first."
	if ADVANCED.has(id_) and by.state.data.id != &"tina":
		return "Only Tina knows that one."
	if id_ in [&"ride_the_lightning", &"drop_it"] and by.state.taser_cartridges <= 0:
		return "No cartridge: reload."
	if id_ == &"drop_it" and not battle.get_living_enemies().any(func(e: Combatant) -> bool: return e.in_hand == &"handgun"):
		return "Nobody's holding a gun."
	if id_ == &"stay_down" and not battle.get_living_enemies().any(func(e: Combatant) -> bool: return e.is_incapacitated()):
		return "Nobody's down."
	return ""


## Who a Taser move can aim at.
func taser_targets(id_: StringName) -> Array[Combatant]:
	var foes: Array[Combatant] = battle.targets_for(battle.get_current_actor(), AbilityData.Target.ENEMY)
	match id_:
		&"drop_it":
			return foes.filter(func(e: Combatant) -> bool: return e.in_hand == &"handgun")
		&"stay_down":
			return foes.filter(func(e: Combatant) -> bool: return e.is_incapacitated())
	return foes


## Before Fire: the target, and every known opponent who'd get a free draw
## if this is the first shot (concealed carriers stay hidden, but the
## player is told what firing permits).
func fire_warning(by: Combatant, target: Combatant) -> String:
	var text: String = "Fire at %s." % (target.get_display_name() if target != null else "?")
	if state == State.SHOTS_FIRED:
		return text + " Shots already fired."
	var known := PackedStringArray()
	var hidden: bool = false
	for c: Combatant in battle.get_everyone():
		if c == by or c.is_out() or not c.has_holstered_handgun():
			continue
		if c.is_party() or c.gun_revealed or not c.state.data.handgun_concealed:
			known.append(c.get_display_name())
		else:
			hidden = true
	text += " First shot: everyone holding a holstered handgun draws for free"
	if not known.is_empty():
		text += " (%s)" % ", ".join(known)
	return text + (". Anyone could be carrying." if hidden or known.is_empty() else ".")


func _draw_warning() -> String:
	return "The first draw flips one coin for the whole fight: the other side panics or steels itself."


## Runs [param id_] for whoever's turn it is.
func use(id_: StringName, target: Combatant = null) -> BattleAction:
	var by: Combatant = battle.get_current_actor()
	if by == null:
		return null
	match id_:
		&"draw":
			return draw(by) if by.has_holstered_handgun() else null
		&"draw_taser":
			return _draw_taser(by)
		&"holster":
			return holster(by)
		&"reload":
			return reload(by) if _why_reload(by) == "" else null
		&"reload_taser":
			return _reload_taser(by) if _why_reload_taser(by) == "" else null
		&"fire":
			return fire(by, target) if why_cannot_fire(by) == "" and target != null else null
		_:
			if why_not_taser(by, id_) != "" or target == null or not taser_targets(id_).has(target):
				return null
			return _taser(by, id_, target)


# ---- actions -------------------------------------------------------------------

func _action(by: Combatant, id_: StringName, target: Combatant = null) -> BattleAction:
	var action := BattleAction.new(BattleAction.Kind.FIREARM, by, target)
	action.firearm = id_
	return action


## Draw: a full turn. The first handgun to clear a holster makes the
## encounter Threatened and flips the morale coin.
func draw(by: Combatant) -> BattleAction:
	var action := _action(by, &"draw")
	_ready_gun(by)
	action.notes.append("%s draws." % by.get_display_name())
	if state == State.UNARMED:
		state = State.THREATENED
		first_drawer = by
		action.effects.append(&"first_draw")
		_roll_morale(action, by)
	return battle.finish(action, rules.draw_recovery)


func _ready_gun(c: Combatant) -> void:
	c.in_hand = &"handgun"
	c.gun_revealed = true
	if not c.is_party():
		# Readied during a party action: that action isn't the response.
		var now: Combatant = battle.get_current_actor()
		c.readied_at = party_decisions + (1 if now != null and now.is_party() else 0)


func holster(by: Combatant) -> BattleAction:
	var action := _action(by, &"holster")
	by.in_hand = &""
	action.notes.append("%s holsters it." % by.get_display_name())
	return battle.finish(action, rules.holster_recovery)


func reload(by: Combatant) -> BattleAction:
	var action := _action(by, &"reload")
	if by.is_party():
		var item: ItemData = load(AMMO)
		var want: int = rules.capacity - by.state.loaded_rounds
		var got: int = mini(want, battle.inventory.get_count(item))
		if got > 0:
			battle.inventory.remove(item, got)
		by.state.loaded_rounds += got
		action.notes.append("%s reloads (%d/%d)." % [by.get_display_name(), by.state.loaded_rounds, rules.capacity])
	else:
		by.enemy_rounds = rules.capacity
		action.notes.append("%s reloads." % by.get_display_name())
	return battle.finish(action, rules.reload_recovery)


## Fire: one round at [param target]. Cover and fatal protection still
## apply. The first shot, hit or miss, makes it Shots Fired: free draws.
func fire(by: Combatant, target: Combatant) -> BattleAction:
	var action := _action(by, &"fire", target)
	var reached: Combatant = battle._intercept(target)
	var hit := BattleAction.Hit.new(reached)
	if reached != target:
		hit.intercepted_for = target
		hit.by_watch = battle._last_by_watch
	by.spend_round()
	var odds: int = clampi(Battle.hit_odds(by, reached) + rules.accuracy_points, 0, 100)
	if odds < 100 and not battle.roll(odds):
		hit.missed = true
	else:
		var damage: int = shot_damage(reached)
		if reached.guarding:
			var through: int = reached.state.get_guard_percent() if reached.is_party() else Battle.GUARD_PERCENT
			damage = maxi(damage * through / 100, 1)
			hit.guarded = true
		damage = battle._fatal_protection(hit, damage)
		hit.damage = reached.state.take_damage(damage)
		hit.parts = PackedInt32Array([hit.damage])
	action.add_hit(hit)
	action.callouts.append("BANG")
	if state != State.SHOTS_FIRED:
		state = State.SHOTS_FIRED
		action.effects.append(&"shots_fired")
		_free_draws(action)
	return battle.finish(action, rules.fire_recovery)


## A clean hit: takes an ordinary opponent out, seriously hurts an elite,
## heavy damage to a boss or a party member.
func shot_damage(on: Combatant) -> int:
	var top: int = on.state.get_max_health()
	if on.is_party():
		return maxi(top * rules.party_percent / 100, 1)
	if on.is_boss():
		return maxi(top * rules.boss_percent / 100, 1)
	if on.state.data.is_elite:
		return maxi(top * rules.elite_percent / 100, 1)
	return on.state.health


## Everyone standing and conscious with a holstered handgun draws, both
## sides, once. No attack, ammunition, reload or extra turn; queue
## positions stay. Enemies who draw still owe the party a decision.
func _free_draws(action: BattleAction) -> void:
	for c: Combatant in battle.get_everyone():
		if c.is_out() or c.departed or c.is_incapacitated() or not c.has_holstered_handgun():
			continue
		_ready_gun(c)
		action.free_draws.append(c)
	if not action.free_draws.is_empty():
		var names := PackedStringArray()
		for c: Combatant in action.free_draws:
			names.append(c.get_display_name())
		action.notes.append("Free draw: %s." % ", ".join(names))


## The coin: once per encounter, against the side that didn't draw.
func _roll_morale(action: BattleAction, drawer: Combatant) -> void:
	if morale != Morale.NONE:
		return
	var panic: bool = forced_morale == Morale.PANIC if forced_morale != Morale.NONE else battle.roll(rules.panic_chance)
	morale = Morale.PANIC if panic else Morale.RESOLVE
	party_drew_first = drawer.is_party()
	var side: Array[Combatant] = battle.get_living_enemies() if party_drew_first else battle.get_living_party()
	var status: StatusData
	if party_drew_first:
		status = rules.enemy_panic if panic else rules.enemy_resolve
	else:
		status = rules.party_panic if panic else rules.party_resolve
	for c: Combatant in side:
		if not c.is_party() and c.state.data.ignores_morale:
			continue
		if not panic:
			# Resolve: negative morale effects clear first.
			c.statuses = c.statuses.filter(func(e: StatusEffect) -> bool:
				return not (e.data.harmful and e.data.tags.any(func(t: StringName) -> bool:
					return t in [&"intimidation", &"panic"])))
		if status != null:
			c.add_status(status, drawer)
	action.notes.append("%s: %s." % [morale_name(morale), "the enemy" if party_drew_first else "the party"])


func _draw_taser(by: Combatant) -> BattleAction:
	var action := _action(by, &"draw_taser")
	by.in_hand = &"taser"
	action.notes.append("%s draws the Taser." % by.get_display_name())
	return battle.finish(action, rules.draw_recovery)


func _reload_taser(by: Combatant) -> BattleAction:
	var action := _action(by, &"reload_taser")
	var item: ItemData = load(CARTRIDGES)
	var got: int = mini(rules.taser_capacity - by.state.taser_cartridges, battle.inventory.get_count(item))
	if got > 0:
		battle.inventory.remove(item, got)
	by.state.taser_cartridges += got
	action.notes.append("%s reloads the Taser (%d/%d)." % [by.get_display_name(), by.state.taser_cartridges,
			rules.taser_capacity])
	return battle.finish(action, rules.reload_recovery)


## The Taser moves. Never touches escalation. Bosses get an interrupt and a
## turn delay instead of a long incapacitation. Stun immunity holds.
func _taser(by: Combatant, id_: StringName, target: Combatant) -> BattleAction:
	var move: AbilityData = taser_move(id_)
	var action := _action(by, id_, target)
	action.ability = move
	action.title = move.display_name
	var hit := BattleAction.Hit.new(target)
	var ranged: bool = id_ in [&"ride_the_lightning", &"drop_it"]
	if ranged:
		by.state.taser_cartridges = maxi(by.state.taser_cartridges - 1, 0)
	if id_ != &"stay_down" and ranged:
		var odds: int = clampi(Battle.hit_odds(by, target) + rules.accuracy_points, 0, 100)
		if odds < 100 and not battle.roll(odds):
			hit.missed = true
			action.add_hit(hit)
			return battle.finish(action, rules.fire_recovery)
	if id_ != &"stay_down":
		var damage: int = maxi(by.get_stat(&"attack") * rules.taser_power / 100, 1)
		hit.damage = target.state.take_damage(battle._fatal_protection(hit, damage))
		hit.parts = PackedInt32Array([hit.damage])
	match id_:
		&"ride_the_lightning":
			_incapacitate(action, by, target, hit, rules.ride_turns)
		&"contact_stun":
			_incapacitate(action, by, target, hit, 1)
		&"drop_it":
			if target.in_hand == &"handgun":
				target.add_status(load(DISARMED), by)
				hit.statuses_added.append(load(DISARMED) as StatusData)
				action.notes.append("%s drops it." % target.get_display_name())
			target.plan = {}
		&"stay_down":
			if target.is_boss():
				hit.work_shift = battle.shift_turn(target, rules.boss_delay)
			elif target.incapacitated_turns > 0:
				target.incapacitated_turns += 1
				action.notes.append("%s stays down." % target.get_display_name())
			elif target.is_stunned():
				target.incapacitated_turns = 2
				action.notes.append("%s stays down." % target.get_display_name())
	action.add_hit(hit)
	return battle.finish(action, rules.fire_recovery)


func _incapacitate(action: BattleAction, by: Combatant, on: Combatant, hit: BattleAction.Hit, turns: int) -> void:
	if on.is_out():
		return
	if on.is_boss():
		on.plan = {}
		hit.work_shift = battle.shift_turn(on, rules.boss_delay)
		action.notes.append("%s is interrupted." % on.get_display_name())
		return
	var status: StatusData = load(TASED if turns > 1 else STUNNED)
	if on.stun_immune or not on.add_status(status, by):
		hit.resisted = true
		return
	hit.statuses_added.append(status)
	if turns > 1:
		on.incapacitated_turns = turns


# ---- enemies ---------------------------------------------------------------------

## The enemy's firearm move this turn, or null to act normally: reload an
## empty gun, or fire when the party has had its decision. Panic can make it
## hesitate or leave. Drawing is not here: the character chooses it in its
## own decision (decide_to_draw).
func enemy_turn(enemy: Combatant) -> BattleAction:
	if has_tag(enemy, &"panic") and not enemy.state.data.ignores_morale:
		match enemy.state.data.panic_behavior:
			&"flee", &"surrender":
				var action := _action(enemy, enemy.state.data.panic_behavior)
				var gone := BattleAction.Hit.new(enemy)
				gone.departed = true
				action.add_hit(gone)
				battle._depart(enemy)
				action.notes.append("%s %s." % [enemy.get_display_name(),
						"runs" if enemy.state.data.panic_behavior == &"flee" else "gives up"])
				return battle.finish(action, TurnTimeline.STANDARD)
			_:
				if battle.roll(rules.hesitate_chance):
					var wait := _action(enemy, &"hesitate")
					enemy.guarding = true
					wait.notes.append("%s hesitates." % enemy.get_display_name())
					return battle.finish(wait, TurnTimeline.STANDARD)
	if enemy.in_hand == &"handgun":
		if enemy.get_rounds() <= 0:
			return reload(enemy)
		if why_cannot_fire(enemy) == "":
			var target: Combatant = battle._pick_party_target(enemy)
			return fire(enemy, target) if target != null else null
		return null
	return null


## The character's own choice to draw, made inside its turn decision (its
## kit, its intelligence or the simple pick), never by this system on its
## behalf (James, 2026-12-19: "A firearm draw is a decision made by a
## character"). The draw action, or null to do something else.
func decide_to_draw(enemy: Combatant, prompted: int = -1) -> BattleAction:
	if not enemy.has_holstered_handgun() or not wants_to_draw(enemy, prompted):
		return null
	var action: BattleAction = draw(enemy)
	var report: Dictionary = draw_reports.get(enemy, {})
	if not report.is_empty():
		action.notes.insert(0, "%s decides to go for the gun." % enemy.get_display_name())
	return action


## Whether [param enemy] draws this turn (James, 2026-12-19: never
## automatic). Its trigger ("Who draws first") only prompts it to consider a
## draw. It rolls draw_odds() once when first prompted, then again only when
## its fear has climbed into a higher band; otherwise it keeps fighting.
## &"always" and &"never" are scripted: no roll.
## [param prompted]: the character's own reading of the situation (1 yes,
## 0 no) when it has one (Volkov's mind), else -1 for the trigger.
func wants_to_draw(enemy: Combatant, prompted: int = -1) -> bool:
	match enemy.state.data.draw_trigger:
		&"always":
			return true
		&"never":
			return false
	if prompted == 0 or (prompted < 0 and not is_prompted(enemy)):
		return false
	var odds: Dictionary = draw_odds(enemy)
	var band: int = int(odds["fear"]) / maxi(rules.fear_band, 1)
	if band <= int(_rolled_band.get(enemy, -1)):
		return false
	_rolled_band[enemy] = band
	var drew: bool = forced_draw == 1 if forced_draw >= 0 else battle.roll(int(odds["chance"]))
	odds["drew"] = drew
	odds["turn"] = battle.turn_count
	draw_reports[enemy] = odds
	return drew


## "Who draws first": the situation that makes [param enemy] consider a draw.
func is_prompted(enemy: Combatant) -> bool:
	var data: CharacterData = enemy.state.data
	var hurt: float = float(enemy.state.health) / float(maxi(enemy.state.get_max_health(), 1))
	var foes: Array[Combatant] = battle.get_living_party()
	var allies: Array[Combatant] = battle.get_living_enemies()
	match data.draw_trigger:
		&"always":
			return true
		&"losing":
			return hurt < 0.5 or allies.size() < battle.enemies.size()
		&"hurt_or_outnumbered":
			return hurt < 0.4 or foes.size() > allies.size()
		&"protect":
			return allies.any(func(a: Combatant) -> bool: return a != enemy and a.state.health * 10 < a.state.get_max_health() * 3) \
					or foes.any(func(f: Combatant) -> bool: return f.exposed or f.staggered)
		&"vulnerable":
			return foes.any(func(f: Combatant) -> bool: return f.state.health * 10 < f.state.get_max_health() * 3)
		&"decisive":
			return foes.size() == 1 or foes.all(func(f: Combatant) -> bool: return f.state.health * 2 < f.state.get_max_health())
	return false


## Fear, 0-100: what they started with, plus HP lost (of the current bar),
## allies down, being outnumbered and a party handgun out.
func fear_of(enemy: Combatant) -> int:
	var lost: int = 100 - enemy.state.health * 100 / maxi(enemy.state.get_max_health(), 1)
	var fear: int = enemy.state.data.base_fear + lost * rules.fear_per_hp_lost / 100
	fear += _allies_down(enemy) * rules.fear_per_ally_down
	if battle.get_living_party().size() > battle.get_living_enemies().size():
		fear += rules.fear_outnumbered
	if battle.party.any(func(c: Combatant) -> bool: return not c.is_out() and c.in_hand == &"handgun"):
		fear += rules.fear_party_armed
	return clampi(fear, 0, 100)


## Morale, 0-100: their steadiness, less allies down and wavering, plus
## rage; Panic knocks it down, Resolve fills it. Fixed for ignores_morale.
func morale_of(enemy: Combatant) -> int:
	var data: CharacterData = enemy.state.data
	if data.ignores_morale:
		return data.morale
	if morale == Morale.RESOLVE and party_drew_first:
		return rules.morale_resolve
	var value: int = data.morale - _allies_down(enemy) * rules.morale_per_ally_down \
			+ enemy.rage * rules.morale_per_rage
	if enemy.wavering:
		value -= rules.morale_wavering
	if has_tag(enemy, &"panic"):
		value -= rules.morale_panic
	return clampi(value, 0, 100)


## The escalation roll's inputs and chance for [param enemy]: {"chance",
## "fear", "aggression", "morale", "bias", "reasons": PackedStringArray}.
func draw_odds(enemy: Combatant) -> Dictionary:
	var fear: int = fear_of(enemy)
	var aggression: int = enemy.state.data.aggression
	var steady: int = morale_of(enemy)
	var parts: Dictionary = {
		"aggression": aggression * rules.aggression_weight / 100,
		"fear": fear * rules.fear_weight / 100,
		"morale": -steady * rules.morale_weight / 100,
	}
	var chance: int = rules.draw_base + int(parts["aggression"]) + int(parts["fear"]) + int(parts["morale"]) + escalation_bias
	var reasons := PackedStringArray([
		"aggression %d: %+d" % [aggression, parts["aggression"]],
		"fear %d: %+d" % [fear, parts["fear"]],
		"morale %d: %+d" % [steady, parts["morale"]],
	])
	if rules.draw_base != 0:
		reasons.append("base %+d" % rules.draw_base)
	if escalation_bias != 0:
		reasons.append("encounter %+d" % escalation_bias)
	return {"chance": clampi(chance, 0, rules.draw_cap), "fear": fear, "aggression": aggression,
			"morale": steady, "bias": escalation_bias, "reasons": reasons}


## One line for the inspector: "Draw: 18% (aggression 40: +16, ...) held".
func explain_draw(enemy: Combatant) -> String:
	if not enemy.state.data.carries_handgun:
		return ""
	var report: Dictionary = draw_reports.get(enemy, {})
	if report.is_empty():
		return "  Gun: not prompted yet (%s)." % enemy.state.data.draw_trigger \
				if not is_prompted(enemy) else "  Gun: prompted, now %d%%." % int(draw_odds(enemy)["chance"])
	return "  Gun: rolled %d%% on turn %d (%s): %s." % [report["chance"], report["turn"],
			", ".join(report["reasons"]), "drew" if report["drew"] else "kept it holstered"]


func _allies_down(enemy: Combatant) -> int:
	return battle.enemies.filter(func(e: Combatant) -> bool: return e != enemy and e.is_out()).size()


## A party decision: newly readied enemy guns may now fire.
func on_action(action: BattleAction) -> void:
	if action.actor.is_party() and action.is_normal():
		party_decisions += 1


## Enemies holding a gun that can fire on their next turn, for warnings.
func ready_shooters() -> Array[Combatant]:
	return battle.get_living_enemies().filter(func(e: Combatant) -> bool:
		return e.in_hand == &"handgun" and e.get_rounds() > 0)


static func has_tag(c: Combatant, tag: StringName) -> bool:
	return c.statuses.any(func(e: StatusEffect) -> bool: return e.data.tags.has(tag))
