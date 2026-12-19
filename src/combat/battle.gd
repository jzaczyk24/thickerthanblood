class_name Battle
extends RefCounted
## Combat rules, with no UI (docs/COMBAT_DESIGN.md, ADR 0010, ADR 0011): a
## party of up to four against one or more enemies. The combat scene drives
## it and shows what happened; tests drive it directly with a seeded RNG.
##
## Turns come from a [TurnTimeline]: faster fighters act more often, so an
## enemy can act several times in a row. On a party member's turn call one
## command ([method attack], [method use_skill], [method guard],
## [method use_item], [method escape]); they act for whoever's turn it is.
## On an enemy's turn call [method run_enemy_turn]. A refused command
## returns null and doesn't use up the turn. Each command refills the actor
## with quick, standard or heavy recovery.
##
## An incoming action resolves in the design's order: protection
## (interception), hit or dodge, damage, fatal protection, then reactions.
## Kits hook in through [member fatal_guards] and [member reactions].

signal turn_started(actor: Combatant)
signal action_resolved(action: BattleAction)
signal ended(outcome: Outcome)

enum Outcome { ONGOING, VICTORY, DEFEAT, ESCAPED }

## Active party slots (Sergio, Alex, Dee, Tina).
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
## Whether Escape is allowed (eligible encounters only).
var can_escape: bool = false
## Fatal protection: [code]func(hit: BattleAction.Hit, damage: int) -> int[/code]
## returns the damage to apply (leave someone at 1 HP by returning less).
var fatal_guards: Array[Callable] = []
## Reactions after an incoming action resolves, once each per action:
## [code]func(battle: Battle, action: BattleAction) -> void[/code].
var reactions: Array[Callable] = []

var _rng: RandomNumberGenerator
var _current: Combatant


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
	timeline = TurnTimeline.new(func(actor: Object) -> float:
		return float((actor as Combatant).get_speed()))
	inventory = items
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()


## Begins the fight. Ends at once if a side is already out.
func start() -> void:
	for fighter: Combatant in get_everyone():
		if not fighter.is_out():
			timeline.add(fighter)
	if _check_end():
		return
	_next_turn()


func get_current_actor() -> Combatant:
	return _current


func is_over() -> bool:
	return outcome != Outcome.ONGOING


## True on any party member's turn.
func is_player_turn() -> bool:
	return not is_over() and _current != null and _current.is_party()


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
		target: Combatant = null, count: int = TurnTimeline.FORECAST_LENGTH) -> Array[Combatant]:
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
					func(st: StatusData) -> bool: return not (st.stun and on.stun_immune))
			var gone: Array = []
			for effect: StatusEffect in on.statuses:
				if (ability.dispel and not effect.data.harmful) or (ability.cleanse and effect.data.harmful):
					gone.append(effect.data)
			removed[on] = gone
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
	var base: int = c.state.get_stats().speed
	var fresh: Array = added.get(c, [])
	var gone: Array = removed.get(c, [])
	var percent: int = 0
	for effect: StatusEffect in c.statuses:
		if gone.has(effect.data) or fresh.has(effect.data):
			continue
		if effect.turns_left > turns:
			percent += effect.data.speed_percent
	for status: StatusData in fresh:
		if status.duration > turns:
			percent += status.speed_percent
	return float(maxi(base + base * percent / 100, 0))


## Who [param ability] can be aimed at by whoever's turn it is.
func get_targets(ability: AbilityData) -> Array[Combatant]:
	if _current == null:
		return []
	return _targets_for(_current, ability.target)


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
	if not _current.state.can_spend_stamina(ability.stamina_cost):
		return "Not enough SP."
	if get_targets(ability).is_empty():
		return "Nobody to use it on."
	return ""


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
func use_skill(ability: AbilityData, target: Combatant = null) -> BattleAction:
	if not is_player_turn() or ability == null or why_not(ability) != "":
		return null
	if ability.is_single_target() and not get_targets(ability).has(target):
		return null
	return _run_skill(_current, ability, target)


## Guard: halve incoming damage until this fighter's next turn, 10 SP back.
func guard() -> BattleAction:
	if not is_player_turn():
		return null
	var actor: Combatant = _current
	actor.guarding = true
	var action := BattleAction.new(BattleAction.Kind.GUARD, actor, actor)
	action.actor_stamina = actor.state.restore_stamina(GUARD_SP)
	return _finish(action, TurnTimeline.STANDARD)


## Eats, drinks or uses [param item] on [param target] (default: whoever's
## turn it is). Only if carried, allowed in combat and it would help, so a
## turn isn't wasted on food at full health. A revive item brings a fallen
## ally back into the queue with full work to go.
func use_item(item: ItemData, target: Combatant = null) -> BattleAction:
	if not is_player_turn() or not item.usable_in_combat:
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
	var action := BattleAction.new(BattleAction.Kind.ITEM, user, on)
	action.item = item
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
func escape() -> BattleAction:
	if not is_player_turn() or not can_escape:
		return null
	var action := BattleAction.new(BattleAction.Kind.ESCAPE, _current, null)
	action_resolved.emit(action)
	_end(Outcome.ESCAPED)
	return action


## Lets the enemy whose turn it is act. Returns null if it isn't an
## enemy's turn. Tier I behaviour: a random living party member, its skill
## by chance when affordable. It reads only what has resolved, never the
## player's highlighted command.
func run_enemy_turn() -> BattleAction:
	if is_over() or _current == null or _current.is_party():
		return null
	var enemy: Combatant = _current
	var skill: AbilityData = null
	var skills: Array[AbilityData] = enemy.get_skills().filter(
			func(a: AbilityData) -> bool: return enemy.can_afford(a))
	if not skills.is_empty() and _rng.randf() < enemy.state.data.special_chance:
		skill = skills[0] if skills.size() == 1 else skills[_rng.randi_range(0, skills.size() - 1)]
	var targets: Array[Combatant] = get_living_party()
	# Only roll for a target when there's a choice, so one-person fights keep
	# the same random sequence as before the party existed.
	var target: Combatant = targets[0] if targets.size() == 1 \
			else targets[_rng.randi_range(0, targets.size() - 1)]
	if skill == null:
		return _run_attack(enemy, target)
	if not skill.is_offensive():
		var own: Array[Combatant] = _targets_for(enemy, skill.target)
		target = own[0] if not own.is_empty() else enemy
	return _run_skill(enemy, skill, target)


## Damage [param by] would do to [param on] before variance, criticals and
## guard. The design's starting rule, once per move per target.
static func base_damage(by: Combatant, on: Combatant, ability: AbilityData) -> int:
	var power: int = ability.power_percent if ability != null else 100
	var hit: int = by.get_stat(&"attack") * power / 100
	return maxi(hit - on.get_stat(&"defense") / 2, 1)


## Chance, 0-100, that [param by] hits [param on].
static func hit_chance(by: Combatant, on: Combatant) -> int:
	return clampi(100 + by.get_stat(&"technique") / 2 - on.get_stat(&"luck"), MIN_HIT_CHANCE, MAX_HIT_CHANCE)


## Chance, 0-100, of a critical from [param by] with [param ability].
static func crit_chance(by: Combatant, ability: AbilityData) -> int:
	var bonus: int = ability.crit_bonus if ability != null else 0
	return clampi(by.get_stat(&"luck") / 2 + bonus, 0, MAX_CRIT_CHANCE)


# ---- resolution -----------------------------------------------------------

func _run_attack(by: Combatant, target: Combatant) -> BattleAction:
	var action := BattleAction.new(BattleAction.Kind.ATTACK, by, target)
	var reached: Combatant = _intercept(target)
	var hit: BattleAction.Hit = _strike(action, by, reached, null)
	if reached != target:
		hit.intercepted_for = target
	if not hit.missed:
		action.actor_stamina = by.state.restore_stamina(ATTACK_SP)
	return _finish(action, TurnTimeline.STANDARD)


func _run_skill(by: Combatant, ability: AbilityData, target: Combatant) -> BattleAction:
	by.state.spend_stamina(ability.stamina_cost)
	var action := BattleAction.new(BattleAction.Kind.SPECIAL, by, target)
	action.ability = ability
	var aimed: Array[Combatant] = []
	if ability.is_single_target():
		aimed.append(target)
	elif ability.target == AbilityData.Target.SELF:
		aimed.append(by)
	else:
		aimed = _targets_for(by, ability.target)
	for on: Combatant in aimed:
		if on.is_enemy_of(by):
			var reached: Combatant = _intercept(on) if ability.is_single_target() else on
			var hit: BattleAction.Hit = _strike(action, by, reached, ability) if ability.power_percent > 0 \
					else action.add_hit(BattleAction.Hit.new(reached))
			if reached != on:
				hit.intercepted_for = on
			if not hit.missed and not reached.is_out():
				_after_hit(by, reached, ability, hit)
		else:
			_support(action, by, on, ability)
	return _finish(action, ability.get_recovery())


## Protection: someone covering [param target] takes this single-target
## attack instead. One interception per cover.
func _intercept(target: Combatant) -> Combatant:
	for guard_ally: Combatant in get_everyone():
		if guard_ally.covering == target and guard_ally != target and not guard_ally.is_out() \
				and not guard_ally.is_enemy_of(target):
			guard_ally.covering = null
			return guard_ally
	return target


## Hit or dodge, then damage, then fatal protection.
func _strike(action: BattleAction, by: Combatant, on: Combatant, ability: AbilityData) -> BattleAction.Hit:
	var hit := BattleAction.Hit.new(on)
	if hit_chance(by, on) < 100 and _rng.randi_range(1, 100) > hit_chance(by, on):
		hit.missed = true
		return action.add_hit(hit)
	var damage: int = base_damage(by, on, ability)
	var spread: int = damage * DAMAGE_VARIANCE_PERCENT / 100
	damage = maxi(damage + _rng.randi_range(-spread, spread), 1)
	var crit: int = crit_chance(by, ability)
	if crit > 0 and _rng.randi_range(1, 100) <= crit:
		hit.critical = true
		damage = damage * CRITICAL_PERCENT / 100
	if on.exposed:
		hit.exposed_bonus = true
		on.exposed = false
		damage = damage * EXPOSED_PERCENT / 100
	if on.staggered:
		damage = damage * STAGGER_FINISH_PERCENT / 100
	if on.guarding:
		hit.guarded = true
		damage = maxi(damage * GUARD_PERCENT / 100, 1)
	for guard_rule: Callable in fatal_guards:
		if damage >= on.state.health:
			damage = guard_rule.call(hit, damage)
	hit.damage = on.state.take_damage(damage)
	var count: int = ability.hits if ability != null else 1
	hit.parts = _split(hit.damage, count)
	return action.add_hit(hit)


## On-hit effects against an enemy that's still standing.
func _after_hit(by: Combatant, on: Combatant, ability: AbilityData, hit: BattleAction.Hit) -> void:
	if ability.guard_break:
		on.guarding = false
		on.exposed = true
		hit.guard_broken = true
	if ability.stagger_chance > 0 and not on.staggered \
			and _rng.randi_range(1, 100) <= _status_odds(by, on, ability.stagger_chance):
		on.staggered = true
		hit.staggered = true
		timeline.shift(on, STAGGER_DELAY)
		hit.work_shift += STAGGER_DELAY
	for status: StatusData in ability.statuses:
		if _rng.randi_range(1, 100) <= _status_odds(by, on, ability.status_chance) \
				and on.add_status(status, by):
			hit.statuses_added.append(status)
		else:
			hit.resisted = true
	if ability.dispel:
		hit.statuses_removed += on.clear_statuses(false)
	_shift(on, ability, hit)


## Healing, revival, SP, cleansing, buffs, cover and queue moves on allies.
func _support(action: BattleAction, by: Combatant, on: Combatant, ability: AbilityData) -> void:
	var hit := BattleAction.Hit.new(on)
	if ability.revive_percent > 0 and on.is_out():
		on.state.revive(on.state.get_max_health() * ability.revive_percent / 100)
		hit.revived = true
		hit.healed = on.state.health
		timeline.add(on, TurnTimeline.START_WORK)
	elif ability.heal_percent > 0 and not on.is_out():
		var amount: int = on.state.get_max_health() * ability.heal_percent / 100
		amount = amount * (100 + by.get_stat(&"technique")) / 100
		hit.healed = on.state.heal(amount)
	if ability.restore_stamina > 0 and not on.is_out():
		hit.stamina = on.state.restore_stamina(ability.restore_stamina)
	if ability.cleanse:
		hit.statuses_removed += on.clear_statuses(true)
	for status: StatusData in ability.statuses:
		if on.add_status(status, by):
			hit.statuses_added.append(status)
	if ability.intercept and on != by:
		by.covering = on
	_shift(on, ability, hit)
	action.add_hit(hit)


func _shift(on: Combatant, ability: AbilityData, hit: BattleAction.Hit) -> void:
	if not timeline.has(on):
		return
	if ability.immediate:
		var before: float = timeline.get_work(on)
		timeline.shift(on, -TurnTimeline.MAX_WORK)
		hit.work_shift -= before
	elif ability.shift_work != 0:
		var before: float = timeline.get_work(on)
		timeline.shift(on, ability.shift_work)
		hit.work_shift += timeline.get_work(on) - before


## Status and stagger odds: the move's chance plus half the TEC edge over
## the target's LCK.
func _status_odds(by: Combatant, on: Combatant, chance: int) -> int:
	return clampi(chance + (by.get_stat(&"technique") - on.get_stat(&"luck")) / 2, 0, 100)


## End of the actor's turn, then knockouts, reactions, the result and the
## next turn.
func _finish(action: BattleAction, recovery: float) -> BattleAction:
	var actor: Combatant = action.actor
	_end_turn(actor, recovery, action)
	_collect_knockouts(action)
	for reaction: Callable in reactions:
		reaction.call(self, action)
	_collect_knockouts(action)
	action_resolved.emit(action)
	if not _check_end():
		_next_turn()
	return action


func _end_turn(actor: Combatant, recovery: float, action: BattleAction) -> void:
	if not actor.is_out():
		var tick: int = 0
		for effect: StatusEffect in actor.statuses:
			tick += actor.state.get_max_health() * effect.data.tick_percent / 100
		if tick > 0:
			action.tick_damage = actor.state.take_damage(tick)
		elif tick < 0:
			actor.state.heal(-tick)
		actor.tick_statuses()
	if action.kind != BattleAction.Kind.STUNNED:
		actor.stun_immune = false
	_current = null
	timeline.finish_turn(actor, recovery)


func _collect_knockouts(action: BattleAction) -> void:
	for fighter: Combatant in get_everyone():
		if fighter.is_out() and timeline.has(fighter):
			# At zero HP, out of the queue until revived.
			timeline.remove(fighter)
			fighter.clear_for_knockout()
			if not action.knocked_out.has(fighter):
				action.knocked_out.append(fighter)


func _next_turn() -> void:
	while true:
		_current = timeline.next() as Combatant
		turn_count += 1
		_current.guarding = false
		_current.covering = null
		_current.staggered = false
		if not _current.is_stunned():
			break
		# A stun loses one action, then one action of immunity.
		var stunned: Combatant = _current
		stunned.statuses = stunned.statuses.filter(func(e: StatusEffect) -> bool: return not e.data.stun)
		stunned.stun_immune = true
		var lost := BattleAction.new(BattleAction.Kind.STUNNED, stunned, stunned)
		turn_started.emit(stunned)
		_end_turn(stunned, TurnTimeline.STANDARD, lost)
		_collect_knockouts(lost)
		action_resolved.emit(lost)
		if _check_end():
			return
	turn_started.emit(_current)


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
	_current = null
	ended.emit(outcome)


func _targets_for(by: Combatant, kind: AbilityData.Target) -> Array[Combatant]:
	var own: Array[Combatant] = party if by.is_party() else enemies
	var other: Array[Combatant] = enemies if by.is_party() else party
	var standing := func(c: Combatant) -> bool: return not c.is_out()
	match kind:
		AbilityData.Target.ENEMY, AbilityData.Target.ALL_ENEMIES:
			return other.filter(standing)
		AbilityData.Target.ALLY, AbilityData.Target.ALL_ALLIES:
			return own.filter(standing)
		AbilityData.Target.OTHER_ALLY:
			return own.filter(func(c: Combatant) -> bool: return not c.is_out() and c != by)
		AbilityData.Target.SELF:
			return [by] as Array[Combatant]
		AbilityData.Target.FALLEN_ALLY:
			return own.filter(func(c: Combatant) -> bool: return c.is_out())
	return []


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
