class_name GantryBot
extends RefCounted
## Plays the party's side of a Gantry Plaza fight for the tests and balance
## sims: ordinary command selection by someone who reads the telegraphs (no
## look-ahead, no knowledge of Volkov's rolls). [member answers] turns the
## documented counters on or off, so a sim can compare "untreated" with
## "answered".
##
## Tina revives, patches the lowest ally and shields the party from an
## announced area attack; Sergio steps in front of whoever Volkov marked;
## Alex steals Volkov's buffs; Darius slows him and spends Heat on damage;
## anyone guards against an announced party-wide hit. Everyone else hits as
## hard as their SP allows.

## Use the documented answers (steal, slow, intercept, shield, guard against
## an announced area hit). Off: just attack and heal, and no slowing rider
## picked up through damage selection either (balance review, 2026-12-20).
## The balance sims use [GantryPolicy]; this bot drives the unit tests.
var answers: bool = true
## Use healing at all (off: a party that never heals, for stall tests).
var heals: bool = true
## Only basic attacks and Guard (an underleveled party's stall test).
var basic_only: bool = false
## Actions taken by command name, for reports.
var tally: Dictionary[String, int] = {}


## Plays [param battle] to the end (or [param max_turns]). Returns the outcome.
func play(battle: Battle, max_turns: int = 3000) -> Battle.Outcome:
	if battle.timeline.get_actors().is_empty():
		battle.start()
	while not battle.is_over() and battle.turn_count < max_turns:
		if battle.is_player_turn():
			act(battle)
		else:
			battle.run_enemy_turn()
	return battle.outcome


## Takes the current party member's turn.
func act(battle: Battle) -> BattleAction:
	var me: Combatant = battle.get_current_actor()
	var boss: Combatant = battle.get_living_enemies()[0]
	var kit: VolkovKit = boss.kit as VolkovKit
	var marked: Array[Combatant] = kit.marked() if kit != null else [] as Array[Combatant]
	# An announced hit on everyone (Initiative's windup is a self-buff, not a hit).
	var area_coming: bool = kit != null and not boss.commitment.is_empty() and marked.is_empty() \
			and (boss.commitment["ability"] as AbilityData).is_offensive()
	var id_: StringName = me.state.data.id
	if basic_only:
		return _note("attack", battle.attack(boss))
	if heals and id_ == &"tina":
		var tina_move: BattleAction = _tina(battle, me, area_coming)
		if tina_move != null:
			return tina_move
	if answers and id_ == &"player" and not marked.is_empty():
		var aimed: Combatant = marked[0]
		var cover: AbilityData = _skill(me, &"sergio_i_got_you")
		if aimed != me and cover != null and battle.why_not(cover) == "" and battle.get_targets(cover).has(aimed):
			return _note("i_got_you", battle.use_skill(cover, aimed))
	if answers and area_coming and me.state.health * 100 < me.state.get_max_health() * 70:
		return _note("guard", battle.guard())
	if answers and id_ == &"alex" and not boss.get_buffs().is_empty():
		var steal: AbilityData = _skill(me, &"alex_hostile_takeover")
		if steal != null and battle.why_not(steal) == "":
			return _note("steal", battle.use_skill(steal, boss))
	if answers and id_ == &"darius" and kit != null and kit.phase == 1 and not boss.has_status(&"slowed"):
		var slow: AbilityData = _skill(me, &"darius_ankle_breaker")
		if slow != null and battle.why_not(slow) == "":
			return _note("slow", battle.use_skill(slow, boss))
	if heals and me.state.health * 100 < me.state.get_max_health() * 30 and not battle.party.any(
			func(c: Combatant) -> bool: return c.state.data.id == &"tina" and not c.is_out()):
		var food: ItemData = _food(battle)
		if food != null:
			return _note("item", battle.use_item(food, me))
	var hit: AbilityData = _best_damage(battle, me)
	if hit != null:
		return _note(String(hit.id), battle.use_skill(hit, boss))
	if me.state.stamina < 8 and battle.turn_count % 3 == 0:
		return _note("guard", battle.guard())
	return _note("attack", battle.attack(boss))


func _tina(battle: Battle, me: Combatant, area_coming: bool) -> BattleAction:
	var fallen: Array[Combatant] = battle.get_fallen_party()
	var revive: AbilityData = _skill(me, &"tina_stay_with_me")
	if not fallen.is_empty() and revive != null and battle.why_not(revive) == "":
		return _note("revive", battle.use_skill(revive, fallen[0]))
	var shield: AbilityData = _skill(me, &"tina_scene_safe")
	if answers and area_coming and shield != null and battle.why_not(shield) == "":
		return _note("scene_safe", battle.use_skill(shield))
	var low: Combatant = null
	for c: Combatant in battle.get_living_party():
		if c.state.health * 100 < c.state.get_max_health() * 45 and (low == null or c.state.health < low.state.health):
			low = c
	var aid: AbilityData = _skill(me, &"tina_first_aid")
	if low != null and aid != null and battle.why_not(aid) == "":
		return _note("first_aid", battle.use_skill(aid, low))
	return null


func _best_damage(battle: Battle, me: Combatant) -> AbilityData:
	var best: AbilityData = null
	for skill: AbilityData in me.get_skills():
		if skill.target != AbilityData.Target.ENEMY or skill.power_percent <= 0 or skill.effect != &"":
			continue
		# Without answers, no slows by the back door (Ankle Breaker's rider).
		if not answers and not skill.statuses.is_empty() and skill.statuses.any(
				func(st: StatusData) -> bool: return st.id == &"slowed"):
			continue
		if battle.why_not(skill) != "" or me.state.stamina - battle.cost_of(skill) < 0:
			continue
		if best == null or skill.power_percent > best.power_percent:
			best = skill
	return best


func _food(battle: Battle) -> ItemData:
	for item: ItemData in battle.inventory.get_items():
		if item.restore_health > 0 and battle.inventory.get_count(item) > 0:
			return item
	return null


static func _skill(me: Combatant, id_: StringName) -> AbilityData:
	for skill: AbilityData in me.get_skills():
		if skill.id == id_:
			return skill
	return null


func _note(what: String, action: BattleAction) -> BattleAction:
	tally[what] = int(tally.get(what, 0)) + 1
	return action
