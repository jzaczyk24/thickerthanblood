class_name Battle
extends RefCounted
## Combat rules, with no UI (docs/COMBAT_DESIGN.md, ADR 0010, ADR 0011): a
## party of up to four against one or more enemies. The combat scene drives
## it and shows what happened; tests drive it directly with a seeded RNG.
##
## Turns come from a [TurnTimeline], an ATB clock (ADR 0037): faster
## fighters' gauges fill sooner, so they act more often and an enemy can act
## several times in a row. An enemy acts as soon as its gauge is full; a
## party member whose gauge is full waits in [member ready_party] for a
## command, as long as the player likes. With [member realtime] off (tests,
## simulations) time jumps straight to the next ready fighter after every
## action, which is Wait mode with instant decisions; the combat scene turns
## it on and runs the clock with [method advance]. On a party member's turn call one
## command ([method attack], [method use_skill], [method guard],
## [method use_item], [method escape]); they act for whoever's turn it is.
## On an enemy's turn call [method run_enemy_turn]. A refused command
## returns null and doesn't use up the turn. Each command refills the actor
## with quick, standard or heavy recovery.
##
## An incoming action resolves in the design's order: protection
## (interception), hit or dodge, damage, counters, fatal protection, then
## meters and reactions. Character kits ([CombatKit], ADR 0012) hook in at
## each step; the Signature and Ultimate commands run them.

signal turn_started(actor: Combatant)
## A charged action went off or was announced, or someone was interrupted:
## nothing the scene must answer, only show (ADR 0037).
signal charge_changed(actor: Combatant)
signal action_resolved(action: BattleAction)
signal ended(outcome: Outcome)

enum Outcome { ONGOING, VICTORY, DEFEAT, ESCAPED }

## Active party slots (Sergio, Alex, Darius, Tina).
const MAX_PARTY: int = 4
## Damage varies by up to this percentage either way.
const DAMAGE_VARIANCE_PERCENT: int = 10
## SP back for a basic attack that connects, and for guarding.
const ATTACK_SP: int = 5
const GUARD_SP: int = 10
## Critical hits, exposed targets (guard broken) and finishers on a
## staggered target, as percentages of the damage.
const CRITICAL_PERCENT: int = 150
const EXPOSED_PERCENT: int = 150
const STAGGER_FINISH_PERCENT: int = 125
const GUARD_PERCENT: int = 50
## Accuracy: 100 + attacker TEC / 2 - target LCK, clamped to this range.
const MIN_HIT_CHANCE: int = 50
const MAX_HIT_CHANCE: int = 100
## Critical chance: attacker LCK / 2 plus the move's bonus, at most this.
const MAX_CRIT_CHANCE: int = 50
## Stagger delays the target once by this much work.
const STAGGER_DELAY: float = 35.0
## Hitting a weakness: this percentage of the damage.
const WEAKNESS_PERCENT: int = 125
## Evasion can't push an attacker's hit chance below this.
const MIN_HIT_AFTER_EVASION: int = 25
## What a basic attack counts as against weaknesses.
const BASIC_TAGS: Array[StringName] = [&"strike"]
## Weapon family -> the move tag its basic attack adds (weaknesses).
const WEAPON_TAGS: Dictionary = {
	EquipmentData.Family.ONE_HANDED_BLUNT: &"blunt", EquipmentData.Family.TWO_HANDED_BLUNT: &"blunt",
	EquipmentData.Family.BLADE: &"blade", EquipmentData.Family.DEFENSIVE: &"blunt",
	EquipmentData.Family.IMPROVISED: &"blunt",
}
## Advances from weapons and personal pieces: the shared 35 work.
## Alex's DiStefano Construction call (The Shop Steward marks its target).
const SITE_CLEARANCE: StringName = &"call_site_clearance"
const ADVANCE_WORK: float = 35.0

## Active party, in slot order. party[0] leads (Sergio).
var party: Array[Combatant] = []
## The lead, party[0]; kept for code written when the party was one person.
var player: Combatant
var enemies: Array[Combatant] = []
var inventory: Inventory
var outcome: Outcome = Outcome.ONGOING
## Turns started so far, anyone's.
var turn_count: int = 0
var timeline: TurnTimeline
## ATB (ADR 0037): party members whose gauge is full and who wait for a
## command, in the order they became ready. Holding never stops the clock.
var ready_party: Array[Combatant] = []
## False: time jumps to the next ready fighter after each action (tests,
## simulations: Wait mode with instant decisions). True: only [method advance]
## moves the clock (the combat scene).
var realtime: bool = false
## Charged actions waiting to go off: actor -> {"run": Callable, "ability":
## AbilityData, "target": Combatant}.
var _queued: Dictionary[Combatant, Dictionary] = {}
var _running_queued: bool = false
## The ready party member the player last picked; commands return to them
## after an enemy acts in between.
var _selected: Combatant
## Beats of the clock already counted for time-based statuses.
var _beats_done: int = 0
## Interruptions landed on each fighter this fight (diminishing returns).
var _interrupts_taken: Dictionary[Combatant, int] = {}
## Whether Escape is allowed (eligible encounters only).
var can_escape: bool = false
## Fatal protection: [code]func(hit: BattleAction.Hit, damage: int) -> int[/code]
## returns the damage to apply (leave someone at 1 HP by returning less).
var fatal_guards: Array[Callable] = []
## Worn pieces out of this fight (Crack Shot): {"state", "slot", "item"}.
## They go back on when the fight ends.
var disabled_gear: Array[Dictionary] = []
## Reactions after an incoming action resolves, once each per action:
## [code]func(battle: Battle, action: BattleAction) -> void[/code].
var reactions: Array[Callable] = []
## The encounter allows a peaceful resolution (The Sit-Down).
var terms_possible: bool = false
## Won without beating everyone: they surrendered.
var peaceful: bool = false

var _rng: RandomNumberGenerator
var _current: Combatant
## HP of everyone when the current turn started (Stabilize looks for who
## crossed below 25% during an action).
var _health_at_start: Dictionary = {}
## Resolving a counter: no counters of counters.
var _countering: bool = false
## False turns off the Item command (no-items bouts).
var items_allowed: bool = true
## Tallies for challenge rules: items the party used, counters it landed.
var items_used: int = 0
var counters_landed: int = 0
## A fighter with the &"reads_patterns" trait (the retired boxer) counters
## far more often when the attacker repeats their last move against them
## ("Break a predictable pattern before the counter").
const PATTERN_COUNTER_BONUS: int = 45
## Each attacker's last move, by id (&"attack" for a basic attack).
var _last_move: Dictionary[Combatant, StringName] = {}
## Ettore's Watch: protected ally -> the wearer who'll take the next
## interceptable single-target attack on them. One pending mark per ally.
var _watch: Dictionary[Combatant, Combatant] = {}
## Cuando Lleguemos a Casa: the hit lands at the end of the target's third
## turn from now.
const DREAD_TURNS: int = 3
## Shown with the result (Forty Seconds of Anti-Skip's LOW BATTERY).
var victory_notes: PackedStringArray = []
## The last [method _intercept] was the watch.
var _last_by_watch: bool = false
## The action being resolved (weapon effects add splash hits and callouts).
var _acting: BattleAction
## Handguns, escalation and the Taser (ADR 0015).
var firearms: Firearms
## Enemy decisions and morale for intelligence tiers II-VI (ADR 0016).
var mind: EnemyMind
## Relationship and training progress (ADR 0017): per-fight kit copies,
## learned skills, pair attacks, Thicker Than Blood. Null: none (authored kits).
var progression: Progression
## Pair attacks used this encounter, by bond id.
var duos_used: Dictionary[StringName, bool] = {}
## Isolation (a boss tactic): no pair attacks while true.
var duos_disabled: bool = false


## [param player_state] leads; [param allies] fill the other party slots, up
## to [constant MAX_PARTY] in all. [param rng] makes fights repeatable in
## tests; omit it for a random one.
func _init(player_state: CharacterState, enemy_states: Array[CharacterState],
		items: Inventory, rng: RandomNumberGenerator = null,
		allies: Array[CharacterState] = []) -> void:
	assert(not enemy_states.is_empty(), "a battle needs an enemy")
	assert(allies.size() < MAX_PARTY, "at most %d in the party" % MAX_PARTY)
	player = Combatant.new(player_state, Combatant.Side.PLAYER, 0)
	party.append(player)
	for ally_state: CharacterState in allies:
		party.append(Combatant.new(ally_state, Combatant.Side.PLAYER, party.size()))
	for enemy_state: CharacterState in enemy_states:
		enemies.append(Combatant.new(enemy_state, Combatant.Side.ENEMY, enemies.size()))
	for enemy: Combatant in enemies:
		if enemies.any(func(other: Combatant) -> bool:
				return other != enemy and other.state.data.display_name == enemy.state.data.display_name):
			enemy.letter = char(65 + enemy.slot)
	timeline = TurnTimeline.new(func(actor: Object) -> float:
		return (actor as Combatant).get_atb_rate())
	inventory = items
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()


## Begins the fight. Ends at once if a side is already out.
func start() -> void:
	firearms = Firearms.new(self)
	firearms.start()
	mind = EnemyMind.new(self)
	for fighter: Combatant in get_everyone():
		if not fighter.is_out():
			timeline.add(fighter)
		var kit_data: KitData = fighter.state.data.kit
		if progression != null and fighter.is_party():
			kit_data = progression.prepare_kit(fighter.state.data.id, kit_data)
			fighter.extra_skills = progression.learned_skills(fighter.state.data.id)
		if kit_data != null:
			fighter.kit = kit_data.create()
			fighter.kit.setup(self, fighter, kit_data)
		if not fighter.state.get_passives().is_empty():
			fighter.gear = GearKit.new()
			fighter.gear.setup(self, fighter, null)
	for kit: CombatKit in get_kits():
		kit.on_battle_start()
	if _check_end():
		return
	_next_turn()


## Every fighter's equipment passives, then every kit, party first. Gear
## first: the Rosary saves its wearer before Emergency Response spends
## charges.
func get_kits() -> Array[CombatKit]:
	var kits: Array[CombatKit] = []
	for fighter: Combatant in get_everyone():
		if fighter.gear != null:
			kits.append(fighter.gear)
	for fighter: Combatant in get_everyone():
		if fighter.kit != null:
			kits.append(fighter.kit)
	return kits


## Names of the current actor's gear and proficiency passives that apply to
## [param ability] (null: the basic attack), for the command preview.
func passives_for(ability: AbilityData) -> PackedStringArray:
	var out := PackedStringArray()
	if _current == null or _current.is_equipment_disabled():
		return out
	var basic: bool = ability == null
	var damaging: bool = basic or ability.power_percent > 0
	for passive: PassiveData in _current.state.get_passives():
		if not passive.dormant_reason.is_empty() or out.has(passive.display_name):
			continue
		var applies: bool = false
		match passive.effect:
			&"unarmed_damage":
				applies = damaging and _current.is_unarmed() and (basic or ability.tags.has(&"strike") or ability.tags.has(&"kick"))
			&"charisma", &"scent_charisma":
				applies = not basic and (ability.tags.has(&"call") or ability.heal_percent > 0 \
						or ability.heal_missing_percent > 0 or ability.restore_stamina > 0)
			&"call_power":
				applies = not basic and ability.tags.has(&"call")
			&"combo_damage":
				applies = damaging and (basic and _current.kit != null and _current.kit.basic_attack_hits() > 1 or not basic and ability.hits > 1)
			&"area_damage":
				applies = not basic and damaging and not ability.is_single_target()
			&"single_damage", &"vs_light_armor", &"vs_protected", &"vs_bleeding", &"vs_incapacitated", \
					&"low_ally_hunter", &"never_miss", &"crit_points", &"crit_damage", &"bypass", \
					&"streak_damage", &"str_streak", &"inflict", &"disarm", &"guard_damage", &"stagger_points", \
					&"sp_on_contact", &"crit_ignores_guard", &"splash_on_break", &"crit_bleed_evasion", \
					&"advance_vs_bleeding", &"threat_on_hit", &"accuracy":
				applies = damaging and (passive.effect != &"single_damage" or basic or ability.is_single_target())
			&"recovery_flex":
				applies = not basic and ability.get_recovery() > TurnTimeline.STANDARD
			&"bonus_action":
				applies = true
		if applies:
			out.append(passive.display_name)
	return out


# ---- Ettore's Watch -------------------------------------------------------

## Who wears a piece with automatic interception and can still use it.
func get_watch_wearer() -> Combatant:
	for member: Combatant in party:
		if not member.is_out() and member.passive(&"auto_intercept") != null:
			return member
	return null


## The wearer who'll step in for [param ally]'s next interceptable hit, or null.
func get_watch_protector(ally: Combatant) -> Combatant:
	var wearer: Combatant = _watch.get(ally, null)
	return wearer if wearer != null and not wearer.is_out() else null


## Who would take a single-target attack on [param target] right now:
## deliberate cover first, then the watch, else [param target].
func predict_interceptor(target: Combatant) -> Combatant:
	for guard_ally: Combatant in get_everyone():
		if guard_ally.covering == target and guard_ally != target and not guard_ally.is_out() \
				and not guard_ally.is_enemy_of(target):
			return guard_ally
	var wearer: Combatant = get_watch_protector(target)
	return wearer if wearer != null else target


## After fatal protection and before medical reactions: a living ally who
## dropped from at least 25% HP to below it this turn gets the wearer's
## promise. One pending mark per ally; staying low doesn't renew it.
func _mark_watch(action: BattleAction) -> void:
	var wearer: Combatant = get_watch_wearer()
	if wearer == null:
		return
	for ally: Combatant in party:
		if ally == wearer or ally.is_out() or _watch.has(ally):
			continue
		var top: int = ally.state.get_max_health()
		var before: int = health_at_turn_start(ally)
		if ally.state.health * 100 < top * 25 and before * 100 >= top * 25:
			_watch[ally] = wearer
			action.notes.append("%s will take the next hit on %s." % [wearer.get_display_name(), ally.get_display_name()])


## Knockouts end a promise: either participant.
func _clear_watch() -> void:
	for ally: Combatant in _watch.keys():
		if ally.is_out() or _watch[ally].is_out():
			_watch.erase(ally)


## Rolls [param percent] against the fight's RNG (kits use this, so fights
## stay repeatable).
func roll(percent: int) -> bool:
	return percent >= 100 or (percent > 0 and _rng.randi_range(1, 100) <= percent)


## HP [param fighter] had when the current turn started.
func health_at_turn_start(fighter: Combatant) -> int:
	return _health_at_start.get(fighter, fighter.state.health)


func get_current_actor() -> Combatant:
	return _current


func is_over() -> bool:
	return outcome != Outcome.ONGOING


## True when a party member can take a command: one of [member ready_party]
## is picked (or a charged party action is going off).
func is_player_turn() -> bool:
	return not is_over() and _current != null and _current.is_party() \
			and (_running_queued or ready_party.has(_current))


func get_everyone() -> Array[Combatant]:
	var everyone: Array[Combatant] = []
	everyone.append_array(party)
	everyone.append_array(enemies)
	return everyone


func get_living_enemies() -> Array[Combatant]:
	return enemies.filter(func(enemy: Combatant) -> bool: return not enemy.is_out())


func get_living_party() -> Array[Combatant]:
	return party.filter(func(member: Combatant) -> bool: return not member.is_out())


func get_fallen_party() -> Array[Combatant]:
	return party.filter(func(member: Combatant) -> bool: return member.is_out())


## The next [constant TurnTimeline.FORECAST_LENGTH] actions, soonest first,
## with repeats: whoever is acting now, then who follows.
func get_turn_order(count: int = TurnTimeline.FORECAST_LENGTH) -> Array[Combatant]:
	var order: Array[Combatant] = []
	order.assign(timeline.forecast(count, TurnTimeline.STANDARD, {}, {},
			func(f: Object, turns: int) -> float: return _scheduled_speed(f, turns, {}, {})))
	return order


## The turn order if the current actor did what's highlighted: a command
## with [param recovery], optionally [param ability] aimed at [param target]
## (null for area and self moves). Assumes chance effects land. Reads no
## random numbers, so highlighting never changes the fight.
func preview_turn_order(recovery: float, ability: AbilityData = null,
		target: Combatant = null, count: int = TurnTimeline.FORECAST_LENGTH,
		extra_shifts: Dictionary = {}) -> Array[Combatant]:
	var changes: Dictionary = {}
	var added: Dictionary = {}
	var removed: Dictionary = {}
	if ability != null:
		for on: Combatant in _preview_targets(ability, target):
			var shift: float = ability.shift_work
			if ability.stagger_chance > 0 and on.is_enemy_of(_current) and not on.staggered:
				shift += STAGGER_DELAY
			if ability.immediate:
				shift = -TurnTimeline.MAX_WORK
			var change: Dictionary = {"shift": shift}
			if ability.revive_percent > 0 and on.is_out():
				change["join"] = true
			changes[on] = change
			added[on] = ability.statuses.filter(
					func(st: StatusData) -> bool: return on.why_immune(st) == "")
			var gone: Array = []
			for effect: StatusEffect in on.statuses:
				if (ability.dispel and not effect.data.harmful) or (ability.cleanse and effect.data.harmful):
					gone.append(effect.data)
			removed[on] = gone
	# Other fighters' turns moved too (a pair attack's partner).
	for on: Combatant in extra_shifts:
		var change: Dictionary = changes.get(on, {"shift": 0.0})
		change["shift"] = float(change.get("shift", 0.0)) + float(extra_shifts[on])
		changes[on] = change
	var order: Array[Combatant] = []
	order.assign(timeline.forecast(count, recovery, {}, changes,
			func(f: Object, turns: int) -> float: return _scheduled_speed(f, turns, added, removed)))
	return order


## SPD of [param fighter] once it has taken [param turns] more turns (the
## current actor's turn counts): statuses tick at the end of their owner's
## turns, so one with L turns left still counts while L > turns. [param added]
## and [param removed] (fighter -> StatusData list) preview a move: added ones
## start full, removed ones stop counting.
func _scheduled_speed(fighter: Object, turns: int, added: Dictionary, removed: Dictionary) -> float:
	var c: Combatant = fighter as Combatant
	var base: int = c.base_stat(&"speed")
	var fresh: Array = added.get(c, [])
	var gone: Array = removed.get(c, [])
	var percent: int = c.kit.stat_percent(&"speed") if c.kit != null else 0
	for effect: StatusEffect in c.statuses:
		if gone.has(effect.data) or fresh.has(effect.data):
			continue
		if effect.turns_left > turns:
			percent += effect.data.speed_percent
	for status: StatusData in fresh:
		if status.duration > turns:
			percent += status.speed_percent
	var rate: int = c.kit.atb_rate_percent() if c.kit != null else 0
	return float(maxi(base + base * percent / 100, 0)) * (100 + rate) / 100.0


## Who [param ability] can be aimed at by whoever's turn it is.
func get_targets(ability: AbilityData) -> Array[Combatant]:
	if _current == null:
		return []
	var targets: Array[Combatant] = _targets_for(_current, ability.target)
	if ability.effect == &"hostile_takeover":
		targets = targets.filter(func(c: Combatant) -> bool: return not c.get_buffs().is_empty())
	elif ability.effect == &"put_on_my_tab":
		# No stacking: one tab per recipient.
		targets = targets.filter(func(c: Combatant) -> bool: return c.tab_target == null)
	return targets


## Targets of [param ability] its statuses wouldn't land on (bosses ignore
## seals, immunities), for the preview: "exceptions".
func get_exceptions(ability: AbilityData) -> Array[Combatant]:
	var out: Array[Combatant] = []
	if ability.statuses.is_empty():
		return out
	for on: Combatant in get_targets(ability):
		if ability.statuses.any(func(st: StatusData) -> bool: return on.why_immune(st) != ""):
			out.append(on)
	return out


## SP [param ability] costs whoever's turn it is.
func cost_of(ability: AbilityData) -> int:
	return _current.cost_of(ability) if _current != null else ability.stamina_cost


## Who [param item] can be used on: the fallen for a revive item, else the
## living party.
func get_item_targets(item: ItemData) -> Array[Combatant]:
	if item.revive_health > 0:
		return get_fallen_party()
	return get_living_party()


## Why the current actor can't use [param ability] now, or "" if it can.
func why_not(ability: AbilityData) -> String:
	if not is_player_turn():
		return "Not your turn."
	if _current.is_sealed():
		return "Sealed: no skills right now."
	if not _current.can_afford(ability):
		return "Not enough SP."
	if ability.effect == &"sit_down" and not can_negotiate():
		return "No terms possible here."
	if ability.effect == &"hostile_takeover" and get_targets(ability).is_empty():
		return "Nobody has a buff to take."
	if _current.kit != null:
		var why: String = _current.kit.why_not(ability)
		if why != "":
			return why
	if get_targets(ability).is_empty():
		return "Nobody to use it on."
	return ""


## Whether The Sit-Down can work: the encounter allows terms and no boss
## is still standing (bosses never take terms).
func can_negotiate() -> bool:
	var living: Array[Combatant] = get_living_enemies()
	var wavering: bool = not living.is_empty() and living.all(func(e: Combatant) -> bool: return e.wavering)
	return (terms_possible or wavering) and not living.any(func(e: Combatant) -> bool: return e.is_boss())


# ---- commands -------------------------------------------------------------

## Basic attack on [param target]: standard recovery, 5 SP back on contact.
func attack(target: Combatant) -> BattleAction:
	if not is_player_turn() or not _is_valid_enemy(target):
		return null
	return _run_attack(_current, target)


## The legacy one-special command (0.1 menus): [method use_skill] with the
## actor's special.
func use_special(target: Combatant) -> BattleAction:
	if not is_player_turn() or _current.get_special() == null:
		return null
	return use_skill(_current.get_special(), target)


## Uses [param ability] on [param target] (ignored for area and self moves).
## [param pick] chooses which of the target's buffs Hostile Takeover takes
## (index into [method Combatant.get_buffs]).
func use_skill(ability: AbilityData, target: Combatant = null, pick: int = 0) -> BattleAction:
	if not is_player_turn() or ability == null or why_not(ability) != "":
		return null
	if ability.is_single_target() and not get_targets(ability).has(target):
		return null
	var charged: BattleAction = _charge(ability, target,
			func(on: Combatant) -> BattleAction: return use_skill(ability, on, pick))
	if charged != null:
		return charged
	return _run_skill(_current, ability, target, {"pick": pick})


# ---- kit commands -----------------------------------------------------------

## The current party member's Signature menu (empty without a kit).
func get_signature_options() -> Array[KitOption]:
	if not is_player_turn() or _current.kit == null:
		return []
	return _current.kit.get_signature()


## Name of the current actor's Signature command, or "" without a kit.
func get_signature_name() -> String:
	return _current.kit.data.signature_name if _current != null and _current.kit != null else ""


## Who Signature row [param index] can be aimed at.
func get_signature_targets(index: int) -> Array[Combatant]:
	var options: Array[KitOption] = get_signature_options()
	if index < 0 or index >= options.size() or options[index].target < 0:
		return []
	if options[index].ability != null:
		return get_targets(options[index].ability)
	return _targets_for(_current, options[index].target)


## Chooses Signature row [param index]. A free choice (style change,
## standing orders) returns a FREE action and the turn goes on; a call ends
## the turn like a skill. Null if refused.
func use_signature(index: int, target: Combatant = null) -> BattleAction:
	var options: Array[KitOption] = get_signature_options()
	if index < 0 or index >= options.size() or not options[index].enabled:
		return null
	var option: KitOption = options[index]
	if option.target >= 0 and _is_single(option.target) and not get_signature_targets(index).has(target):
		return null
	if option.ability != null:
		var charged: BattleAction = _charge(option.ability, target,
				func(on: Combatant) -> BattleAction: return use_signature(index, on))
		if charged != null:
			return charged
	return _current.kit.use_signature(index, target)


## The current actor's ultimate name, or "" without a kit.
func get_ultimate_name() -> String:
	return _current.kit.data.ultimate_name if _current != null and _current.kit != null else ""


## Why the current actor can't use their ultimate ("" if they can): the
## missing condition.
func why_no_ultimate() -> String:
	if not is_player_turn():
		return "Not your turn."
	if _current.kit == null:
		return "No ultimate."
	return _current.kit.why_no_ultimate()


func get_ultimate_targets() -> Array[Combatant]:
	if _current == null or _current.kit == null or _current.kit.ultimate_target() < 0:
		return []
	return _targets_for(_current, _current.kit.ultimate_target() as AbilityData.Target)


## Spends the current actor's meter on their ultimate.
func use_ultimate(target: Combatant = null) -> BattleAction:
	if why_no_ultimate() != "":
		return null
	var kind: int = _current.kit.ultimate_target()
	if kind >= 0 and _is_single(kind) and not get_ultimate_targets().has(target):
		return null
	return _current.kit.run_ultimate(target)


static func _is_single(kind: int) -> bool:
	return kind in [AbilityData.Target.ENEMY, AbilityData.Target.ALLY,
			AbilityData.Target.OTHER_ALLY, AbilityData.Target.FALLEN_ALLY]


## Guard: halve incoming damage until this fighter's next turn, 10 SP back.
## With The Walking Stick or Night Shift, [param cover] (another standing
## ally) also gets the guard's protection: the guard takes their next
## interceptable hit before the guard's next normal turn. Alex also names a
## cooling contact ([param contact], index into the phonebook) to tick down
## if he takes the hit.
func guard(cover: Combatant = null, contact: int = -1) -> BattleAction:
	if not is_player_turn():
		return null
	var actor: Combatant = _current
	actor.guarding = true
	var action := BattleAction.new(BattleAction.Kind.GUARD, actor, actor)
	if cover != null and get_guard_cover_targets().has(cover):
		actor.covering = cover
		actor.guard_cover = true
		actor.guard_contact = contact
		action.target = cover
		action.notes.append("%s guards %s." % [actor.get_display_name(), cover.get_display_name()])
	action.actor_stamina = actor.state.restore_stamina(stamina_gain(actor, GUARD_SP))
	return _finish(action, TurnTimeline.STANDARD)


## Who the current actor's Guard can cover (another standing ally), or
## nobody without a guard-cover weapon.
func get_guard_cover_targets() -> Array[Combatant]:
	if not is_player_turn() or _current.passive(&"guard_cover") == null:
		return []
	return _targets_for(_current, AbilityData.Target.OTHER_ALLY)


## Eats, drinks or uses [param item] on [param target] (default: whoever's
## turn it is). Only if carried, allowed in combat and it would help, so a
## turn isn't wasted on food at full health. A revive item brings a fallen
## ally back into the queue with full work to go.
func use_item(item: ItemData, target: Combatant = null) -> BattleAction:
	if not is_player_turn() or not item.usable_in_combat or not items_allowed:
		return null
	var user: Combatant = _current
	var on: Combatant = target if target != null else user
	if not on.is_party():
		return null
	var was_out: bool = on.is_out()
	var health_before: int = on.state.health
	var stamina_before: int = on.state.stamina
	if not inventory.use(item, on.state):
		return null
	items_used += 1
	var action := BattleAction.new(BattleAction.Kind.ITEM, user, on)
	action.item = item
	# Better use of items: Operator style, Professional Courtesy.
	# EMS Trauma Shears: more HP from healing items the wearer uses.
	var bonus: int = user.kit.item_bonus_percent() if user.kit != null else 0
	var health_bonus: int = bonus + (user.gear.item_health_percent() if user.gear != null else 0)
	if not was_out:
		if health_bonus > 0:
			on.state.heal(maxi(on.state.health - health_before, 0) * health_bonus / 100)
		if bonus > 0:
			on.state.restore_stamina(maxi(on.state.stamina - stamina_before, 0) * bonus / 100)
	var hit := BattleAction.Hit.new(on)
	hit.healed = on.state.health - health_before
	hit.stamina = on.state.stamina - stamina_before
	if was_out and not on.is_out():
		hit.revived = true
		timeline.add(on, TurnTimeline.START_WORK)
	action.add_hit(hit)
	action.amount = hit.healed
	action.stamina_amount = hit.stamina
	return _finish(action, TurnTimeline.STANDARD)


## Leaves the fight, if this encounter allows it.
## The Holster slot's options for whoever's turn it is (handgun or Taser).
func get_holster_options() -> Array[KitOption]:
	if not is_player_turn():
		return []
	return firearms.get_options(_current)


## Who option [param id_] can aim at.
func get_holster_targets(id_: StringName) -> Array[Combatant]:
	if not is_player_turn():
		return []
	if id_ == &"fire":
		return _targets_for(_current, AbilityData.Target.ENEMY)
	return firearms.taser_targets(id_)


## Draw, Fire, Reload, Holster or a Taser move ([param id_]) for the party
## member whose turn it is. Null if it can't be done now.
func use_holster(id_: StringName, target: Combatant = null) -> BattleAction:
	if not is_player_turn():
		return null
	return firearms.use(id_, target)


func escape() -> BattleAction:
	if not is_player_turn() or not can_escape:
		return null
	var action := BattleAction.new(BattleAction.Kind.ESCAPE, _current, null)
	action_resolved.emit(action)
	_end(Outcome.ESCAPED)
	return action


## Lets the enemy whose turn it is act. Returns null if it isn't an
## enemy's turn. Tier I behaviour: a random living party member, its skill
## by chance when affordable. Taunts, duels and a boss drawn by Take It
## Outside decide the target; threat (Enforcer style) weights the choice.
## It reads only what has resolved, never the player's highlighted command.
## Once Read the Room reveals it, it decides a move ahead and sticks to it.
func run_enemy_turn() -> BattleAction:
	if is_over() or _current == null or _current.is_party():
		return null
	var enemy: Combatant = _current
	for id_: StringName in enemy.cooldowns.keys():
		enemy.cooldowns[id_] = maxi(enemy.cooldowns[id_] - 1, 0)
	var gun: BattleAction = firearms.enemy_turn(enemy)
	if gun != null:
		return gun
	if enemy.kit != null:
		var own: BattleAction = enemy.kit.take_turn()
		if own != null:
			return own
	if mind.uses_brain(enemy):
		return mind.take_turn(enemy)
	var gun_drawn: BattleAction = firearms.decide_to_draw(enemy)
	if gun_drawn != null:
		return gun_drawn
	var chosen: Dictionary = enemy.plan if _plan_still_valid(enemy) else _plan(enemy)
	enemy.plan = {}
	var skill: AbilityData = chosen["ability"]
	var target: Combatant = chosen["target"]
	if skill == null or skill.is_offensive():
		target = _aim(enemy, target)
	if skill != null and skill.cooldown_turns > 0:
		enemy.cooldowns[skill.id] = skill.cooldown_turns + 1
	var action: BattleAction = _run_attack(enemy, target) if skill == null \
			else _run_skill(enemy, skill, target)
	if enemy.revealed and not enemy.is_out() and not is_over():
		enemy.plan = _plan(enemy)
	return action


## What [param enemy] will do next: {"ability": AbilityData or null (basic
## attack), "target": Combatant}. Reads the RNG.
func _plan(enemy: Combatant) -> Dictionary:
	var skill: AbilityData = null
	var skills: Array[AbilityData] = []
	if not enemy.is_sealed():
		skills = enemy.get_skills().filter(func(a: AbilityData) -> bool:
				return enemy.can_afford(a) and enemy.cooldown_left(a) == 0)
	if not skills.is_empty() and _rng.randf() < enemy.state.data.special_chance:
		skill = skills[0] if skills.size() == 1 else skills[_rng.randi_range(0, skills.size() - 1)]
	var target: Combatant = null
	if skill != null and not skill.is_offensive():
		var own: Array[Combatant] = _targets_for(enemy, skill.target)
		target = own[0] if not own.is_empty() else enemy
	else:
		target = _pick_party_target(enemy)
	return {"ability": skill, "target": target}


func _plan_still_valid(enemy: Combatant) -> bool:
	if enemy.plan.is_empty():
		return false
	var skill: AbilityData = enemy.plan["ability"]
	var target: Combatant = enemy.plan["target"]
	if target == null or target.is_out() or (skill != null and not enemy.can_afford(skill)):
		return false
	return skill == null or not enemy.is_sealed()


## A party member for [param enemy] to attack. Only rolls when there's a
## real choice, so one-person fights keep the same random sequence.
func _pick_party_target(enemy: Combatant) -> Combatant:
	var forced: Combatant = _constrained_target(enemy)
	if forced != null:
		return forced
	var targets: Array[Combatant] = get_living_party().filter(
			func(c: Combatant) -> bool: return not c.is_dueling())
	if targets.is_empty():
		targets = get_living_party()
	if targets.size() == 1:
		return targets[0]
	var weights: Array[int] = []
	var total: int = 0
	for member: Combatant in targets:
		var weight: int = maxi(member.kit.threat() if member.kit != null else 1, 1)
		if member.gear != null:
			weight += member.gear.threat_bonus()
		weights.append(weight)
		total += weight
	if total == targets.size():
		return targets[_rng.randi_range(0, targets.size() - 1)]
	var roll_at: int = _rng.randi_range(1, total)
	for i: int in targets.size():
		roll_at -= weights[i]
		if roll_at <= 0:
			return targets[i]
	return targets[targets.size() - 1]


## Who [param enemy] must attack, if anyone: its duel partner, the fighter
## that called it out, or whoever is taunting.
func _constrained_target(enemy: Combatant) -> Combatant:
	if enemy.is_dueling():
		return enemy.duel_partner
	if enemy.forced_target != null and not enemy.forced_target.is_out():
		return enemy.forced_target
	for member: Combatant in get_living_party():
		if member.is_taunting() and not member.is_dueling():
			return member
	return null


## Who [param enemy] must attack, if anyone (duel, call-out, taunt).
func constrained_target(enemy: Combatant) -> Combatant:
	return _constrained_target(enemy)


## Enemy intelligence: [param enemy] uses [param skill] (null: basic attack)
## on [param target]. A duel, call-out or taunt still decides an offensive
## move's target. Starts the move's cooldown.
func enemy_act(enemy: Combatant, skill: AbilityData, target: Combatant, notes: PackedStringArray = []) -> BattleAction:
	if skill == null or skill.is_offensive():
		target = _aim(enemy, target)
	if skill != null and skill.cooldown_turns > 0:
		enemy.cooldowns[skill.id] = skill.cooldown_turns + 1
	if skill == null:
		return _run_attack(enemy, target, notes)
	return _run_skill(enemy, skill, target, {"notes": notes})


## Enemy intelligence: [param enemy] guards (and covers [param cover]).
func enemy_guard(enemy: Combatant, notes: PackedStringArray = [], cover: Combatant = null) -> BattleAction:
	enemy.guarding = true
	var action := BattleAction.new(BattleAction.Kind.GUARD, enemy, enemy)
	if cover != null and not cover.is_out():
		enemy.covering = cover
		action.target = cover
	action.notes.append_array(notes)
	return _finish(action, TurnTimeline.STANDARD)


## Enemy intelligence: [param enemy] spends a quick turn announcing (or
## holding) a telegraphed move on [param target].
func enemy_windup(enemy: Combatant, target: Combatant, notes: PackedStringArray) -> BattleAction:
	var action := BattleAction.new(BattleAction.Kind.WINDUP, enemy, target)
	action.ability = enemy.commitment.get("ability") as AbilityData
	action.notes.append_array(notes)
	return _finish(action, TurnTimeline.QUICK)


## Pair attacks the current actor can start (ADR 0017); see [Duos].
func get_duo_options() -> Array[Dictionary]:
	return Duos.options(self)


func use_duo(bond_id: StringName, target: Combatant = null) -> BattleAction:
	return Duos.use(self, bond_id, target)


func why_no_thicker_than_blood() -> String:
	return Duos.ttb_why_not(self)


func use_thicker_than_blood(target: Combatant = null) -> BattleAction:
	return Duos.use_ttb(self, target)


## Supply and Demand's loot: whatever [param on] carries, even if already
## lifted from once.
func loot(by: Combatant, on: Combatant, hit: BattleAction.Hit) -> void:
	var item: ItemData = on.state.data.steal_item
	if item != null and by.is_party():
		inventory.add(item)
		hit.stolen = item


## Takes [param fighter] out of the fight without a knockout (surrender,
## flight, retreat).
func depart(fighter: Combatant) -> void:
	_depart(fighter)


## The planned [param target] unless a duel, call-out or taunt overrides it.
func _aim(enemy: Combatant, target: Combatant) -> Combatant:
	var forced: Combatant = _constrained_target(enemy)
	if forced != null:
		return forced
	return target if target != null and not target.is_out() else _pick_party_target(enemy)


## What [param enemy] is going to do, once revealed (Read the Room): the
## move's name and target, or "" if unknown.
func describe_intent(enemy: Combatant) -> String:
	var told: String = enemy.kit.intent_text() if enemy.kit != null else ""
	if told != "":
		return told
	if not enemy.commitment.is_empty():
		var move: AbilityData = enemy.commitment["ability"]
		var aimed: Combatant = enemy.commitment.get("target") as Combatant
		var on: String = "everyone" if aimed == null else aimed.get_display_name()
		return "Winding up %s on %s" % [move.display_name, on]
	if not enemy.revealed or enemy.plan.is_empty():
		return ""
	var skill: AbilityData = enemy.plan["ability"]
	var target: Combatant = _aim(enemy, enemy.plan["target"]) if skill == null or skill.is_offensive() \
			else enemy.plan["target"]
	var move: String = "Attack" if skill == null else skill.display_name
	var text: String = "%s on %s" % [move, target.get_display_name() if target != null else "?"]
	if target != null and target.is_party() and (skill == null or skill.is_single_target()):
		var taker: Combatant = predict_interceptor(target)
		if taker != target:
			text += " (%s steps in)" % taker.get_display_name()
	return text


## Damage [param by] would do to [param on] before variance, criticals and
## guard. The design's starting rule, once per move per target.
static func base_damage(by: Combatant, on: Combatant, ability: AbilityData, power_override: int = -1,
		bypass: int = 0) -> int:
	var power: int = power_override if power_override >= 0 else (ability.power_percent if ability != null else 100)
	var hit: int = by.get_stat(&"attack") * power / 100
	var bypassed: int = maxi(bypass, ability.defense_bypass_percent if ability != null else 0)
	var defense: int = on.get_stat(&"defense") * (100 - bypassed) / 100
	return maxi(hit - defense / 2, 1)


## Chance, 0-100, that [param by] hits [param on], before evasion.
static func hit_chance(by: Combatant, on: Combatant) -> int:
	return clampi(100 + by.get_stat(&"technique") / 2 - on.get_stat(&"luck"), MIN_HIT_CHANCE, MAX_HIT_CHANCE)


## Chance, 0-100, that [param by] hits [param on] after [param on]'s
## evasion points (Boxer style, Darius at Heat 4).
static func hit_odds(by: Combatant, on: Combatant) -> int:
	var evasion: int = on.get_points(&"evasion")
	var base: int = mini(hit_chance(by, on) + by.get_points(&"accuracy"), MAX_HIT_CHANCE)
	if evasion <= 0:
		return base
	return maxi(base - evasion, MIN_HIT_AFTER_EVASION)


## Chance, 0-100, of a critical from [param by] with [param ability]:
## half LCK plus the move's bonus (capped), then crit points from statuses
## and kits (Darius's Heat) on top.
static func crit_chance(by: Combatant, ability: AbilityData) -> int:
	var bonus: int = ability.crit_bonus if ability != null else 0
	return clampi(clampi(by.get_stat(&"luck") / 2 + bonus, 0, MAX_CRIT_CHANCE) + by.get_points(&"crit"), 0, 100)


# ---- resolution -----------------------------------------------------------

func _run_attack(by: Combatant, target: Combatant, notes: PackedStringArray = []) -> BattleAction:
	var action := BattleAction.new(BattleAction.Kind.ATTACK, by, target)
	action.notes.append_array(notes)
	action.bonus = by.on_bonus_turn
	var reached: Combatant = _intercept(target)
	var basic: AbilityData = _basic_attack(by)
	var hit: BattleAction.Hit = _strike(action, by, reached, basic,
			{"single": true, "intercepted": reached != target})
	if reached != target:
		hit.intercepted_for = target
		hit.by_watch = _last_by_watch
	if not hit.missed:
		action.actor_stamina = by.state.restore_stamina(stamina_gain(by, ATTACK_SP))
		if basic != null and not reached.is_out():
			_after_hit(by, reached, basic, hit)
	_maybe_counter(action, by, reached, basic, hit)
	return _finish(action, attack_recovery(by))


## A kit's version of the basic attack (Darius's extra hit at Heat 3, style
## stagger), or null for the plain one.
func _basic_attack(by: Combatant) -> AbilityData:
	if by.kit == null and not by.is_party():
		return null
	var basic := AbilityData.new()
	basic.id = &"attack"
	basic.display_name = "Attack"
	# The weapon in use sets the basic attack (docs/COMBAT_DESIGN.md, "Melee
	# weapons"): bare hands are the UNARMED family.
	var power: int = by.state.get_basic_power() if by.is_party() and not by.is_equipment_disabled() else 100
	basic.power_percent = power + (by.kit.basic_attack_bonus() if by.kit != null else 0)
	basic.hits = by.kit.basic_attack_hits() if by.kit != null else 1
	if by.is_party() and not by.is_equipment_disabled():
		basic.stagger_chance = by.state.get_basic_stagger()
	basic.tags.assign(BASIC_TAGS)
	var family_tag: StringName = WEAPON_TAGS.get(by.state.get_weapon_family() if by.is_party() else EquipmentData.Family.UNARMED, &"")
	if family_tag != &"" and not basic.tags.has(family_tag):
		basic.tags.append(family_tag)
	return basic


## Recovery of [param by]'s basic attack: the weapon's speed (quick bare
## hands, standard nightstick, heavy sledgehammer). Enemies use standard.
func attack_recovery(by: Combatant = null) -> float:
	var who: Combatant = by if by != null else _current
	if who == null or not who.is_party() or who.is_equipment_disabled():
		return TurnTimeline.STANDARD
	return who.state.get_basic_recovery()


## Runs [param ability]. [param opts]: "pick" (Hostile Takeover's buff),
## "free" (no SP: a call), "kind", "title", "cut_ins", "notes".
func _run_skill(by: Combatant, ability: AbilityData, target: Combatant, opts: Dictionary = {}) -> BattleAction:
	var used: AbilityData = by.kit.resolve_skill(ability) if by.kit != null else ability
	if not opts.get("free", false):
		by.state.spend_stamina(by.cost_of(ability))
	var action := BattleAction.new(opts.get("kind", BattleAction.Kind.SPECIAL), by, target)
	action.ability = ability
	action.charged = _running_queued
	action.bonus = by.on_bonus_turn
	action.title = opts.get("title", "")
	action.cut_ins.assign(opts.get("cut_ins", []))
	action.notes.append_array(opts.get("notes", PackedStringArray()))
	if used != ability:
		action.notes.append("(%s at %d%%)" % [used.display_name, used.power_percent])
	if used.effect == &"sit_down":
		return _sit_down(action)
	var aimed: Array[Combatant] = []
	if used.is_single_target():
		aimed.append(target if target != null else _first_target(by, used))
	elif used.target == AbilityData.Target.SELF:
		aimed.append(by)
	else:
		aimed = _targets_for(by, used.target)
	if action.kind == BattleAction.Kind.CALL and used.id == SITE_CLEARANCE:
		_site_clearance(action, aimed)
	for on: Combatant in aimed:
		if on == null:
			continue
		if on.is_enemy_of(by):
			var single: bool = used.is_single_target()
			var reached: Combatant = _intercept(on, used.power_percent > 0) if single else on
			var hit: BattleAction.Hit
			if used.remove_foe and not reached.is_boss():
				hit = action.add_hit(BattleAction.Hit.new(reached))
				_depart(reached)
				hit.departed = true
			elif used.power_percent > 0:
				hit = _strike(action, by, reached, used, {"single": single, "intercepted": reached != on})
			else:
				hit = action.add_hit(BattleAction.Hit.new(reached))
			if reached != on:
				hit.intercepted_for = on
				hit.by_watch = _last_by_watch
			if not hit.missed and used.steal:
				_steal(by, reached, hit)
			if not hit.missed and not reached.is_out():
				_after_hit(by, reached, used, hit)
				_effect_on_foe(action, by, reached, used, hit, opts)
			if used.effect == &"dread" and not reached.is_out():
				_apply_dread(by, reached, used, hit)
			if single and used.power_percent > 0:
				_maybe_counter(action, by, reached, used, hit)
		elif used.effect == &"put_on_my_tab":
			_put_on_my_tab(action, by, on, opts.get("pick", 0))
		else:
			_support(action, by, on, used)
	if used.effect == &"double_or_nothing":
		_double_or_nothing(action, by)
	if used.effect == &"bah_gawd" and action.hits.any(func(h: BattleAction.Hit) -> bool: return not h.missed):
		action.callouts.append("CRASH!")
	var recovery: float = ability.get_recovery()
	# One-handed blunt proficiency: flexible recovery.
	if recovery > TurnTimeline.STANDARD and by.passive(&"recovery_flex") != null:
		recovery = TurnTimeline.STANDARD
	return _finish(action, recovery)


## The Shop Steward: during Site Clearance the wearer taps the handle twice
## and the crew hits the marked target's guard first (a guarding foe if
## there is one, else the first). Moves the mark to the front.
func _site_clearance(action: BattleAction, aimed: Array[Combatant]) -> void:
	var wearer: Combatant = null
	for member: Combatant in get_living_party():
		if member.passive(&"site_clearance_marks") != null:
			wearer = member
			break
	if wearer == null or aimed.is_empty():
		return
	var mark: Combatant = aimed[0]
	for foe: Combatant in aimed:
		if foe.guarding:
			mark = foe
			break
	aimed.erase(mark)
	aimed.push_front(mark)
	action.notes.append("%s taps the handle twice." % wearer.get_display_name())
	if mark.guarding:
		mark.guarding = false
		mark.exposed = true
		action.notes.append("%s's guard is broken." % mark.get_display_name())


func _first_target(by: Combatant, ability: AbilityData) -> Combatant:
	var targets: Array[Combatant] = _targets_for(by, ability.target)
	return targets[0] if not targets.is_empty() else null


## Protection: someone covering [param target] takes this single-target
## attack instead. One interception per cover. Deliberate cover (I Got You)
## resolves first and leaves Ettore's Watch ready; otherwise a pending
## watch mark is spent for the whole action, even if the wearer then
## dodges. Group damage and damage over time never come through here.
func _intercept(target: Combatant, attack: bool = true) -> Combatant:
	_last_by_watch = false
	for guard_ally: Combatant in get_everyone():
		if guard_ally.covering == target and guard_ally != target and not guard_ally.is_out() \
				and not guard_ally.is_enemy_of(target):
			guard_ally.covering = null
			return guard_ally
	if attack and _watch.has(target):
		var wearer: Combatant = _watch[target]
		_watch.erase(target)
		if not wearer.is_out() and not wearer.is_dueling():
			_last_by_watch = true
			return wearer
	return target


## Hit or dodge, then damage, then fatal protection. [param opts]:
## "single" (a single-target move: You Missed can dodge it), "intercepted"
## (taken for someone else), "counter", "weakness" (count as hitting a
## weakness), "bypass" (percent of VIT ignored), "never_miss", "force_crit",
## "power" (override).
func _strike(action: BattleAction, by: Combatant, on: Combatant, ability: AbilityData,
		opts: Dictionary = {}) -> BattleAction.Hit:
	_acting = action
	var hit := BattleAction.Hit.new(on)
	if opts.get("counter", false):
		hit.by = by
		hit.counter = true
	# Juke: the next attack aimed at them misses, whatever it is.
	var juke: StatusEffect = on.find_status(&"sure_dodge") if on.is_enemy_of(by) else null
	if juke != null:
		on.remove_status(juke)
		hit.missed = true
		hit.auto_dodged = true
		return action.add_hit(hit)
	if opts.get("single", false) and on.is_enemy_of(by) and (ability == null or ability.counterable):
		var dodge: StatusEffect = on.find_status(&"auto_dodge")
		if dodge != null:
			on.remove_status(dodge)
			hit.missed = true
			hit.auto_dodged = true
			return action.add_hit(hit)
	var never: bool = opts.get("never_miss", false) or (ability != null and ability.never_misses) \
			or (by.gear != null and by.gear.never_misses(ability))
	if not never:
		var odds: int = hit_odds(by, on)
		if odds < 100 and _rng.randi_range(1, 100) > odds:
			hit.missed = true
			return action.add_hit(hit)
	var power: int = opts.get("power", -1)
	if power < 0 and ability != null and ability.opening_power_percent > 0 and by.turns_taken == 0:
		power = ability.opening_power_percent
	var bypass: int = maxi(opts.get("bypass", 0), by.state.get_defense_bypass() if not by.is_equipment_disabled() else 0)
	var damage: int = base_damage(by, on, ability, power, bypass)
	var spread: int = damage * DAMAGE_VARIANCE_PERCENT / 100
	damage = maxi(damage + _rng.randi_range(-spread, spread), 1)
	var percent: int = 0
	if by.kit != null:
		percent += by.kit.damage_percent(ability, opts.get("single", true))
		percent += by.kit.strike_percent(on, ability, opts)
	if by.gear != null:
		percent += by.gear.damage_percent(ability, opts.get("single", true))
		percent += by.gear.strike_percent(on, ability, opts)
	if percent != 0:
		damage = maxi(damage * (100 + percent) / 100, 1)
	var tags: Array[StringName] = ability.tags if ability != null and not ability.tags.is_empty() else BASIC_TAGS
	if opts.get("weakness", false) or on.state.data.weaknesses.any(func(t: StringName) -> bool: return tags.has(t)):
		hit.weakness = true
		damage = damage * WEAKNESS_PERCENT / 100
	var forced: bool = opts.get("force_crit", false) or (ability != null and (ability.always_crit
			or (ability.crit_if_staggered and on.staggered))) or (by.gear != null and by.gear.forces_crit(on, ability))
	# Put It on My Tab: the next ordinary damaging action against the chosen
	# target is a guaranteed critical.
	if by.tab_target == on and on != null and not opts.get("counter", false) \
			and action.kind in [BattleAction.Kind.ATTACK, BattleAction.Kind.SPECIAL]:
		forced = true
		hit.on_the_tab = true
	if forced:
		hit.critical = true
	else:
		var crit: int = crit_chance(by, ability)
		if crit > 0 and _rng.randi_range(1, 100) <= crit:
			hit.critical = true
	if hit.critical:
		damage = damage * (CRITICAL_PERCENT + (by.gear.crit_damage_percent() if by.gear != null else 0)) / 100
	if on.exposed:
		hit.exposed_bonus = true
		on.exposed = false
		damage = damage * EXPOSED_PERCENT / 100
	if on.staggered:
		damage = damage * STAGGER_FINISH_PERCENT / 100
	var crit_through: bool = hit.critical and by.passive(&"crit_ignores_guard") != null
	if not crit_through and (on.guarding or (opts.get("intercepted", false) and on.kit != null and on.kit.guards_interceptions())):
		hit.guarded = true
		# Fist weapons trade defensive options: their Guard lets more through.
		var through: int = on.state.get_guard_percent() if on.is_party() and not on.is_equipment_disabled() else GUARD_PERCENT
		damage = maxi(damage * through / 100, 1)
	# Taking a hit for someone: Defensive proficiency, Night Shift.
	if opts.get("intercepted", false):
		var less: int = on.passive_amount(&"intercept_reduction")
		if less > 0:
			damage = maxi(damage * (100 - less) / 100, 1)
	if ability != null and ability.execute_below_percent > 0 and not on.is_boss() \
			and on.state.health * 100 <= on.state.get_max_health() * ability.execute_below_percent:
		hit.executed = true
		damage = on.state.health
	damage = _fatal_protection(hit, damage)
	hit.damage = on.state.take_damage(damage)
	if on.is_out() and by.kit != null and by.kit.is_nonlethal():
		hit.nonlethal = true
	var count: int = ability.hits if ability != null else 1
	hit.parts = _split(hit.damage, count)
	return action.add_hit(hit)


## Public for kits: [method _strike], then on-hit effects if the target is
## still standing.
func strike(action: BattleAction, by: Combatant, on: Combatant, ability: AbilityData,
		opts: Dictionary = {}) -> BattleAction.Hit:
	var hit: BattleAction.Hit = _strike(action, by, on, ability, opts)
	if ability != null and not hit.missed and not on.is_out():
		_after_hit(by, on, ability, hit)
	return hit


## Fatal protection, in order: a survive-fatal status (Golden Hour), then
## kits (Emergency Response), then [member fatal_guards].
func _fatal_protection(hit: BattleAction.Hit, damage: int) -> int:
	var on: Combatant = hit.target
	if damage < on.state.health:
		return damage
	var keep: StatusEffect = on.find_status(&"survive_fatal")
	if keep != null:
		on.remove_status(keep)
		hit.survived = true
		return on.state.health - 1
	for kit: CombatKit in get_kits():
		if damage >= on.state.health:
			damage = kit.fatal_guard(hit, damage)
	for guard_rule: Callable in fatal_guards:
		if damage >= on.state.health:
			damage = guard_rule.call(hit, damage)
	return damage


## A counter from [param on] against [param by] after a single-target
## physical attack: guaranteed after You Missed's dodge, else on a roll of
## [param on]'s counter points. No counters of counters.
func _maybe_counter(action: BattleAction, by: Combatant, on: Combatant, ability: AbilityData,
		hit: BattleAction.Hit) -> void:
	if _countering or on.is_out() or by.is_out() or not on.is_enemy_of(by):
		return
	if ability != null and not ability.counterable:
		return
	# Whitestone Athletic Club Jacket: counter after covering an ally. One
	# counter either way (duplicates merge).
	var covered: bool = hit.intercepted_for != null and not hit.missed and on.passive(&"counter_after_cover") != null
	var chance: int = 100 if hit.auto_dodged or covered else on.get_points(&"counter")
	var move: StringName = ability.id if ability != null else &"attack"
	if on.state.data.traits.has(&"reads_patterns") and _last_move.get(by, &"") == move:
		chance += PATTERN_COUNTER_BONUS
	_last_move[by] = move
	if chance <= 0 or not roll(chance):
		return
	_countering = true
	var basic: AbilityData = _basic_attack(on)
	var back: BattleAction.Hit = _strike(action, on, by, basic, {"single": true, "counter": true})
	if not back.missed and on.is_party():
		counters_landed += 1
	if not back.missed and not by.is_out():
		for effect: StatusEffect in on.statuses:
			var st: StatusData = effect.data.counter_status
			if st != null and roll(_status_odds(on, by, effect.data.counter_stun_chance)) and by.add_status(st, on):
				back.statuses_added.append(st)
				break
	_countering = false


## On-hit effects against an enemy that's still standing.
func _after_hit(by: Combatant, on: Combatant, ability: AbilityData, hit: BattleAction.Hit) -> void:
	if ability.interrupt_work > 0 and not hit.counter:
		# Cut the Line (ADR 0037): delays a charge or a held telegraph.
		interrupt(on, float(ability.interrupt_work), hit)
	if ability.guard_break:
		on.guarding = false
		on.exposed = true
		hit.guard_broken = true
	var stagger: int = ability.stagger_chance
	if by.kit != null and ability.power_percent > 0:
		stagger += by.kit.stagger_bonus()
	if by.gear != null and ability.power_percent > 0:
		stagger += by.gear.stagger_bonus()
	if on.is_boss() and by.passive(&"boss_stagger_double") != null:
		stagger *= 2
	if stagger > 0 and not on.staggered and not on.resists_displacement() \
			and _rng.randi_range(1, 100) <= _status_odds(by, on, stagger):
		on.staggered = true
		hit.staggered = true
		timeline.shift(on, STAGGER_DELAY)
		hit.work_shift += STAGGER_DELAY
	if ability.effect != &"take_it_outside":
		for status: StatusData in ability.statuses:
			if _rng.randi_range(1, 100) <= _status_odds(by, on, ability.status_chance, status) \
					and on.add_status(status, by):
				hit.statuses_added.append(status)
			else:
				hit.resisted = true
	if ability.dispel:
		hit.statuses_removed += on.clear_statuses(false)
	_shift(on, ability, hit)
	if by.gear != null and ability.power_percent > 0 and not hit.missed and not on.is_out():
		by.gear.after_hit(on, ability, hit)


## Moves handled in code: Read the Room, Hostile Takeover, Take It Outside.
func _effect_on_foe(action: BattleAction, by: Combatant, on: Combatant, ability: AbilityData,
		hit: BattleAction.Hit, opts: Dictionary) -> void:
	match ability.effect:
		&"read_the_room":
			on.revealed = true
			if on.plan.is_empty():
				on.plan = _plan(on)
		&"hostile_takeover":
			var buffs: Array[StatusEffect] = on.get_buffs()
			if not buffs.is_empty():
				var taken: StatusEffect = buffs[clampi(opts.get("pick", 0), 0, buffs.size() - 1)]
				on.remove_status(taken)
				by.take_status(taken, by)
				hit.buff_taken = taken.data
		&"take_it_outside":
			if on.is_boss():
				on.forced_target = by
				action.notes.append("%s will take %s's next hit." % [by.get_display_name(), on.get_display_name()])
			elif not ability.statuses.is_empty():
				var duel: StatusData = ability.statuses[0]
				if on.add_status(duel, by):
					by.add_status(duel, by)
					on.duel_partner = by
					by.duel_partner = on
					hit.statuses_added.append(duel)


## Cuando Lleguemos a Casa: Dread on [param on]. At the end of its third
## turn from now one unavoidable hit lands. Reapplying neither stacks nor
## postpones it.
func _apply_dread(by: Combatant, on: Combatant, ability: AbilityData, hit: BattleAction.Hit) -> void:
	if on.dread_turns > 0:
		hit.resisted = true
		return
	on.dread_turns = DREAD_TURNS
	on.dread_by = by
	on.dread_power = ability.dread_power_percent
	hit.dread = true


## The end of [param actor]'s turn: Dread counts down, and on zero the hit
## lands, with no dodge, counter or accuracy check.
func _tick_dread(actor: Combatant, action: BattleAction) -> void:
	if actor.dread_turns <= 0 or actor.is_out():
		return
	actor.dread_turns -= 1
	if actor.dread_turns > 0:
		return
	var by: Combatant = actor.dread_by
	var power: int = actor.dread_power
	actor.dread_by = null
	var hit: BattleAction.Hit = _strike(action, by, actor, null, {"never_miss": true, "power": power})
	hit.by = by
	hit.dread = true
	action.notes.append("You knew this was coming.")


## Put It on My Tab: Darius spends three Heat; [param ally] moves up and their
## next ordinary damaging action against the chosen enemy (index
## [param pick] into the living enemies) is a guaranteed critical.
func _put_on_my_tab(action: BattleAction, by: Combatant, ally: Combatant, pick: int) -> void:
	var foes: Array[Combatant] = get_living_enemies()
	var hit := BattleAction.Hit.new(ally)
	if foes.is_empty() or ally == by or ally.is_out() or ally.tab_target != null:
		# No self-target, no stacking: nothing spent.
		action.add_hit(hit)
		return
	var mark: Combatant = foes[clampi(pick, 0, foes.size() - 1)]
	if by.kit != null:
		by.kit.call(&"spend_for_tab")
	ally.tab_target = mark
	ally.tab_from = by
	hit.work_shift = shift_turn(ally, -ADVANCE_WORK)
	action.notes.append("%s's next hit on %s is on the tab." % [ally.get_display_name(), mark.get_display_name()])
	action.add_hit(hit)


func _steal(by: Combatant, on: Combatant, hit: BattleAction.Hit) -> void:
	var item: ItemData = on.state.data.steal_item
	if item == null or on.stolen_from or not by.is_party():
		return
	on.stolen_from = true
	inventory.add(item)
	hit.stolen = item


## Takes [param fighter] out of the fight without a knockout.
func _depart(fighter: Combatant) -> void:
	fighter.departed = true
	if timeline.has(fighter):
		timeline.remove(fighter)
	ready_party.erase(fighter)
	_queued.erase(fighter)
	fighter.clear_for_knockout()


## The Sit-Down: everyone left takes the terms.
func _sit_down(action: BattleAction) -> BattleAction:
	for enemy: Combatant in get_living_enemies():
		var hit := BattleAction.Hit.new(enemy)
		hit.departed = true
		action.add_hit(hit)
		_depart(enemy)
	peaceful = true
	return _finish(action, action.ability.get_recovery())


func _double_or_nothing(action: BattleAction, by: Combatant) -> void:
	var chance: int = by.kit.double_chance() if by.kit != null else 50
	if roll(chance):
		if by.on_bonus_turn:
			action.notes.append("Double, but a bonus action can't grant another.")
		else:
			by.bonus_pending = true
			action.notes.append("Double: %s goes again." % by.get_display_name())
	else:
		by.skip_next = true
		action.notes.append("Nothing: %s loses the next turn." % by.get_display_name())


## Healing, revival, SP, cleansing, buffs, cover and queue moves on allies.
func _support(action: BattleAction, by: Combatant, on: Combatant, ability: AbilityData) -> void:
	var hit := BattleAction.Hit.new(on)
	if ability.revive_percent > 0 and on.is_out():
		revive(on, on.state.get_max_health() * ability.revive_percent / 100)
		hit.revived = true
		hit.healed = on.state.health
	else:
		if ability.heal_percent > 0 and not on.is_out():
			var amount: int = on.state.get_max_health() * ability.heal_percent / 100
			hit.healed += on.state.heal(amount * (100 + by.get_stat(&"technique")) / 100)
		if ability.heal_missing_percent > 0 and not on.is_out():
			var missing: int = on.state.get_max_health() - on.state.health
			var amount: int = missing * ability.heal_missing_percent / 100
			hit.healed += on.state.heal(amount * (100 + by.get_stat(&"technique")) / 100)
	# Swiss Automatic: more from Alex's calls.
	var boost: int = by.gear.support_percent(ability) if by.gear != null else 0
	if boost > 0 and hit.healed > 0 and not hit.revived:
		hit.healed += on.state.heal(hit.healed * boost / 100)
	if ability.restore_stamina > 0 and not on.is_out():
		hit.stamina = on.state.restore_stamina(ability.restore_stamina * (100 + boost) / 100)
	if ability.cleanse:
		hit.statuses_removed += on.clear_statuses(true)
	elif ability.cleanse_one:
		hit.statuses_removed += on.clear_one_harmful()
	for status: StatusData in ability.statuses:
		if on.add_status(status, by):
			hit.statuses_added.append(status)
		else:
			hit.resisted = true
	if ability.intercept and on != by:
		by.covering = on
	_shift(on, ability, hit)
	action.add_hit(hit)


## A weighted pick for kits (a boss choosing whom to mark): the index of
## [param weights] chosen, reading the fight's RNG once.
func pick_weighted(weights: Array[int]) -> int:
	var total: int = 0
	for w: int in weights:
		total += maxi(w, 0)
	if total <= 0:
		return -1
	var at: int = _rng.randi_range(1, total)
	for i: int in weights.size():
		at -= maxi(weights[i], 0)
		if at <= 0:
			return i
	return weights.size() - 1


## SP a fighter gets back from an attack or a guard: halved while Pressure
## (status tag &"pressured") is on them.
func stamina_gain(on: Combatant, amount: int) -> int:
	for effect: StatusEffect in on.statuses:
		if effect.data.tags.has(&"pressured"):
			return amount / 2
	return amount


## Public for kits: heals [param on] by [param amount]; returns what took.
func heal(on: Combatant, amount: int) -> int:
	return on.state.heal(maxi(amount, 0))


## Brings a fallen party member back with [param health] HP, into the queue
## with full work to go.
func revive(on: Combatant, health: int) -> int:
	if not on.state.is_defeated():
		return 0
	on.state.revive(health)
	timeline.add(on, TurnTimeline.START_WORK)
	return on.state.health


## Public for kits: moves [param on]'s turn by [param amount] work.
func shift_turn(on: Combatant, amount: float) -> float:
	if not timeline.has(on):
		return 0.0
	var before: float = timeline.get_work(on)
	timeline.shift(on, amount)
	return timeline.get_work(on) - before


func _shift(on: Combatant, ability: AbilityData, hit: BattleAction.Hit) -> void:
	if not timeline.has(on):
		return
	if ability.immediate:
		var before: float = timeline.get_work(on)
		timeline.shift(on, -TurnTimeline.MAX_WORK)
		hit.work_shift -= before
	elif ability.shift_work != 0:
		if ability.shift_work > 0 and on.resists_displacement():
			hit.resisted = true
			return
		var before: float = timeline.get_work(on)
		timeline.shift(on, ability.shift_work)
		hit.work_shift += timeline.get_work(on) - before


## Status and stagger odds: the move's chance plus half the TEC edge over
## the target's LCK, plus the user's kit bonus (Operator style).
func _status_odds(by: Combatant, on: Combatant, chance: int, status: StatusData = null) -> int:
	var bonus: int = by.kit.status_bonus() if by.kit != null else 0
	# The first draw's morale: Panic makes intimidation land more easily,
	# Resolve resists it.
	if status != null and status.tags.has(&"intimidation"):
		for effect: StatusEffect in on.statuses:
			if effect.data.tags.has(&"intimidation_vulnerable"):
				bonus += 20
			if effect.data.tags.has(&"intimidation_resistant"):
				bonus -= 25
	var odds: int = clampi(chance + bonus + (by.get_stat(&"technique") - on.get_stat(&"luck")) / 2, 0, 100)
	if status != null and status.tags.has(&"confusion"):
		odds = maxi(0, odds - on.passive_amount(&"confusion_resist"))
	return odds


## Public for kits: ends the actor's turn with [param recovery] and
## resolves everything that follows. Returns [param action].
## The seed this fight's generator started from (an enemy mind seeds its own
## generator from it, so it never draws from the fight's rolls).
func get_seed() -> int:
	return _rng.seed


## Takes the piece [param on] wears in [param slot] out of the fight (Crack
## Shot). It goes back on when the fight ends. Returns it, or null if the
## slot was empty.
func disable_gear(on: Combatant, slot: EquipmentData.Slot) -> EquipmentData:
	var item: EquipmentData = on.state.unequip(slot)
	if item != null:
		disabled_gear.append({"state": on.state, "slot": slot, "item": item})
	return item


func _restore_gear() -> void:
	for entry: Dictionary in disabled_gear:
		(entry["state"] as CharacterState).equip(entry["item"] as EquipmentData, int(entry["slot"]))
	disabled_gear.clear()


func finish(action: BattleAction, recovery: float = TurnTimeline.STANDARD) -> BattleAction:
	return _finish(action, recovery)


## End of the actor's turn, then knockouts, meters, reactions, the result
## and the next turn (a bonus action first, if one was granted).
func _finish(action: BattleAction, recovery: float) -> BattleAction:
	var actor: Combatant = action.actor
	if actor.kit != null:
		recovery += actor.kit.recovery_extra()
	var efficiency: int = actor.recovery_percent()
	if efficiency != 0:
		recovery = recovery * (100 + efficiency) / 100.0
	_end_turn(actor, recovery, action)
	firearms.on_action(action)
	if not actor.is_party():
		if action.target != null and action.target.is_party():
			actor.last_target = action.target
		for fighter: Combatant in get_everyone():
			fighter.tick_enemy_action_statuses()
		if action.target != null and action.target.is_party():
			actor.forced_target = null
	_resolve_after(action)
	if actor.bonus_pending and not actor.is_out() and timeline.has(actor):
		actor.bonus_pending = false
		actor.next_is_bonus = true
		timeline.shift(actor, -TurnTimeline.MAX_WORK)
	action_resolved.emit(action)
	if not _check_end():
		_next_turn()
	return action


## Knockouts, then kits' meters, then reactions (Tina's orders, the hooks in
## [member reactions]), then knockouts again.
func _resolve_after(action: BattleAction) -> void:
	_collect_knockouts(action)
	_mark_watch(action)
	for kit: CombatKit in get_kits():
		kit.on_action(action)
	for kit: CombatKit in get_kits():
		kit.react(action)
	for reaction: Callable in reactions:
		reaction.call(self, action)
	_collect_knockouts(action)
	if mind != null:
		mind.observe(action)


func _end_turn(actor: Combatant, recovery: float, action: BattleAction) -> void:
	if not actor.is_out():
		var tick: int = 0
		for effect: StatusEffect in actor.statuses:
			tick += actor.state.get_max_health() * effect.data.tick_percent / 100
		if tick > 0:
			action.tick_damage = actor.state.take_damage(tick)
		elif tick < 0:
			var back: int = actor.state.heal(-tick)
			if back > 0:
				action.other_healing.append({"by": _regeneration_source(actor), "on": actor, "amount": back})
		actor.tick_statuses()
	_tick_dread(actor, action)
	# Put It on My Tab expires after the recipient's next normal turn, even
	# if they Guard.
	if actor.tab_target != null and action.is_normal():
		actor.tab_target = null
		actor.tab_from = null
	if action.kind != BattleAction.Kind.STUNNED:
		actor.stun_immune = false
	actor.turns_taken += 1
	_current = null
	ready_party.erase(actor)
	_queued.erase(actor)
	if timeline.has(actor):
		# A committing move leaves its user recovering (ADR 0037).
		var recovering: float = float(action.ability.recovery_work) if action.ability != null \
				and action.kind in [BattleAction.Kind.ATTACK, BattleAction.Kind.SPECIAL,
				BattleAction.Kind.CALL, BattleAction.Kind.ULTIMATE] else 0.0
		if actor.kit != null:
			recovering += actor.kit.recovering_extra(action)
		timeline.finish_turn(actor, recovery, recovering)


## Who gave [param actor] its strongest regeneration (itself if nobody did),
## for [member BattleAction.other_healing].
func _regeneration_source(actor: Combatant) -> Combatant:
	var best: StatusEffect = null
	for effect: StatusEffect in actor.statuses:
		if effect.data.tick_percent < 0 and (best == null or effect.data.tick_percent < best.data.tick_percent):
			best = effect
	return best.source if best != null and best.source != null else actor


func _collect_knockouts(action: BattleAction) -> void:
	for fighter: Combatant in get_everyone():
		if fighter.is_out() and not fighter.departed and fighter.kit != null and fighter.kit.hold_knockout(action):
			continue
		if fighter.is_out() and timeline.has(fighter):
			# At zero HP, out of the queue until revived; a held turn or a
			# charged action is lost.
			timeline.remove(fighter)
			ready_party.erase(fighter)
			_queued.erase(fighter)
			fighter.clear_for_knockout()
			if not fighter.departed and not action.knocked_out.has(fighter):
				action.knocked_out.append(fighter)
	_clear_watch()


## After every action: back to a ready party member if one is waiting (the
## one the player picked last, if still ready), else, unless the clock is
## run in real time, on to the next fighter whose gauge fills.
func _next_turn() -> void:
	for member: Combatant in ready_party.duplicate():
		if is_over():
			return
		if ready_party.has(member) and _loses_turn(member):
			ready_party.erase(member)
			_lose_turn(member)
	if is_over():
		return
	if not ready_party.is_empty():
		_current = _selected if ready_party.has(_selected) else ready_party[0]
		timeline.begin(_current)
		_snapshot_health()
		return
	_current = null
	while not realtime and not is_over() and _current == null:
		if timeline.get_actors().is_empty():
			return
		_run_clock(INF)


## Realtime (the combat scene): runs the clock for up to [param time] while
## nobody is acting, stopping early when someone's gauge fills or a charge
## goes off. Ready party members wait without stopping it. Returns the
## clock time used (0 while an enemy is about to act or the fight is over).
func advance(time: float) -> float:
	if is_over() or time <= 0.0 or (_current != null and not _current.is_party()):
		return 0.0
	return _run_clock(time)


## True while an enemy whose gauge filled is waiting for
## [method run_enemy_turn] (the scene shows its intent first).
func is_enemy_turn() -> bool:
	return not is_over() and _current != null and not _current.is_party()


## Picks which ready party member the next command is for. False if
## [param member] isn't ready or an enemy is acting.
func select(member: Combatant) -> bool:
	if is_over() or not ready_party.has(member) or is_enemy_turn():
		return false
	_current = member
	_selected = member
	timeline.begin(member)
	_snapshot_health()
	return true


## How full [param fighter]'s ATB gauge is, 0 to 1.
func get_gauge(fighter: Combatant) -> float:
	return timeline.get_gauge(fighter)


## True while [param fighter] prepares a charged action (or an enemy holds a
## telegraphed move): the moment an interruption can land.
func is_charging(fighter: Combatant) -> bool:
	return _queued.has(fighter) or (not fighter.is_party() and not fighter.commitment.is_empty())


## True while [param fighter] can be punished (Easy Money): staggered, left
## open (a broken guard, a blow that failed), or still recovering from a
## heavy commitment. Not while it merely holds a telegraph: that is the
## moment to answer it (or Cut the Line), and the opening comes after.
func is_vulnerable(fighter: Combatant) -> bool:
	return not fighter.is_out() and (fighter.staggered or fighter.exposed or timeline.is_recovering(fighter))


## The charged action [param fighter] is preparing, or null.
func get_queued_ability(fighter: Combatant) -> AbilityData:
	return _queued[fighter].get("ability") as AbilityData if _queued.has(fighter) else null


## True while a charged command is going off (rather than being chosen).
func is_running_charge() -> bool:
	return _running_queued


## Charge work [param ability] needs before it goes off for [param by].
func charge_of(by: Combatant, ability: AbilityData) -> float:
	if ability == null or ability.charge_work <= 0:
		return 0.0
	var work: float = float(ability.charge_work)
	if by != null and by.kit != null:
		work = work * maxi(100 + by.kit.charge_percent(ability), 0) / 100.0
	return work


## If [param ability] charges, the current party member starts preparing it
## (their turn ends; [param run], the same command as
## [code]func(target: Combatant) -> BattleAction[/code], goes off when the
## charge is done) and the announcement is returned. Null if it doesn't
## charge.
func _charge(ability: AbilityData, target: Combatant, run: Callable) -> BattleAction:
	if _running_queued or _current == null or not _current.is_party():
		return null
	var work: float = charge_of(_current, ability)
	if work <= 0.0:
		return null
	var actor: Combatant = _current
	_queued[actor] = {"run": run, "ability": ability, "target": target}
	ready_party.erase(actor)
	_current = null
	timeline.start_charge(actor, work, ability.priority)
	var action := BattleAction.new(BattleAction.Kind.CHARGE, actor, target)
	action.ability = ability
	action.notes.append("%s prepares %s." % [actor.get_display_name(), ability.display_name])
	if actor.kit != null:
		action.cut_ins.assign(actor.kit.on_charge(ability))
	action_resolved.emit(action)
	charge_changed.emit(actor)
	_next_turn()
	return action


## A charged action's time is up: it goes off now, at its target if it can,
## else wherever it still can. If nothing is left to aim at, the fighter
## gets their turn back.
func _release(actor: Combatant) -> void:
	var queued: Dictionary = _queued[actor]
	_queued.erase(actor)
	if _current != null and _current.is_party() and _current != actor:
		_selected = _current
	_current = actor
	timeline.begin(actor)
	_snapshot_health()
	_running_queued = true
	var run: Callable = queued["run"]
	var done: BattleAction = run.call(queued.get("target") as Combatant)
	if done == null and queued.get("target") != null:
		var fallback: Array[Combatant] = get_targets(queued["ability"] as AbilityData)
		if not fallback.is_empty():
			done = run.call(fallback[0])
	_running_queued = false
	if done == null and not is_over():
		# Nothing left to do it to: the turn comes back.
		_current = null
		_make_ready(actor, false)
	charge_changed.emit(actor)


## Delays [param on]'s charged action or telegraphed move by up to
## [param work] (Cut the Line). Each interruption the same fighter takes is
## worth less than the last, bosses and moves that can't be interrupted
## shrug it off. Returns the delay that landed.
func interrupt(on: Combatant, work: float, hit: BattleAction.Hit = null) -> float:
	if work <= 0.0 or on.is_out() or not timeline.has(on) or not is_charging(on):
		return 0.0
	var ability: AbilityData = get_queued_ability(on)
	if ability == null and not on.is_party():
		ability = on.commitment.get("ability") as AbilityData
	if ability != null and not ability.interruptible:
		if hit != null:
			hit.resisted = true
		return 0.0
	var taken: int = _interrupts_taken.get(on, 0)
	var delay: float = work / float(1 + taken)
	if on.is_boss():
		delay *= 0.5
	_interrupts_taken[on] = taken + 1
	var before: float = timeline.get_work(on)
	timeline.shift(on, delay)
	var landed: float = timeline.get_work(on) - before
	if hit != null:
		hit.work_shift += landed
		hit.interrupted = landed > 0.0
	charge_changed.emit(on)
	return landed


## Runs the clock to the next event or for [param limit], counting beats on
## the way, and starts whatever is due. Returns the time used.
func _run_clock(limit: float) -> float:
	var picked: Object = timeline.advance(limit)
	var used: float = timeline.last_elapsed
	_count_beats()
	if picked != null:
		var fighter: Combatant = picked as Combatant
		if _queued.has(fighter):
			_release(fighter)
		else:
			_make_ready(fighter, true)
	return used


## Time-based statuses (ADR 0037) lose a beat each time the clock passes one.
func _count_beats() -> void:
	var beats: int = floori(timeline.get_clock() / TurnTimeline.BEAT + TurnTimeline.EPSILON)
	while _beats_done < beats:
		_beats_done += 1
		for fighter: Combatant in get_everyone():
			fighter.tick_time_statuses()


## [param fighter]'s gauge is full: its turn begins (guard ends, kits'
## turn-start hooks, a stun or a lost turn costs it now). An enemy acts at
## once; a party member waits in [member ready_party]. [param fresh] is
## false when a turn comes back unused (a charge with nothing left to hit).
func _make_ready(fighter: Combatant, fresh: bool) -> void:
	if fresh:
		turn_count += 1
		fighter.guarding = false
		fighter.covering = null
		fighter.guard_cover = false
		fighter.guard_contact = -1
		fighter.staggered = false
		fighter.on_bonus_turn = fighter.next_is_bonus
		fighter.next_is_bonus = false
		if fighter.kit != null:
			fighter.kit.on_turn_start()
		if fighter.gear != null:
			fighter.gear.on_turn_start()
		if _loses_turn(fighter):
			_lose_turn(fighter)
			return
	if fighter.is_party():
		ready_party.append(fighter)
		timeline.hold(fighter)
		if _current == null:
			_current = fighter
			timeline.begin(fighter)
	else:
		if _current != null and _current.is_party():
			_selected = _current
		_current = fighter
		timeline.begin(fighter)
	_snapshot_health()
	turn_started.emit(fighter)


## True if [param fighter]'s turn is lost to a stun, the Taser or Double or
## Nothing.
func _loses_turn(fighter: Combatant) -> bool:
	return fighter.incapacitated_turns > 0 or fighter.is_stunned() or fighter.skip_next


## Spends [param fighter]'s turn on what it lost it to.
func _lose_turn(fighter: Combatant) -> void:
	var lost: BattleAction
	if fighter.incapacitated_turns > 0:
		# The Taser: one lost turn per remaining count, then immunity.
		fighter.incapacitated_turns -= 1
		if fighter.incapacitated_turns == 0:
			fighter.statuses = fighter.statuses.filter(func(e: StatusEffect) -> bool: return not e.data.stun)
			fighter.stun_immune = true
		lost = BattleAction.new(BattleAction.Kind.STUNNED, fighter, fighter)
	elif fighter.is_stunned():
		# A stun loses one action, then one action of immunity.
		fighter.statuses = fighter.statuses.filter(func(e: StatusEffect) -> bool: return not e.data.stun)
		fighter.stun_immune = true
		lost = BattleAction.new(BattleAction.Kind.STUNNED, fighter, fighter)
	else:
		fighter.skip_next = false
		lost = BattleAction.new(BattleAction.Kind.LOST_TURN, fighter, fighter)
	var was: Combatant = _current
	_current = fighter
	_snapshot_health()
	turn_started.emit(fighter)
	_end_turn(fighter, TurnTimeline.STANDARD, lost)
	_resolve_after(lost)
	action_resolved.emit(lost)
	_current = was if was != fighter and was != null and ready_party.has(was) else null
	_check_end()


func _snapshot_health() -> void:
	_health_at_start.clear()
	for fighter: Combatant in get_everyone():
		_health_at_start[fighter] = fighter.state.health


func _check_end() -> bool:
	if is_over():
		return true
	if get_living_party().is_empty():
		_end(Outcome.DEFEAT)
	elif get_living_enemies().is_empty():
		_end(Outcome.VICTORY)
	else:
		return false
	return true


func _end(result: Outcome) -> void:
	outcome = result
	_restore_gear()
	_current = null
	ready_party.clear()
	_queued.clear()
	_watch.clear()
	# Everyone left standing gave up or ran: a peaceful win, full progression.
	if result == Outcome.VICTORY and enemies.all(func(e: Combatant) -> bool: return e.departed):
		peaceful = true
	if result == Outcome.VICTORY:
		for member: Combatant in get_living_party():
			var skip: PassiveData = member.passive(&"low_battery")
			if skip != null and roll(skip.amount):
				victory_notes.append("%s: LOW BATTERY" % skip.display_name)
				break
		for kit_: CombatKit in get_kits():
			var note: String = kit_.victory_note()
			if not note.is_empty():
				victory_notes.append(note)
	ended.emit(outcome)


func _targets_for(by: Combatant, kind: AbilityData.Target) -> Array[Combatant]:
	var own: Array[Combatant] = party if by.is_party() else enemies
	var other: Array[Combatant] = enemies if by.is_party() else party
	var standing := func(c: Combatant) -> bool: return not c.is_out()
	match kind:
		AbilityData.Target.ENEMY, AbilityData.Target.ALL_ENEMIES:
			# Take It Outside: duelists only reach each other.
			if by.is_dueling() and by.passive(&"reach_any") == null:
				return [by.duel_partner] as Array[Combatant]
			# La Chancla always connects against a valid target anywhere.
			if by.passive(&"reach_any") != null:
				return other.filter(func(c: Combatant) -> bool: return not c.is_out())
			return other.filter(func(c: Combatant) -> bool: return not c.is_out() and not c.is_dueling())
		AbilityData.Target.ALLY, AbilityData.Target.ALL_ALLIES:
			return own.filter(standing)
		AbilityData.Target.OTHER_ALLY:
			return own.filter(func(c: Combatant) -> bool: return not c.is_out() and c != by)
		AbilityData.Target.SELF:
			return [by] as Array[Combatant]
		AbilityData.Target.FALLEN_ALLY:
			return own.filter(func(c: Combatant) -> bool: return c.state.is_defeated() and not c.departed)
	return []


## Who [param by] could aim a [param kind] move at (kits use this).
func targets_for(by: Combatant, kind: AbilityData.Target) -> Array[Combatant]:
	return _targets_for(by, kind)


func _preview_targets(ability: AbilityData, target: Combatant) -> Array[Combatant]:
	if ability.is_single_target():
		return [target] as Array[Combatant] if target != null else [] as Array[Combatant]
	if ability.target == AbilityData.Target.SELF:
		return [_current] as Array[Combatant]
	return get_targets(ability)


func _is_valid_enemy(target: Combatant) -> bool:
	return target != null and _current != null and target.is_enemy_of(_current) \
			and get_everyone().has(target) and not target.is_out()


static func _split(total: int, count: int) -> PackedInt32Array:
	var parts := PackedInt32Array()
	for i: int in count:
		parts.append(total / count + (1 if i < total % count else 0))
	return parts
