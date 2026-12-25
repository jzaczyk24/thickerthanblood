extends RefCounted
## The lab's two "human" players. They read only what the battle screen shows:
## enemy count and HP, party HP and SP, announced or revealed enemy moves, the
## bag, and hits already taken. The one stand-in is damage: a player learns how
## hard their moves hit, so [method Battle.base_damage] (no variance, no
## criticals) plays the part of that memory.
##
## "player": attacks by default and pays SP only when it matters.
## "cautious_newcomer": attacks the first enemy and eats late, nothing else.

## Living ally under this percent of max HP makes the fight serious.
const SERIOUS_HP_PERCENT: int = 50
## One enemy hit worth this much of a member's max HP marks enemies as strong.
const BIG_HIT_PERCENT: int = 20
## An enemy with at least this max HP (or a boss) is strong on sight.
const STRONG_MAX_HP: int = 90
## Living enemies that make the fight serious on their own.
const CROWD: int = 3
## "player" eats or heals an ally under this percent.
const HEAL_PERCENT: int = 40
## "cautious_newcomer" eats only under this percent.
const LATE_HEAL_PERCENT: int = 25
## A visible move at least this strong, aimed here, is worth a guard.
const HEAVY_POWER: int = 150
## With this little SP left in a serious fight, drink something.
const THIRSTY_SP: int = 4

var newcomer: bool = false
## A big enemy hit has landed this fight.
var _hurt_badly: bool = false


## Call with every resolved action.
func observe(action: BattleAction) -> void:
	for hit: BattleAction.Hit in action.hits:
		if hit.target != null and hit.target.is_party() and action.actor != null and not action.actor.is_party() \
				and hit.damage * 100 >= hit.target.state.get_max_health() * BIG_HIT_PERCENT:
			_hurt_badly = true


## Whether SP, calls and ultimates are worth spending now.
func is_serious(battle: Battle) -> bool:
	var foes: Array[Combatant] = battle.get_living_enemies()
	if foes.size() >= CROWD or foes.size() > battle.get_living_party().size() or _hurt_badly:
		return true
	if foes.any(func(e: Combatant) -> bool:
			return e.is_boss() or e.state.get_max_health() >= STRONG_MAX_HP):
		return true
	return battle.get_living_party().any(func(c: Combatant) -> bool:
			return _percent(c) < SERIOUS_HP_PERCENT)


func act(battle: Battle) -> void:
	var me: Combatant = battle.get_current_actor()
	var foes: Array[Combatant] = battle.get_living_enemies()
	var target: Combatant = foes[0]
	if not newcomer:
		for foe: Combatant in foes:
			if foe.state.health < target.state.health:
				target = foe
	if _care(battle, me):
		return
	if newcomer:
		battle.attack(target)
		return
	if _heavy_incoming(battle, me):
		battle.guard()
		return
	var serious: bool = is_serious(battle)
	if serious and (_ultimate(battle, target) or _call(battle, target) or _drink(battle, me)):
		return
	var skill: AbilityData = _skill(battle, me, target, serious, foes.size())
	if skill == null or battle.use_skill(skill, target) == null:
		battle.attack(target)


## Revive, then First Aid or food for whoever is lowest and low enough.
func _care(battle: Battle, me: Combatant) -> bool:
	var fallen: Array[Combatant] = battle.get_fallen_party()
	if not fallen.is_empty() and not newcomer:
		for ability: AbilityData in me.get_skills():
			if ability.target == AbilityData.Target.FALLEN_ALLY and battle.use_skill(ability, fallen[0]) != null:
				return true
		for item: ItemData in battle.inventory.get_items():
			if item.revive_health > 0 and battle.use_item(item, fallen[0]) != null:
				return true
	var low: Combatant = null
	var line: int = LATE_HEAL_PERCENT if newcomer else HEAL_PERCENT
	for c: Combatant in battle.get_living_party():
		if _percent(c) < line and (low == null or _percent(c) < _percent(low)):
			low = c
	if low == null:
		return false
	if not newcomer:
		for ability: AbilityData in me.get_skills():
			if ability.heal_percent > 0 and battle.get_targets(ability).has(low) \
					and battle.use_skill(ability, low) != null:
				return true
	for item: ItemData in battle.inventory.get_items():
		if item.restore_health > 0 and battle.use_item(item, low) != null:
			return true
	return false


## An announced (or revealed) heavy move aimed at me or at everyone.
func _heavy_incoming(battle: Battle, me: Combatant) -> bool:
	for foe: Combatant in battle.get_living_enemies():
		var move: AbilityData = null
		var aimed: Combatant = null
		if not foe.commitment.is_empty():
			move = foe.commitment.get("ability") as AbilityData
			aimed = foe.commitment.get("target") as Combatant
		elif foe.revealed and not foe.plan.is_empty():
			move = foe.plan.get("ability") as AbilityData
			aimed = foe.plan.get("target") as Combatant
		if move != null and move.power_percent >= HEAVY_POWER and (aimed == null or aimed == me):
			return true
	return false


func _ultimate(battle: Battle, target: Combatant) -> bool:
	if battle.why_no_ultimate() != "":
		return false
	var targets: Array[Combatant] = battle.get_ultimate_targets()
	var on: Combatant = null
	if not targets.is_empty():
		on = target if targets.has(target) else targets[0]
	return battle.use_ultimate(on) != null


## Alex's phonebook (Influence, not SP): the first ready call that hurts an
## enemy. Sergio's style changes have no ability and are left alone.
func _call(battle: Battle, target: Combatant) -> bool:
	var options: Array[KitOption] = battle.get_signature_options()
	for i: int in options.size():
		var option: KitOption = options[i]
		if not option.enabled or option.ability == null or option.ability.power_percent <= 0:
			continue
		var targets: Array[Combatant] = battle.get_signature_targets(i)
		var on: Combatant = null
		if not targets.is_empty():
			on = target if targets.has(target) else targets[0]
		if battle.use_signature(i, on) != null:
			return true
	return false


func _drink(battle: Battle, me: Combatant) -> bool:
	if me.state.stamina >= THIRSTY_SP:
		return false
	for item: ItemData in battle.inventory.get_items():
		if item.restore_stamina > 0 and item.cost_health == 0 and battle.use_item(item, me) != null:
			return true
	return false


## The damage skill worth paying for, or null for a basic attack. A basic
## attack that already finishes the target is never replaced. Otherwise the
## cheapest skill that finishes it (only when 2+ enemies stand, or the fight is
## serious); in a serious fight, the hardest affordable one.
func _skill(battle: Battle, me: Combatant, target: Combatant, serious: bool, foes: int) -> AbilityData:
	if not serious and foes < 2:
		return null
	var hp: int = target.state.health
	if Battle.base_damage(me, target, null, me.state.get_basic_power()) * 9 / 10 >= hp:
		return null
	var finisher: AbilityData = null
	var hardest: AbilityData = null
	var best: int = 0
	for skill: AbilityData in me.get_skills():
		if skill.power_percent <= 0 or skill.effect != &"" or battle.why_not(skill) != "" \
				or not battle.get_targets(skill).has(target):
			continue
		var damage: int = Battle.base_damage(me, target, skill) * skill.hits
		if damage * 9 / 10 >= hp and (finisher == null or skill.stamina_cost < finisher.stamina_cost):
			finisher = skill
		if damage > best:
			best = damage
			hardest = skill
	if finisher != null:
		return finisher
	return hardest if serious else null


static func _percent(c: Combatant) -> int:
	return c.state.health * 100 / maxi(c.state.get_max_health(), 1)
