class_name Battle
extends RefCounted
## Turn-based combat rules, with no UI: a party of up to four against one or
## more enemies. The combat scene drives it and shows what happened.
##
## Turns come from a [TurnTimeline] (ADR 0010): faster fighters act more
## often, so an enemy can act twice in a row. Ties go to the longest wait,
## then the party in order, then enemies in listed order. On a party
## member's turn call [method attack], [method use_special] or
## [method use_item] (they act for whoever's turn it is); on an enemy's turn
## call [method run_enemy_turn]. A refused action returns null and doesn't
## use up the turn. The fight is lost when the whole party is down.

signal turn_started(actor: Combatant)
signal action_resolved(action: BattleAction)
signal ended(outcome: Outcome)

enum Outcome { ONGOING, VICTORY, DEFEAT }

## Damage varies by up to this percentage either way.
const DAMAGE_VARIANCE_PERCENT: int = 10
## Active party slots (docs/COMBAT_DESIGN.md: Sergio, Alex, Dee, Tina).
const MAX_PARTY: int = 4

## Active party, in slot order. party[0] is the lead (Sergio).
var party: Array[Combatant] = []
## The lead, party[0]; kept for code written when the party was one person.
var player: Combatant
var enemies: Array[Combatant] = []
var inventory: Inventory
var outcome: Outcome = Outcome.ONGOING
## Turns started so far, anyone's.
var turn_count: int = 0
var timeline: TurnTimeline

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
	player = Combatant.new(player_state, Combatant.Side.PLAYER)
	party.append(player)
	for ally_state: CharacterState in allies:
		party.append(Combatant.new(ally_state, Combatant.Side.PLAYER))
	timeline = TurnTimeline.new(func(actor: Object) -> float:
		return float((actor as Combatant).get_speed()))
	for enemy_state: CharacterState in enemy_states:
		enemies.append(Combatant.new(enemy_state, Combatant.Side.ENEMY))
	inventory = items
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()


## Begins the fight. Ends at once if a side is already out.
func start() -> void:
	for fighter: Combatant in _everyone():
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
	return not is_over() and _current != null and _current.side == Combatant.Side.PLAYER


func get_living_enemies() -> Array[Combatant]:
	return enemies.filter(func(enemy: Combatant) -> bool: return not enemy.is_out())


func get_living_party() -> Array[Combatant]:
	return party.filter(func(member: Combatant) -> bool: return not member.is_out())


## The next [constant TurnTimeline.FORECAST_LENGTH] actions, soonest first,
## with repeats: whoever is acting now, then who follows.
func get_turn_order(count: int = TurnTimeline.FORECAST_LENGTH) -> Array[Combatant]:
	var order: Array[Combatant] = []
	order.assign(timeline.forecast(count))
	return order


## Basic attack on [param target] by whoever's turn it is.
func attack(target: Combatant) -> BattleAction:
	if not is_player_turn() or not _is_valid_enemy(target):
		return null
	return _resolve(_strike(_current, target, null))


## Special ability on [param target], if there's enough stamina.
func use_special(target: Combatant) -> BattleAction:
	if not is_player_turn() or not _is_valid_enemy(target) or not _current.can_use_special():
		return null
	return _resolve(_strike(_current, target, _current.get_special()))


## Whoever's turn it is eats or drinks [param item]: only if carried, allowed
## in combat and it would help, so a turn isn't wasted on food at full health.
func use_item(item: ItemData) -> BattleAction:
	if not is_player_turn() or not item.usable_in_combat:
		return null
	var user: Combatant = _current
	var health_before: int = user.state.health
	var stamina_before: int = user.state.stamina
	if not inventory.use(item, user.state):
		return null
	var action := BattleAction.new(BattleAction.Kind.ITEM, user, user)
	action.item = item
	action.amount = user.state.health - health_before
	action.stamina_amount = user.state.stamina - stamina_before
	return _resolve(action)


## Lets the enemy whose turn it is act. Returns null if it isn't an
## enemy's turn.
func run_enemy_turn() -> BattleAction:
	if is_over() or _current == null or _current.side != Combatant.Side.ENEMY:
		return null
	var enemy: Combatant = _current
	var special: AbilityData = null
	if enemy.can_use_special() and _rng.randf() < enemy.state.data.special_chance:
		special = enemy.get_special()
	var targets: Array[Combatant] = get_living_party()
	# Only roll for a target when there's a choice, so one-person fights keep
	# the same random sequence as before the party existed.
	var target: Combatant = targets[0] if targets.size() == 1 \
			else targets[_rng.randi_range(0, targets.size() - 1)]
	return _resolve(_strike(enemy, target, special))


## Damage [param by] would do to [param on] before variance.
static func base_damage(by: Combatant, on: Combatant, ability: AbilityData) -> int:
	var power: int = ability.power_percent if ability != null else 100
	var hit: int = by.state.get_stats().attack * power / 100
	return maxi(hit - on.state.get_stats().defense / 2, 1)


func _strike(by: Combatant, on: Combatant, ability: AbilityData) -> BattleAction:
	if ability != null:
		by.state.spend_stamina(ability.stamina_cost)
	var damage: int = base_damage(by, on, ability)
	var spread: int = damage * DAMAGE_VARIANCE_PERCENT / 100
	damage = maxi(damage + _rng.randi_range(-spread, spread), 1)
	var kind: BattleAction.Kind = BattleAction.Kind.SPECIAL if ability != null \
			else BattleAction.Kind.ATTACK
	var action := BattleAction.new(kind, by, on)
	action.ability = ability
	action.amount = on.state.take_damage(damage)
	return action


func _resolve(action: BattleAction) -> BattleAction:
	timeline.finish_turn(action.actor, TurnTimeline.STANDARD)
	for fighter: Combatant in _everyone():
		if fighter.is_out():
			# At zero HP, out of the queue until revived.
			timeline.remove(fighter)
	_current = null
	action_resolved.emit(action)
	if not _check_end():
		_next_turn()
	return action


func _next_turn() -> void:
	_current = timeline.next() as Combatant
	turn_count += 1
	turn_started.emit(_current)


func _check_end() -> bool:
	if get_living_party().is_empty():
		outcome = Outcome.DEFEAT
	elif get_living_enemies().is_empty():
		outcome = Outcome.VICTORY
	else:
		return false
	_current = null
	ended.emit(outcome)
	return true


func _everyone() -> Array[Combatant]:
	var everyone: Array[Combatant] = []
	everyone.append_array(party)
	everyone.append_array(enemies)
	return everyone


func _is_valid_enemy(target: Combatant) -> bool:
	return target != null and target.side == Combatant.Side.ENEMY \
			and enemies.has(target) and not target.is_out()
