class_name GantryPolicy
extends RefCounted
## Plays the party's side of Gantry Plaza for the balance simulations
## (docs/GANTRY_BALANCE.md). Five ways of playing, from someone who only
## attacks and heals to a crew that uses every documented counter and its
## bonds. Each reads only what the player sees on screen: Volkov's announced
## move and who it's aimed at, his visible buffs and stance, the "Contingency
## Plan next" line, everyone's HP, SP and conditions. No look-ahead, no
## rolls, nothing from his mind.
##
## Every command carries a reason. "answer:<what>" marks a deliberate
## response to something Volkov showed; anything else is ordinary play. The
## harness uses that to tell deliberate counters from incidental ones (an
## Ankle Breaker picked because it was the strongest hit Darius could afford
## still slows him, but nobody meant it).

enum Style {
	## Basic attacks and healing: Attack, First Aid, revives, food. Nothing
	## else.
	BASIC,
	## The hardest hit each member can afford; heals and revives only in an
	## emergency. Never guards.
	AGGRESSIVE,
	## Aggressive damage, ordinary healing, and the obvious defensive
	## answers: cover whoever is marked, shield or guard against an
	## announced party-wide hit. Leaves his buffs, stance and plan alone.
	COMPETENT,
	## Every documented counter: steal his buffs, slow him, cover the mark,
	## shield the party, cleanse stacked statuses, keep SP up against
	## Suppression, stop guarding when Pressured, don't swing into
	## Calculated Risk.
	COORDINATED,
	## Coordinated, plus pair attacks, ultimates and Thicker Than Blood when
	## they're ready (for a party with bonds).
	OPTIMIZED,
	## "The Busiest Woman in Queens": Tina plays coordinated, the other three
	## only swing and eat (James, 2026-12-20: "Tina carrying three drunken
	## assholes through the final boss"). Should be very hard, never
	## impossible.
	BUSIEST,
}

const NAMES: PackedStringArray = ["basic", "aggressive", "competent", "coordinated", "optimized", "busiest"]

## Volkov's buffs worth taking, most valuable first.
const STEAL_ORDER: Array[StringName] = [&"volkov_initiative", &"volkov_posture", &"volkov_second_opinion"]

var style: Style = Style.COMPETENT
## Commands by name and reason, for reports: {"<command>|<reason>": count}.
var tally: Dictionary[String, int] = {}
## The reason behind the action just taken.
var last_reason: String = ""


static func named(name: String) -> GantryPolicy:
	var p := GantryPolicy.new()
	p.style = NAMES.find(name) as Style
	return p


func get_name() -> String:
	return NAMES[style]


## Plays [param battle] to the end (or [param max_turns]).
func play(battle: Battle, max_turns: int = 3000) -> Battle.Outcome:
	if battle.timeline.get_actors().is_empty():
		battle.start()
	while not battle.is_over() and battle.turn_count < max_turns:
		if battle.is_player_turn():
			act(battle)
		else:
			battle.run_enemy_turn()
	return battle.outcome


# ---- what's on screen ---------------------------------------------------------

## Volkov's announced move, if any (the HUD's intent line).
static func announced(boss: Combatant) -> AbilityData:
	return boss.commitment.get("ability") as AbilityData if not boss.commitment.is_empty() else null


## Who the announced move is aimed at (the HUD's TARGET marks).
static func marks(boss: Combatant) -> Array[Combatant]:
	var out: Array[Combatant] = []
	if not boss.commitment.is_empty():
		out.assign(boss.commitment.get("marks", []))
	return out


## An announced hit on the whole party ("ALL" on every row).
static func area_coming(boss: Combatant) -> bool:
	var move: AbilityData = announced(boss)
	return move != null and move.is_offensive() and not move.is_single_target()


## Someone already stepping in for [param c] (I Got You, the watch).
static func covered(battle: Battle, c: Combatant) -> bool:
	return battle.predict_interceptor(c) != c


static func hp_percent(c: Combatant) -> int:
	return c.state.health * 100 / maxi(c.state.get_max_health(), 1)


static func skill(me: Combatant, id_: StringName) -> AbilityData:
	for s: AbilityData in me.get_skills():
		if s.id == id_:
			return s
	return null


static func harmful_count(c: Combatant) -> int:
	return c.statuses.filter(func(e: StatusEffect) -> bool: return e.data.harmful).size()


# ---- the turn -----------------------------------------------------------------

## Takes the current party member's turn.
func act(battle: Battle) -> BattleAction:
	var me: Combatant = battle.get_current_actor()
	var boss: Combatant = battle.get_living_enemies()[0]
	var mine: Style = style
	if style == Style.BUSIEST:
		style = Style.COORDINATED if me.state.data.id == &"tina" else Style.BASIC
	var done: BattleAction = _choose(battle, me, boss)
	style = mine
	if done == null:
		done = _do(battle.attack(boss), "attack", "fallback")
	if done == null:
		done = _do(battle.guard(), "guard", "fallback")
	return done


func _choose(battle: Battle, me: Combatant, boss: Combatant) -> BattleAction:
	var id_: StringName = me.state.data.id
	var answering: bool = style >= Style.COMPETENT
	var coordinated: bool = style >= Style.COORDINATED
	var out: BattleAction = null

	# Revives come first for everyone who heals at all.
	if id_ == &"tina":
		out = _revive(battle, me)
		if out != null:
			return out

	if style == Style.OPTIMIZED:
		out = _team(battle, me, boss)
		if out != null:
			return out

	if answering:
		out = _answer_marks(battle, me, boss)
		if out != null:
			return out
		out = _answer_area(battle, me, boss)
		if out != null:
			return out

	if coordinated:
		out = _counter_plan(battle, me, boss)
		if out != null:
			return out

	out = _heal(battle, me)
	if out != null:
		return out

	if style == Style.BASIC:
		return _do(battle.attack(boss), "attack", "basic")

	if coordinated and boss.has_status(&"volkov_calculated_risk"):
		out = _around_the_stance(battle, me, boss)
		if out != null:
			return out

	var hit: AbilityData = _best_damage(battle, me)
	if hit != null:
		return _do(battle.use_skill(hit, boss), String(hit.id), "damage")
	if me.state.stamina < 6 and style >= Style.COMPETENT and not (coordinated and me.has_status(&"volkov_pressured")) \
			and battle.turn_count % 3 == 0:
		return _do(battle.guard(), "guard", "catch_breath")
	return _do(battle.attack(boss), "attack", "damage")


# ---- healing ------------------------------------------------------------------

func _revive(battle: Battle, me: Combatant) -> BattleAction:
	var fallen: Array[Combatant] = battle.get_fallen_party()
	var revive: AbilityData = skill(me, &"tina_stay_with_me")
	if fallen.is_empty() or revive == null or battle.why_not(revive) != "":
		return null
	return _do(battle.use_skill(revive, fallen[0]), "revive", "revive")


## Ordinary healing: Tina patches the worst hurt below a line (lower for
## the aggressive player); anyone low eats when nobody else can heal them.
func _heal(battle: Battle, me: Combatant) -> BattleAction:
	var line: int = 25 if style == Style.AGGRESSIVE else 45
	if me.state.data.id == &"tina":
		var low: Combatant = null
		for c: Combatant in battle.get_living_party():
			if hp_percent(c) < line and (low == null or hp_percent(c) < hp_percent(low)):
				low = c
		var aid: AbilityData = skill(me, &"tina_first_aid")
		if low != null and aid != null and battle.why_not(aid) == "":
			return _do(battle.use_skill(aid, low), "first_aid", "heal")
		return null
	var food_line: int = 20 if style == Style.AGGRESSIVE else 30
	var tina_up: bool = battle.party.any(func(c: Combatant) -> bool:
			return c.state.data.id == &"tina" and not c.is_out())
	if hp_percent(me) < food_line and not tina_up:
		var food: ItemData = _food(battle)
		if food != null:
			return _do(battle.use_item(food, me), "item", "heal")
	return null


# ---- answering what he announced --------------------------------------------------

## A single-target telegraph (Neutralize, Crossfire...): Sergio steps in
## front of the mark; the mark guards if the hit would put them down.
func _answer_marks(battle: Battle, me: Combatant, boss: Combatant) -> BattleAction:
	var aimed: Array[Combatant] = marks(boss)
	if aimed.is_empty():
		return null
	var move: AbilityData = announced(boss)
	if me.state.data.id == &"player":
		var cover: AbilityData = skill(me, &"sergio_i_got_you")
		for target: Combatant in aimed:
			if target != me and cover != null and battle.why_not(cover) == "" and battle.get_targets(cover).has(target) \
					and not covered(battle, target):
				return _do(battle.use_skill(cover, target), "i_got_you", "answer:cover")
	var all_covered: bool = aimed.all(func(c: Combatant) -> bool: return covered(battle, c))
	if aimed.has(me) and not covered(battle, me) and move.power_percent >= 200 and not me.guarding:
		if style >= Style.COORDINATED and me.state.data.id == &"darius" and not me.has_status(&"you_missed"):
			var dodge: AbilityData = skill(me, &"darius_you_missed")
			if dodge != null and battle.why_not(dodge) == "":
				return _do(battle.use_skill(dodge, me), "darius_you_missed", "answer:dodge")
		return _do(battle.guard(), "guard", "answer:guard_mark")
	if style < Style.COORDINATED or all_covered or move.power_percent < 200:
		return null
	# The whole crew answers, not just Sergio: Tina tops up or shields the
	# mark, Alex takes the edge off his swing.
	var id_: StringName = me.state.data.id
	if id_ == &"tina":
		var low: Combatant = null
		for c: Combatant in aimed:
			if hp_percent(c) < 70 and (low == null or hp_percent(c) < hp_percent(low)):
				low = c
		var aid: AbilityData = skill(me, &"tina_first_aid")
		if low != null and aid != null and battle.why_not(aid) == "":
			return _do(battle.use_skill(aid, low), "first_aid", "answer:shield")
		var shield: AbilityData = skill(me, &"tina_scene_safe")
		if not me.has_status(&"scene_safe") and shield != null and battle.why_not(shield) == "":
			return _do(battle.use_skill(shield), "scene_safe", "answer:shield")
	if id_ == &"alex" and not boss.has_status(&"toned_down"):
		var tone: AbilityData = skill(me, &"alex_watch_your_tone")
		if tone != null and battle.why_not(tone) == "":
			return _do(battle.use_skill(tone, boss), "alex_watch_your_tone", "answer:shield")
	return null


## An announced party-wide hit: Tina raises Scene Safe; the hurt guard.
func _answer_area(battle: Battle, me: Combatant, boss: Combatant) -> BattleAction:
	if not area_coming(boss):
		return null
	if me.state.data.id == &"tina" and not me.has_status(&"scene_safe"):
		var shield: AbilityData = skill(me, &"tina_scene_safe")
		if shield != null and battle.why_not(shield) == "":
			return _do(battle.use_skill(shield), "scene_safe", "answer:shield")
	var last_resort: bool = announced(boss).id == &"volkov_last_resort"
	var line: int = 101 if last_resort else 60
	if hp_percent(me) < line and not me.guarding:
		return _do(battle.guard(), "guard", "answer:guard_area")
	return null


## His plan, not his blows: take his buffs, slow him, clear what he stacks
## on one person (Exploit), give SP back to whoever he's draining.
func _counter_plan(battle: Battle, me: Combatant, boss: Combatant) -> BattleAction:
	var id_: StringName = me.state.data.id
	if id_ == &"alex":
		var steal: AbilityData = skill(me, &"alex_hostile_takeover")
		if steal != null and battle.why_not(steal) == "":
			var buffs: Array[StatusEffect] = boss.get_buffs()
			for wanted: StringName in STEAL_ORDER:
				for i: int in buffs.size():
					if buffs[i].data.id == wanted:
						return _do(battle.use_skill(steal, boss, i), "hostile_takeover", "answer:steal")
	if id_ == &"darius" and not boss.has_status(&"slowed"):
		var kit: BossKit = boss.kit as BossKit
		var slow: AbilityData = skill(me, &"darius_ankle_breaker")
		if kit != null and kit.phase < 2 and slow != null and battle.why_not(slow) == "":
			return _do(battle.use_skill(slow, boss), "darius_ankle_breaker", "answer:slow")
	if id_ == &"tina":
		var worst: Combatant = null
		for c: Combatant in battle.get_living_party():
			if harmful_count(c) >= 2 and (worst == null or harmful_count(c) > harmful_count(worst)):
				worst = c
		var clean: AbilityData = skill(me, &"tina_walk_it_off")
		if worst != null and clean != null and battle.why_not(clean) == "":
			return _do(battle.use_skill(clean, worst), "walk_it_off", "answer:cleanse")
		var drained: Combatant = null
		for c: Combatant in battle.get_living_party():
			if c != me and c.state.stamina < 8 and hp_percent(c) > 45 and (drained == null or c.state.stamina < drained.state.stamina):
				drained = c
		var five: AbilityData = skill(me, &"tina_take_five")
		if drained != null and five != null and battle.why_not(five) == "" and me.state.stamina >= 34:
			return _do(battle.use_skill(five, drained), "take_five", "answer:restore_sp")
	return null


## Calculated Risk is up: hit him with something it can't counter (an area
## swing), or do something useful that isn't a swing.
func _around_the_stance(battle: Battle, me: Combatant, boss: Combatant) -> BattleAction:
	for id_: StringName in [&"sergio_enough", &"darius_windmill", &"alex_consider_this_a_warning"]:
		var wide: AbilityData = skill(me, id_)
		if wide != null and battle.why_not(wide) == "":
			return _do(battle.use_skill(wide, boss), String(id_), "answer:stance")
	if me.state.data.id == &"alex":
		var tone: AbilityData = skill(me, &"alex_watch_your_tone")
		if tone != null and battle.why_not(tone) == "" and not boss.has_status(&"toned_down"):
			return _do(battle.use_skill(tone, boss), "alex_watch_your_tone", "answer:stance")
	return null


# ---- bonds (optimized) --------------------------------------------------------------

func _team(battle: Battle, me: Combatant, boss: Combatant) -> BattleAction:
	if battle.why_no_thicker_than_blood() == "":
		return _do(battle.use_thicker_than_blood(boss), "thicker_than_blood", "team")
	if battle.why_no_ultimate() == "":
		var targets: Array[Combatant] = battle.get_ultimate_targets()
		var on: Combatant = null
		if not targets.is_empty():
			on = boss if targets.has(boss) else targets[0]
		var ult: BattleAction = battle.use_ultimate(on)
		if ult != null:
			return _do(ult, "ultimate", "team")
	if marks(boss).is_empty() and not area_coming(boss):
		for option: Dictionary in battle.get_duo_options():
			if String(option["why"]) != "":
				continue
			var bond: BondData = option["bond"]
			var duo: AbilityData = option["ability"]
			var on: Combatant = boss if duo.is_single_target() and duo.target == AbilityData.Target.ENEMY else null
			if duo.target == AbilityData.Target.ALLY or duo.target == AbilityData.Target.OTHER_ALLY:
				on = option["partner"]
			var done: BattleAction = battle.use_duo(bond.id, on)
			if done != null:
				return _do(done, "duo:" + String(bond.id), "team")
	return null


# ---- damage -------------------------------------------------------------------------

## The hardest single hit this member can afford now. Status riders don't
## matter to this choice (that's how a slow can be incidental).
func _best_damage(battle: Battle, me: Combatant) -> AbilityData:
	var best: AbilityData = null
	for s: AbilityData in me.get_skills():
		if s.target != AbilityData.Target.ENEMY or s.power_percent <= 0 or s.effect != &"":
			continue
		if battle.why_not(s) != "" or me.state.stamina - battle.cost_of(s) < 0:
			continue
		if best == null or s.power_percent > best.power_percent:
			best = s
	return best


func _food(battle: Battle) -> ItemData:
	for item: ItemData in battle.inventory.get_items():
		if item.restore_health > 0 and battle.inventory.get_count(item) > 0:
			return item
	return null


func _do(action: BattleAction, what: String, why: String) -> BattleAction:
	if action == null:
		return null
	last_reason = why
	var key: String = "%s|%s" % [what, why]
	tally[key] = int(tally.get(key, 0)) + 1
	return action
