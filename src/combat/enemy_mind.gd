class_name EnemyMind
extends RefCounted
## How enemies decide and how their morale moves (docs/COMBAT_DESIGN.md,
## "How enemies make decisions"; ADR 0016). Owned by [Battle].
##
## A tier I enemy keeps Battle's simple weighted pick. Tiers II-VI score
## every legal move (basic attack, each affordable skill off cooldown, Guard)
## against every legal target, using only what an enemy may know: what is
## visible now (health bars, statuses, guards, drawn weapons, who is
## covering whom) and actions that have already resolved. Never a highlighted
## command, an uncommitted target, the party's bag, unused abilities or the
## RNG. Scoring never reads the RNG; only morale rolls do.
##
## Each enemy keeps a short history of what it saw this encounter. A
## pattern seen often enough in the last [constant WINDOW] party actions
## raises the priority of a response already in its kit, and fades when the
## tactic stops. Dangerous moves are telegraphed a turn early and land only
## after the party has made another decision. Morale is checked once per
## visible turning point (an ally or the leader going down).

## Party actions a pattern is remembered for.
const WINDOW: int = 6
## Sightings in the window that make a pattern, by kind.
const PATTERNS: Dictionary[StringName, int] = {
	&"dodge": 3, &"cover": 2, &"call": 2, &"revive": 2, &"heal": 2, &"guard": 3,
}
## Below this HP percentage a fighter looks vulnerable.
const VULNERABLE_PERCENT: int = 35
## Tier VI: below this HP percentage fear narrows the options.
const FEAR_PERCENT: int = 34
const ENRAGED: String = "res://data/statuses/dev/ai_enraged.tres"
const TIER_NAMES: Array[String] = ["", "I", "II", "III", "IV", "V", "VI"]

var battle: Battle
## Morale rolls for tests and the lab: -1 roll, 0 always hold, 1 always break.
var forced_morale: int = -1
## Last decision per enemy, for the inspector: {"turn", "tier", "archetype",
## "chosen", "candidates": Array[Dictionary] {"label", "score", "reasons"},
## "patterns": PackedStringArray, "note"}.
var reports: Dictionary = {}
## Party normal actions so far (the clock patterns fade by).
var party_actions: int = 0
## Observer -> Array of sightings {"n", "kind", "who", "vs"}.
var _seen: Dictionary = {}
var _events_done: Dictionary = {}
var _last_move: Dictionary = {}


func _init(owner: Battle) -> void:
	battle = owner


static func tier_of(enemy: Combatant) -> int:
	return enemy.state.data.intelligence_tier


func uses_brain(enemy: Combatant) -> bool:
	return not enemy.is_party() and tier_of(enemy) >= 2


# ---- observation ------------------------------------------------------------

## Records what every standing enemy saw in [param action], then checks
## morale. Called once per resolved action.
func observe(action: BattleAction) -> void:
	if action.kind == BattleAction.Kind.FREE:
		return
	if action.actor.is_party() and action.is_normal():
		party_actions += 1
	var sightings: Array[Dictionary] = _sightings(action)
	for observer: Combatant in battle.enemies:
		if observer.is_out():
			continue
		var memory: Array = _seen.get(observer, [])
		memory.append_array(sightings)
		while memory.size() > 32:
			memory.pop_front()
		_seen[observer] = memory
	_morale(action)
	for enemy: Combatant in battle.get_living_enemies():
		if enemy.has_trait(&"coward") and _hp(enemy) < VULNERABLE_PERCENT:
			enemy.wavering = true


## What happened, as one sighting per kind and person (a flurry counts once).
func _sightings(action: BattleAction) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var add := func(kind: StringName, who: Combatant, vs: Combatant) -> void:
		for s: Dictionary in out:
			if s["kind"] == kind and s["who"] == who:
				return
		out.append({"n": party_actions, "kind": kind, "who": who, "vs": vs})
	var actor: Combatant = action.actor
	if actor.is_party():
		if action.kind == BattleAction.Kind.GUARD:
			add.call(&"guard", actor, null)
			if action.target != null and action.target != actor:
				add.call(&"cover", actor, action.target)
		elif action.kind == BattleAction.Kind.CALL:
			add.call(&"call", actor, null)
		elif action.ability != null and action.ability.intercept:
			add.call(&"cover", actor, action.target)
		if actor.in_hand == &"handgun":
			add.call(&"armed", actor, null)
	for hit: BattleAction.Hit in action.hits:
		var source: Combatant = hit.source(action)
		if hit.target.is_party():
			if source.is_party():
				if hit.revived:
					add.call(&"revive", source, hit.target)
				elif hit.healed > 0:
					add.call(&"heal", source, hit.target)
				for status: StatusData in hit.statuses_added:
					if not status.harmful:
						add.call(&"setup", hit.target, null)
			else:
				if hit.missed or hit.auto_dodged:
					add.call(&"dodge", hit.target, source)
				if hit.intercepted_for != null:
					add.call(&"cover", hit.target, hit.intercepted_for)
		if hit.counter and hit.by != null and hit.by.is_party():
			add.call(&"counter", hit.by, action.actor)
	return out


## How often [param observer] saw [param kind] (by [param who], if given)
## in the last [constant WINDOW] party actions.
func count(observer: Combatant, kind: StringName, who: Combatant = null) -> int:
	var total: int = 0
	for s: Dictionary in _seen.get(observer, []):
		if s["kind"] == kind and (who == null or s["who"] == who) and s["n"] > party_actions - WINDOW:
			total += 1
	return total


## Patterns [param observer] recognizes now: {"kind", "who", "count"}. Only
## tier V and up recognize repeated tactics.
func patterns(observer: Combatant) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if tier_of(observer) < 5:
		return found
	for kind: StringName in PATTERNS:
		if kind == &"guard":
			var n: int = count(observer, kind)
			if n >= PATTERNS[kind]:
				found.append({"kind": kind, "who": null, "count": n})
			continue
		for member: Combatant in battle.party:
			var n: int = count(observer, kind, member)
			if n >= PATTERNS[kind]:
				found.append({"kind": kind, "who": member, "count": n})
	return found


func _has_pattern(found: Array[Dictionary], kind: StringName, who: Combatant = null) -> bool:
	return found.any(func(p: Dictionary) -> bool: return p["kind"] == kind and (who == null or p["who"] == who))


## Did [param observer] see [param kind] by [param who] in the last party action?
func _just_saw(observer: Combatant, kind: StringName, who: Combatant) -> bool:
	for s: Dictionary in _seen.get(observer, []):
		if s["kind"] == kind and s["who"] == who and s["n"] == party_actions:
			return true
	return false


# ---- deciding -----------------------------------------------------------------

## Takes [param enemy]'s turn: a telegraphed move lands (or is held until
## the party has answered), else the best-scoring move.
func take_turn(enemy: Combatant) -> BattleAction:
	if not enemy.commitment.is_empty():
		var held: BattleAction = _follow_through(enemy)
		if held != null:
			return held
	var gun: BattleAction = battle.firearms.decide_to_draw(enemy)
	if gun != null:
		var data: CharacterData = enemy.state.data
		reports[enemy] = {"turn": battle.turn_count, "tier": data.intelligence_tier, "archetype": data.archetype,
				"chosen": "Draw handgun", "candidates": [], "patterns": PackedStringArray(),
				"note": "Decided to draw."}
		return gun
	var choice: Dictionary = decide(enemy)
	var skill: AbilityData = choice["ability"]
	var target: Combatant = choice["target"]
	var notes := PackedStringArray()
	if choice.get("tell", "") != "":
		notes.append(choice["tell"])
	_last_move[enemy] = choice["key"]
	if choice["guard"]:
		return battle.enemy_guard(enemy, notes, choice.get("cover") as Combatant)
	if is_dangerous(skill):
		enemy.commitment = {"ability": skill, "target": target if skill.is_single_target() else null,
				"at": battle.firearms.party_decisions}
		notes.insert(0, "%s winds up: %s%s." % [enemy.get_display_name(), skill.display_name,
				(" at " + target.get_display_name()) if skill.is_single_target() and target != null else ""])
		return battle.enemy_windup(enemy, target, notes)
	return battle.enemy_act(enemy, skill, target, notes)


## The telegraphed move, if it can still happen: held while the party hasn't
## had a decision since it was announced, else it lands on the locked target
## (or the best remaining one). Null if it had to be dropped.
func _follow_through(enemy: Combatant) -> BattleAction:
	var skill: AbilityData = enemy.commitment["ability"]
	var locked: Combatant = enemy.commitment.get("target") as Combatant
	if enemy.is_sealed() or not enemy.can_afford(skill):
		enemy.commitment = {}
		return null
	if battle.firearms.party_decisions <= int(enemy.commitment["at"]):
		return battle.enemy_windup(enemy, locked, PackedStringArray(["%s holds the windup." % enemy.get_display_name()]))
	enemy.commitment = {}
	var target: Combatant = locked
	if skill.is_single_target() and (target == null or target.is_out()):
		target = _best_target_for(enemy, skill)
	elif not skill.is_single_target():
		var foes: Array[Combatant] = battle.targets_for(enemy, skill.target)
		target = foes[0] if not foes.is_empty() else null
	if target == null:
		return null
	_last_move[enemy] = _key(skill, target)
	return battle.enemy_act(enemy, skill, target)


## A move worth announcing: heavy, very strong, a guard break or an area attack.
static func is_dangerous(skill: AbilityData) -> bool:
	return skill != null and skill.is_offensive() and (skill.weight == AbilityData.Weight.HEAVY
			or skill.power_percent >= 200 or skill.guard_break or skill.target == AbilityData.Target.ALL_ENEMIES)


## Scores every legal move for [param enemy] and returns the best:
## {"ability", "target", "guard", "cover", "score", "label", "key", "tell"}.
## Stores the full breakdown in [member reports]. Reads no RNG.
func decide(enemy: Combatant) -> Dictionary:
	var found: Array[Dictionary] = patterns(enemy)
	var candidates: Array[Dictionary] = _candidates(enemy, found)
	var fear: bool = tier_of(enemy) >= 6 and _hp(enemy) < FEAR_PERCENT
	if fear:
		var narrowed: Array[Dictionary] = candidates.filter(func(c: Dictionary) -> bool:
				return not c["guard"] and (c["ability"] == null or (c["ability"] as AbilityData).is_offensive()))
		if not narrowed.is_empty():
			candidates = narrowed
	var order: Array[int] = []
	for i: int in candidates.size():
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		var sa: int = candidates[a]["score"]
		var sb: int = candidates[b]["score"]
		return sa > sb or (sa == sb and a < b))
	var sorted: Array[Dictionary] = []
	for i: int in order:
		sorted.append(candidates[i])
	var best: Dictionary = sorted[0]
	var lines := PackedStringArray()
	for p: Dictionary in found:
		lines.append("%s%s x%d" % [p["kind"], (" (" + (p["who"] as Combatant).get_display_name() + ")") if p["who"] != null else "", p["count"]])
	reports[enemy] = {
		"turn": battle.turn_count, "tier": tier_of(enemy), "archetype": enemy.state.data.archetype,
		"chosen": best["label"], "candidates": sorted, "patterns": lines,
		"note": "fear narrows the options" if fear else "",
	}
	best["tell"] = _tell(enemy, best, found)
	return best


## A visible change in stance when a recognized pattern drives the choice.
func _tell(enemy: Combatant, best: Dictionary, found: Array[Dictionary]) -> String:
	if found.is_empty():
		return ""
	for reason: String in best["reasons"]:
		if reason.contains("pattern"):
			return "%s changes stance." % enemy.get_display_name()
	return ""


func _candidates(enemy: Combatant, found: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var foes: Array[Combatant] = battle.targets_for(enemy, AbilityData.Target.ENEMY)
	var forced: Combatant = battle.constrained_target(enemy)
	if forced != null:
		foes = [forced] as Array[Combatant]
	for foe: Combatant in foes:
		out.append(_score(enemy, null, foe, found))
	if not enemy.is_sealed():
		for skill: AbilityData in enemy.get_skills():
			if not enemy.can_afford(skill) or enemy.cooldown_left(skill) > 0:
				continue
			match skill.target:
				AbilityData.Target.ENEMY:
					for foe: Combatant in foes:
						out.append(_score(enemy, skill, foe, found))
				AbilityData.Target.ALL_ENEMIES:
					if not foes.is_empty():
						out.append(_score(enemy, skill, foes[0], found))
				AbilityData.Target.SELF, AbilityData.Target.ALL_ALLIES:
					out.append(_score(enemy, skill, enemy, found))
				_:
					for ally: Combatant in battle.targets_for(enemy, skill.target):
						out.append(_score(enemy, skill, ally, found))
	out.append(_score_guard(enemy))
	return out


func _best_target_for(enemy: Combatant, skill: AbilityData) -> Combatant:
	var best: Combatant = null
	var top: int = -1000000
	var found: Array[Dictionary] = patterns(enemy)
	for foe: Combatant in battle.targets_for(enemy, skill.target):
		var c: Dictionary = _score(enemy, skill, foe, found)
		if c["score"] > top:
			top = c["score"]
			best = foe
	return best


func _key(skill: AbilityData, target: Combatant) -> String:
	return "%s>%s" % [skill.id if skill != null else &"attack", target.get_instance_id() if target != null else 0]


# ---- scoring --------------------------------------------------------------------

## A running score and its reasons, for the inspector.
class Tally:
	var score: int = 0
	var reasons := PackedStringArray()

	func add(points: int, why: String) -> void:
		score += points
		reasons.append("%+d %s" % [points, why])


func _score(enemy: Combatant, skill: AbilityData, target: Combatant, found: Array[Dictionary]) -> Dictionary:
	var tier: int = tier_of(enemy)
	var tally := Tally.new()
	var offensive: bool = skill == null or skill.is_offensive()
	if offensive:
		_score_offense(enemy, skill, target, found, tier, tally)
	else:
		_score_support(enemy, skill, target, tier, tally)
	if skill != null:
		var cost: int = enemy.cost_of(skill)
		if cost > 0:
			var opening: bool = Array(tally.reasons).any(func(r: String) -> bool:
					return r.contains("opening") or r.contains("finish") or r.contains("pattern") or r.contains("setup"))
			var left: int = enemy.state.stamina - cost
			if tier >= 4 and not opening and left * 100 < enemy.state.get_max_stamina() * 40:
				tally.add(-8, "saving SP for an opening")
			elif tier < 4:
				tally.add(-(cost >> 2), "costs %d SP" % cost)
		var bias: int = _archetype_bias(enemy.state.data.archetype, skill)
		if bias != 0:
			tally.add(bias, "%s's job" % enemy.state.data.archetype)
	if tier >= 5 and _last_move.get(enemy, "") == _key(skill, target):
		tally.add(-6, "varies a repeated action")
	var move: String = skill.display_name if skill != null else "Attack"
	var on: String = target.get_display_name() if target != null else "?"
	if skill != null and skill.target == AbilityData.Target.ALL_ENEMIES:
		on = "everyone"
	return {"ability": skill, "target": target, "guard": false, "score": tally.score,
			"label": "%s on %s" % [move, on], "reasons": tally.reasons, "key": _key(skill, target)}


func _score_offense(enemy: Combatant, skill: AbilityData, target: Combatant, found: Array[Dictionary],
		tier: int, tally: Tally) -> void:
	var area: bool = skill != null and skill.target == AbilityData.Target.ALL_ENEMIES
	var hits: Array[Combatant] = [target]
	if area:
		hits = battle.targets_for(enemy, AbilityData.Target.ENEMY)
	var power: int = skill.power_percent if skill != null else 100
	tally.add(10 if skill == null or power > 0 else 6, "base")
	if power > 0:
		var share: int = 0
		for on: Combatant in hits:
			share += Battle.base_damage(enemy, on, skill) * 30 / maxi(on.state.get_max_health(), 1)
		tally.add(mini(share, 40), "expected damage")
		if area and hits.size() > 1 and tier >= 2:
			tally.add(3 * (hits.size() - 1), "reaches %d" % hits.size())
	for on: Combatant in hits:
		var who: String = on.get_display_name()
		if tier >= 2 and power > 0 and Battle.base_damage(enemy, on, skill) >= on.state.health:
			tally.add(15, "can finish %s" % who)
		if tier >= 2 and _hp(on) < VULNERABLE_PERCENT and not area:
			tally.add(10, "%s is vulnerable" % who)
		if tier >= 3 and (on.exposed or on.staggered) and not area:
			tally.add(10, "opening: %s is exposed" % who)
		if tier >= 2 and on.guarding and not area:
			if skill != null and skill.guard_break:
				tally.add(12, "opening: breaks %s's guard" % who)
			else:
				tally.add(-5, "%s is guarding" % who)
		if tier >= 3 and not area and _setting_up(on):
			if skill != null and _interrupts(skill):
				tally.add(10, "interrupts %s's setup" % who)
			elif on.in_hand == &"handgun":
				tally.add(6, "%s has a gun out" % who)
		if tier >= 3 and not area and (_just_saw(enemy, &"heal", on) or _just_saw(enemy, &"revive", on)):
			tally.add(8, "%s just patched someone up" % who)
		if tier >= 4 and not area and count(enemy, &"counter", on) > 0:
			if skill == null or skill.counterable:
				tally.add(-10, "%s counters" % who)
			else:
				tally.add(4, "can't be countered")
		if tier >= 6 and not area and _is_medic(on):
			tally.add(10, "reads the crew: %s is the medic" % who)
		if skill != null and not skill.statuses.is_empty() and tier >= 2 and not area:
			var fresh: bool = skill.statuses.any(func(s: StatusData) -> bool: return not on.has_status(s.id))
			if not fresh:
				tally.add(-20, "%s already has it" % who)
			elif tier >= 4 and on.statuses.any(func(e: StatusEffect) -> bool: return e.data.harmful):
				tally.add(6, "stacks statuses on %s" % who)
	if not area and target != null and tier <= 2 and target.kit != null:
		tally.add(mini(target.kit.threat() * 2, 8), "nearest threat")
	# Recognized patterns (tier V+).
	if skill != null and skill.guard_break and _has_pattern(found, &"guard"):
		tally.add(15, "pattern: the party keeps guarding")
	if area and _has_pattern(found, &"cover"):
		tally.add(15, "pattern: someone keeps covering")
	if not area and target != null:
		if _has_pattern(found, &"revive", target) or _has_pattern(found, &"heal", target):
			tally.add(12, "pattern: %s keeps bringing people back" % target.get_display_name())
		if _has_pattern(found, &"dodge", target):
			if skill != null and skill.never_misses:
				tally.add(12, "pattern: %s keeps dodging" % target.get_display_name())
			else:
				tally.add(-5, "%s keeps dodging" % target.get_display_name())
		if skill != null and skill.shift_work > 0 and _has_pattern(found, &"call", target):
			tally.add(12, "pattern: saves an interrupt for %s's calls" % target.get_display_name())
	elif area and found.any(func(p: Dictionary) -> bool: return p["kind"] == &"dodge"):
		tally.add(12, "pattern: a sweep for someone who keeps dodging")
	if enemy.rage > 0:
		tally.add(4 * enemy.rage, "enraged")


func _score_support(enemy: Combatant, skill: AbilityData, target: Combatant, tier: int, tally: Tally) -> void:
	var who: String = target.get_display_name() if target != null else "?"
	var helped: bool = false
	if skill.revive_percent > 0:
		helped = true
		tally.add(25 if target != null and target.state.is_defeated() else -30, "gets %s back up" % who)
	if skill.heal_percent > 0 or skill.heal_missing_percent > 0:
		helped = true
		var pct: int = _hp(target)
		if pct < 50:
			tally.add(10 + (100 - pct) / 3 + (4 if tier >= 4 else 0), "patches up %s" % who)
		else:
			tally.add(-10, "%s doesn't need it" % who)
	if skill.intercept:
		helped = true
		if target == enemy or target.covering != null:
			tally.add(-30, "nothing to cover")
		elif tier >= 3 and (_hp(target) < 50 or target.has_trait(&"leader")):
			tally.add(14, "protects %s" % who)
		else:
			tally.add(-5, "%s isn't in danger" % who)
	if skill.cleanse or skill.cleanse_one:
		helped = true
		var dirty: bool = target.statuses.any(func(e: StatusEffect) -> bool: return e.data.harmful)
		tally.add(10 if dirty else -20, "clears %s" % who if dirty else "%s has nothing to clear" % who)
	if not skill.statuses.is_empty():
		helped = true
		var owners: Array[Combatant] = [target]
		if skill.target == AbilityData.Target.ALL_ALLIES:
			owners = battle.targets_for(enemy, skill.target)
		var fresh: bool = owners.any(func(c: Combatant) -> bool:
				return skill.statuses.any(func(s: StatusData) -> bool: return not c.has_status(s.id)))
		if not fresh:
			tally.add(-20, "already has it")
		else:
			tally.add(8 if tier >= 4 else 4, "strengthens %s" % who)
	if skill.shift_work < 0:
		helped = true
		tally.add(6 if tier >= 4 else 2, "hurries %s" % who)
	if not helped:
		tally.add(0, "no clear use")


func _score_guard(enemy: Combatant) -> Dictionary:
	var tier: int = tier_of(enemy)
	var reasons := PackedStringArray(["+2 base"])
	var score: int = 2
	var cover: Combatant = null
	if tier >= 2 and _hp(enemy) < 30 and _last_move.get(enemy, "") != "guard":
		score += 10
		reasons.append("+10 hurt: guards")
	if enemy.has_trait(&"cautious"):
		score += 4
		reasons.append("+4 cautious")
	if tier >= 3 and enemy.passive(&"guard_cover") != null:
		for ally: Combatant in battle.targets_for(enemy, AbilityData.Target.OTHER_ALLY):
			if _hp(ally) < 50 or ally.has_trait(&"leader"):
				cover = ally
				score += 8
				reasons.append("+8 guards %s" % ally.get_display_name())
				break
	return {"ability": null, "target": enemy, "guard": true, "cover": cover, "score": score,
			"label": "Guard", "reasons": reasons, "key": "guard"}


## Job preferences (the moveset is the same; the job picks favourites).
static func _archetype_bias(archetype: StringName, skill: AbilityData) -> int:
	match archetype:
		&"heavy":
			return 4 if skill.weight == AbilityData.Weight.HEAVY else 0
		&"boxer":
			return 3 if skill.weight == AbilityData.Weight.QUICK else 0
		&"hustler":
			return 6 if skill.steal or skill.shift_work != 0 else 0
		&"enforcer":
			return 6 if skill.intercept or skill.guard_break else 0
		&"shot_caller", &"lieutenant":
			return 6 if not skill.is_offensive() and not skill.statuses.is_empty() else 0
		&"professional", &"mastermind":
			return 4 if _interrupts(skill) else 0
	return 0


static func _interrupts(skill: AbilityData) -> bool:
	return skill.shift_work > 0 or skill.stagger_chance > 0 or skill.statuses.any(func(s: StatusData) -> bool: return s.stun)


## Visible preparation: a buff, a drawn gun or a bonus action coming.
static func _setting_up(c: Combatant) -> bool:
	return c.in_hand == &"handgun" or c.bonus_pending or not c.get_buffs().is_empty()


## Has healing or revival in their kit (Volkov reads the whole crew).
static func _is_medic(c: Combatant) -> bool:
	return c.get_skills().any(func(a: AbilityData) -> bool: return a.revive_percent > 0 or a.heal_percent > 0)


static func _hp(c: Combatant) -> int:
	return c.state.health * 100 / maxi(c.state.get_max_health(), 1)


# ---- morale -----------------------------------------------------------------------

## Turning points in [param action]: an enemy knocked out or gone. Each
## standing enemy resolves each event once.
func _morale(action: BattleAction) -> void:
	var events: Array[Combatant] = []
	for down: Combatant in action.knocked_out:
		if not down.is_party():
			events.append(down)
	for hit: BattleAction.Hit in action.hits:
		if hit.departed and not hit.target.is_party() and not events.has(hit.target):
			events.append(hit.target)
	for fallen: Combatant in events:
		for enemy: Combatant in battle.get_living_enemies():
			var key: String = "%d|%d" % [fallen.get_instance_id(), enemy.get_instance_id()]
			if _events_done.has(key):
				continue
			_events_done[key] = true
			_react(enemy, fallen, action)


func _react(enemy: Combatant, fallen: Combatant, action: BattleAction) -> void:
	if enemy.is_out() or enemy.state.data.ignores_morale or enemy.has_trait(&"never_surrenders"):
		return
	var who: String = enemy.get_display_name()
	var leader_down: bool = fallen.has_trait(&"leader")
	if enemy.has_trait(&"hired") and leader_down:
		_leave(enemy, &"flee", action, "%s runs: nobody's paying now." % who)
		return
	if enemy.has_trait(&"coward"):
		var chance: int = 50 + (25 if _hp(enemy) < VULNERABLE_PERCENT else 0) + (25 if leader_down else 0)
		if _roll(chance):
			_leave(enemy, &"surrender", action, "%s gives up." % who)
		else:
			enemy.wavering = true
			action.notes.append("%s wavers." % who)
		return
	if enemy.has_trait(&"loyal"):
		enemy.rage += 1
		var status: StatusData = load(ENRAGED) as StatusData
		if status != null:
			enemy.add_status(status, enemy)
		action.notes.append("%s gets angrier." % who)
		return
	if enemy.has_trait(&"professional"):
		var hurt: Combatant = null
		for ally: Combatant in battle.get_living_enemies():
			if ally != enemy and _hp(ally) < 50 and not ally.has_trait(&"never_surrenders") \
					and (hurt == null or _hp(ally) < _hp(hurt)):
				hurt = ally
		if hurt != null:
			enemy.guarding = true
			_leave(hurt, &"retreat", action, "%s covers %s's retreat." % [who, hurt.get_display_name()])


func _leave(enemy: Combatant, how: StringName, action: BattleAction, note: String) -> void:
	enemy.left_how = how
	var hit := BattleAction.Hit.new(enemy)
	hit.departed = true
	action.hits.append(hit)
	battle.depart(enemy)
	action.notes.append(note)


func _roll(chance: int) -> bool:
	if forced_morale >= 0:
		return forced_morale == 1
	return battle.roll(chance)


# ---- inspector ------------------------------------------------------------------

## The last decision of [param enemy], as lines for the development
## inspector: tier, job, patterns, then the top [param top] moves and why.
func explain(enemy: Combatant, top: int = 4) -> PackedStringArray:
	var lines := PackedStringArray()
	var data: CharacterData = enemy.state.data
	var head: String = "%s  [Tier %s %s]" % [enemy.get_display_name(), TIER_NAMES[data.intelligence_tier],
			data.archetype if data.archetype != &"" else "-"]
	if not data.traits.is_empty():
		head += "  " + ", ".join(PackedStringArray(data.traits))
	if enemy.is_out():
		head += "  (out%s)" % ((": " + String(enemy.left_how)) if enemy.left_how != &"" else "")
	lines.append(head)
	var gun: String = battle.firearms.explain_draw(enemy)
	if gun != "":
		lines.append(gun)
	if enemy.kit != null and enemy.kit.has_method(&"explain_mind"):
		lines.append_array(enemy.kit.call(&"explain_mind") as PackedStringArray)
		return lines
	if tier_of(enemy) < 2:
		lines.append("  Tier I: weighted pick at the nearest threat.")
		return lines
	if not enemy.commitment.is_empty():
		lines.append("  Committed: " + battle.describe_intent(enemy))
	var report: Dictionary = reports.get(enemy, {})
	if report.is_empty():
		lines.append("  No decision yet.")
		return lines
	if not (report["patterns"] as PackedStringArray).is_empty():
		lines.append("  Sees: " + ", ".join(report["patterns"]))
	if report["note"] != "":
		lines.append("  " + report["note"])
	var shown: int = 0
	for c: Dictionary in report["candidates"]:
		if shown >= top:
			break
		lines.append("  %s%4d  %s: %s" % [">" if shown == 0 else " ", c["score"], c["label"], ", ".join(c["reasons"])])
		shown += 1
	return lines
