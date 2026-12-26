extends RefCounted
## The lab's "human" players. They read only what the battle screen shows:
## enemy count and HP, party HP and SP, announced or revealed enemy moves, the
## bag, and hits already taken. The one stand-in is damage: a player learns how
## hard their moves hit, so [method Battle.base_damage] (no variance, no
## criticals) plays the part of that memory.
##
## "player": attacks by default and pays SP only when it matters.
## "skilled": the same knowledge used well. Ends an announced move by dropping
## whoever is winding up, else guards it; heals earlier; uses pair attacks; picks
## the move that does most per unit of time.
## "masher": confirms whatever the cursor is on, mostly Attack on the first
## enemy, now and then a random skill, item or Guard. Reads nothing.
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
## "skilled" heals an ally under this percent.
const EARLY_HEAL_PERCENT: int = 50
## "masher", out of 100: a random skill, Guard, a random item; else Attack.
const MASH_SKILL: int = 20
const MASH_GUARD: int = 5
const MASH_ITEM: int = 5
## A visible move at least this strong, aimed here, is worth a guard.
const HEAVY_POWER: int = 150
## With this little SP left in a serious fight, drink something.
const THIRSTY_SP: int = 4

var newcomer: bool = false
var skilled: bool = false
var masher: bool = false
## "masher"'s own dice, so it never disturbs the battle's.
var _dice := RandomNumberGenerator.new()
## A big enemy hit has landed this fight.
var _hurt_badly: bool = false


func setup(policy: String, fight_seed: int) -> void:
	newcomer = policy == "cautious_newcomer"
	skilled = policy == "skilled"
	masher = policy == "masher"
	_dice.seed = hash("masher %d" % fight_seed)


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
	if masher:
		if not _mash(battle, me):
			battle.attack(target)
		return
	if not newcomer:
		for foe: Combatant in foes:
			if foe.state.health < target.state.health:
				target = foe
	if _care(battle, me):
		return
	if newcomer:
		battle.attack(target)
		return
	if skilled:
		_play_well(battle, me, foes, target)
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


## "skilled", after healing.
func _play_well(battle: Battle, me: Combatant, foes: Array[Combatant], weakest: Combatant) -> void:
	var serious: bool = is_serious(battle)
	var target: Combatant = weakest
	for foe: Combatant in foes:
		if foe.commitment.is_empty():
			continue
		# Drop him before it lands, if one blow does it.
		var blow: AbilityData = _best_per_time(battle, me, foe, true)
		if _hurts(me, foe, blow) * 9 / 10 >= foe.state.health:
			if blow == null or battle.use_skill(blow, foe) == null:
				battle.attack(foe)
			return
		target = foe
	if _heavy_incoming(battle, me):
		battle.guard()
		return
	if serious and (_ultimate(battle, target) or _duo(battle, target) or _call(battle, target) or _drink(battle, me)):
		return
	var skill: AbilityData = _best_per_time(battle, me, target, serious)
	if skill == null or battle.use_skill(skill, target) == null:
		battle.attack(target)


## The affordable move that does most to [param target] (and, for an area move,
## everyone else) per unit of refill, or null for a basic attack. Damage past
## what a target has left counts for nothing. Skills only if [param pay] or it
## finishes the target when a basic attack doesn't.
func _best_per_time(battle: Battle, me: Combatant, target: Combatant, pay: bool) -> AbilityData:
	var best: AbilityData = null
	var top: float = mini(_hurts(me, target, null), target.state.health) / battle.attack_recovery(me)
	var enough: bool = _hurts(me, target, null) * 9 / 10 >= target.state.health
	for skill: AbilityData in me.get_skills():
		if not _is_blow(battle, skill, target):
			continue
		if enough or (not pay and _hurts(me, target, skill) * 9 / 10 < target.state.health):
			continue
		var done: int = 0
		for foe: Combatant in ([target] if skill.is_single_target() else battle.get_targets(skill)):
			done += mini(_hurts(me, foe, skill), foe.state.health)
		var rate: float = done / (skill.get_recovery() + battle.charge_of(me, skill))
		if rate > top:
			top = rate
			best = skill
	return best


func _duo(battle: Battle, target: Combatant) -> bool:
	for option: Dictionary in battle.get_duo_options():
		var move: AbilityData = option["ability"]
		if option["why"] == "" and move.is_offensive() \
				and battle.use_duo((option["bond"] as BondData).id, target) != null:
			return true
	return false


## False if the pick came to nothing (then it's Attack).
func _mash(battle: Battle, me: Combatant) -> bool:
	var at: int = _dice.randi_range(1, 100)
	if at <= MASH_SKILL:
		var skills: Array[AbilityData] = me.get_skills().filter(
				func(a: AbilityData) -> bool: return battle.why_not(a) == "")
		if skills.is_empty():
			return false
		var skill: AbilityData = skills[_dice.randi_range(0, skills.size() - 1)]
		var on: Array[Combatant] = battle.get_targets(skill)
		if on.is_empty():
			return false
		return battle.use_skill(skill, on[_dice.randi_range(0, on.size() - 1)]) != null
	if at <= MASH_SKILL + MASH_GUARD:
		return battle.guard() != null
	if at <= MASH_SKILL + MASH_GUARD + MASH_ITEM:
		var items: Array[ItemData] = battle.inventory.get_items()
		var party: Array[Combatant] = battle.get_living_party()
		return not items.is_empty() and battle.use_item(items[_dice.randi_range(0, items.size() - 1)],
				party[_dice.randi_range(0, party.size() - 1)]) != null
	return false


## Damage [param me] expects from [param skill] (null: a basic attack). A
## skill's hits are cosmetic: the damage is split over them.
static func _hurts(me: Combatant, foe: Combatant, skill: AbilityData) -> int:
	return Battle.base_damage(me, foe, skill, -1 if skill != null else me.state.get_basic_power())


## A usable plain damage skill that reaches [param target].
static func _is_blow(battle: Battle, skill: AbilityData, target: Combatant) -> bool:
	return skill.power_percent > 0 and skill.effect == &"" and battle.why_not(skill) == "" \
			and battle.get_targets(skill).has(target)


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
	var line: int = LATE_HEAL_PERCENT if newcomer else (EARLY_HEAL_PERCENT if skilled else HEAL_PERCENT)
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
	if _hurts(me, target, null) * 9 / 10 >= hp:
		return null
	var finisher: AbilityData = null
	var hardest: AbilityData = null
	var best: int = 0
	for skill: AbilityData in me.get_skills():
		if not _is_blow(battle, skill, target):
			continue
		var damage: int = _hurts(me, target, skill)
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
