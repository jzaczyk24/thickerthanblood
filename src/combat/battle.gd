class_name Battle
extends RefCounted
## Turn-based combat rules, with no UI: one player against one or more
## enemies. The combat scene (task 16) drives it and shows what happened.
##
## Each round, everyone still standing acts once, fastest first (ties: the
## player, then enemies in listed order). On the player's turn call
## [method attack], [method use_special] or [method use_item]; on an
## enemy's turn call [method run_enemy_turn]. A refused action returns null
## and doesn't use up the turn.

signal turn_started(actor: Combatant)
signal action_resolved(action: BattleAction)
signal ended(outcome: Outcome)

enum Outcome { ONGOING, VICTORY, DEFEAT }

## Damage varies by up to this percentage either way.
const DAMAGE_VARIANCE_PERCENT: int = 10

var player: Combatant
var enemies: Array[Combatant] = []
var inventory: Inventory
var outcome: Outcome = Outcome.ONGOING
var round_number: int = 0

var _rng: RandomNumberGenerator
var _queue: Array[Combatant] = []
var _current: Combatant


## [param rng] makes fights repeatable in tests; omit it for a random one.
func _init(player_state: CharacterState, enemy_states: Array[CharacterState],
		items: Inventory, rng: RandomNumberGenerator = null) -> void:
	assert(not enemy_states.is_empty(), "a battle needs an enemy")
	player = Combatant.new(player_state, Combatant.Side.PLAYER)
	for enemy_state: CharacterState in enemy_states:
		enemies.append(Combatant.new(enemy_state, Combatant.Side.ENEMY))
	inventory = items
	_rng = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		_rng.randomize()


## Begins the first round. Ends at once if a side is already out.
func start() -> void:
	if _check_end():
		return
	_next_turn()


func get_current_actor() -> Combatant:
	return _current


func is_over() -> bool:
	return outcome != Outcome.ONGOING


func is_player_turn() -> bool:
	return not is_over() and _current == player


func get_living_enemies() -> Array[Combatant]:
	return enemies.filter(func(enemy: Combatant) -> bool: return not enemy.is_out())


## The order everyone acts in this round, fastest first.
func get_turn_order() -> Array[Combatant]:
	var everyone: Array[Combatant] = [player]
	everyone.append_array(enemies)
	var standing: Array[Combatant] = everyone.filter(
			func(c: Combatant) -> bool: return not c.is_out())
	# sort_custom isn't stable, so break speed ties by list position.
	var position: Dictionary[Combatant, int] = {}
	for i: int in everyone.size():
		position[everyone[i]] = i
	standing.sort_custom(func(a: Combatant, b: Combatant) -> bool:
		if a.get_speed() != b.get_speed():
			return a.get_speed() > b.get_speed()
		return position[a] < position[b])
	return standing


## Player's basic attack on [param target].
func attack(target: Combatant) -> BattleAction:
	if not is_player_turn() or not _is_valid_enemy(target):
		return null
	return _resolve(_strike(player, target, null))


## Player's special ability on [param target], if there's enough stamina.
func use_special(target: Combatant) -> BattleAction:
	if not is_player_turn() or not _is_valid_enemy(target) or not player.can_use_special():
		return null
	return _resolve(_strike(player, target, player.get_special()))


## Player eats or drinks [param item]: only if carried, allowed in combat
## and it would help, so a turn isn't wasted on food at full health.
func use_item(item: ItemData) -> BattleAction:
	if not is_player_turn() or not item.usable_in_combat:
		return null
	var health_before: int = player.state.health
	var stamina_before: int = player.state.stamina
	if not inventory.use(item, player.state):
		return null
	var action := BattleAction.new(BattleAction.Kind.ITEM, player, player)
	action.item = item
	action.amount = player.state.health - health_before
	action.stamina_amount = player.state.stamina - stamina_before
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
	return _resolve(_strike(enemy, player, special))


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
	action_resolved.emit(action)
	if not _check_end():
		_next_turn()
	return action


func _next_turn() -> void:
	while true:
		if _queue.is_empty():
			round_number += 1
			_queue = get_turn_order()
		_current = _queue.pop_front()
		if not _current.is_out():
			break
	turn_started.emit(_current)


func _check_end() -> bool:
	if player.is_out():
		outcome = Outcome.DEFEAT
	elif get_living_enemies().is_empty():
		outcome = Outcome.VICTORY
	else:
		return false
	_current = null
	_queue.clear()
	ended.emit(outcome)
	return true


func _is_valid_enemy(target: Combatant) -> bool:
	return target != null and target.side == Combatant.Side.ENEMY \
			and enemies.has(target) and not target.is_out()
