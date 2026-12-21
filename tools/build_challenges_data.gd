extends SceneTree
## Writes the optional challenges and personal weapon stories (ADR 0020;
## docs/COMBAT_DESIGN.md "Other neighborhood grails", "Personal ultimate
## weapons", "Teachers"): the retired boxer's exhibition, the underground
## wrestling ladder, a mastery bout per training tree, their PLACEHOLDER
## opponents and encounters, and the QuestData for the weapon stories.
##
## Runs after the rest of the data tools (it reads the weapons, the dev
## moves and the training trees):
##   ... build_valuables_data.gd, build_whitestone_data.gd,
##   godot --headless --path . -s res://tools/build_challenges_data.gd
##
## Every name, stat and objective here is PLACEHOLDER except what the design
## docs say verbatim (the win lines, weapon names). One authored difficulty:
## the stats are the stats in the fight, never scaled.

const DEV: String = "res://data/abilities/dev/"
const AI_MOVES: String = "res://data/abilities/dev/ai/"
const MOVES: String = "res://data/abilities/challenges/"
const ENEMIES: String = "res://data/enemies/challenges/"
const ENCOUNTERS: String = "res://data/encounters/challenges/"
const CHALLENGES: String = "res://data/challenges/"
const QUESTS: String = "res://data/quests/"
const QUEST_ITEMS: String = "res://data/items/quest/"
const GRAILS: String = "res://data/equipment/weapons/grails/"
const PERSONAL: String = "res://data/equipment/weapons/personal/"
const PLACEHOLDER: String = "PLACEHOLDER."
const IMPROVISED: int = 6  # EquipmentData.Family.IMPROVISED


func _initialize() -> void:
	for dir: String in [MOVES, ENEMIES, ENCOUNTERS, CHALLENGES, QUESTS, QUEST_ITEMS]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var jab: AbilityData = load(DEV + "jab.tres")
	var flurry: AbilityData = load(DEV + "flurry.tres")
	var stun: AbilityData = load(DEV + "stun.tres")
	var haymaker: AbilityData = load(AI_MOVES + "ai_haymaker.tres")
	var breaker: AbilityData = load(AI_MOVES + "ai_guard_break.tres")
	var sweep: AbilityData = load(AI_MOVES + "ai_sweep.tres")

	# The retired boxer: "superior decision-making and counters rather than
	# excessive HP" (James). Top intelligence tier, a boxer's job, innate
	# counters and footwork, and reads_patterns: repeat a move on him and the
	# counter is almost certain ("Break a predictable pattern before the
	# counter"). HP sits with ordinary veterans, well under the dev boss.
	var check_hook := _move("boxer_check_hook", "PLACEHOLDER check hook", jab, {
		"power_percent": 120, "weight": AbilityData.Weight.QUICK, "stamina_cost": 6, "cooldown_turns": 1,
		"defense_bypass_percent": 20})
	var body_shot := _move("boxer_body_shot", "PLACEHOLDER body shot", jab, {
		"power_percent": 150, "weight": AbilityData.Weight.STANDARD, "stamina_cost": 8, "cooldown_turns": 2,
		"guard_break": true})
	var boxer := _enemy("retired_boxer", "PLACEHOLDER retired Astoria boxer", 6, &"boxer",
			[&"reads_patterns", &"never_surrenders"], StatBlock.make(110, 70, 12, 7, 13, 15, 12),
			[jab, check_hook, body_shot, flurry])
	boxer.innate_points = {&"counter": 28, &"evasion": 20, &"crit": 10}
	boxer.ignores_morale = true
	_save(boxer, boxer.resource_path)
	var sparring := _enemy("sparring_partner", "PLACEHOLDER sparring partner", 2, &"boxer",
			[], StatBlock.make(80, 30, 10, 6, 11, 9, 6), [jab, flurry])

	# The underground wrestling card: three rungs, then the champion.
	var wrestlers: Array[CharacterData] = [
		_enemy("wrestler_1", "PLACEHOLDER wrestler (opener)", 2, &"heavy", [], StatBlock.make(90, 30, 12, 7, 8, 7, 5), [jab, haymaker]),
		_enemy("wrestler_2", "PLACEHOLDER wrestler (midcard)", 3, &"heavy", [], StatBlock.make(115, 40, 13, 8, 8, 8, 6), [jab, haymaker, stun]),
		_enemy("wrestler_3", "PLACEHOLDER wrestler (contender)", 4, &"heavy", [&"never_surrenders"], StatBlock.make(140, 50, 14, 9, 9, 9, 6), [jab, haymaker, stun, breaker]),
	]
	var champion := _enemy("wrestling_champion", "PLACEHOLDER underground champion", 5, &"heavy",
			[&"never_surrenders"], StatBlock.make(170, 60, 15, 9, 9, 10, 7), [jab, haymaker, stun, breaker, sweep])
	champion.ignores_morale = true
	_save(champion, champion.resource_path)

	# Mastery opponents, one per tree (PLACEHOLDER: the docs name the
	# teachers, not who they put you in with).
	var garage := _enemy("mastery_whitestone", "PLACEHOLDER garage brawler", 3, &"thug", [], StatBlock.make(95, 30, 12, 8, 10, 8, 6), [jab, haymaker])
	var crowd: Array[CharacterData] = []
	for i: int in 4:
		crowd.append(_enemy("mastery_flushing_%d" % (i + 1), "PLACEHOLDER rowdy club crowd %d" % (i + 1), 2, &"street_punk", [],
				StatBlock.make(40, 15, 9, 4, 9 + i, 6, 6), [jab]))
	var kitchen := _enemy("mastery_jackson_heights", "PLACEHOLDER kitchen brawler", 3, &"heavy", [], StatBlock.make(120, 30, 14, 8, 9, 8, 6), [jab, haymaker, stun])
	var jamaica := _enemy("mastery_jamaica", "PLACEHOLDER Jamaica sparring opponent", 3, &"hustler", [], StatBlock.make(95, 35, 12, 7, 12, 10, 8), [jab, flurry])
	var lic := _enemy("mastery_lic", "PLACEHOLDER LIC sparring opponent", 3, &"enforcer", [], StatBlock.make(110, 35, 13, 9, 9, 8, 6), [jab, breaker, haymaker])

	# Exhibition: solo, bare hands, no items, no backup (COMBAT_DESIGN.md).
	var exhibition := _challenge(&"astoria_exhibition", "The retired boxer's exhibition", &"exhibition", "Astoria",
			"PLACEHOLDER retired Astoria boxer", _encounter("astoria_exhibition", [boxer], true, true))
	exhibition.bare_hands = true
	exhibition.rule_text = "Solo. Bare hands, no items, no backup."
	exhibition.requires_mastered = [&"astoria"]
	exhibition.reward_items = [load(GRAILS + "the_golden_gloves.tres") as ItemData]
	exhibition.win_lines = PackedStringArray([
		"He takes his time undoing the laces.",
		"BOXER: Took you long enough, kid.",
	])
	exhibition.rematch = true
	exhibition.rematch_money = 5000
	_save(exhibition, exhibition.resource_path)

	# The wrestling ladder. Fold the World on the first title win.
	var before: StringName = &""
	for i: int in wrestlers.size():
		var id_: StringName = StringName("wrestling_bout_%d" % (i + 1))
		var bout := _challenge(id_, "Underground card · bout %d" % (i + 1), &"bout", "Queens",
				"PLACEHOLDER promoter", _encounter(String(id_), [wrestlers[i]], true, false))
		bout.rule_text = "One on one."
		if before != &"":
			bout.requires_challenges = [before]
		bout.reward_money = 2500 * (i + 1)
		bout.rematch = true
		bout.rematch_money = 1000 * (i + 1)
		_save(bout, bout.resource_path)
		before = id_
	var title := _challenge(&"wrestling_championship", "Underground championship", &"championship", "Queens",
			"PLACEHOLDER promoter", _encounter("wrestling_championship", [champion], true, false))
	title.rule_text = "One on one, for the belt."
	title.requires_challenges = [before]
	title.reward_items = [load(GRAILS + "fold_the_world.tres") as ItemData]
	title.reward_money = 15000
	title.rematch = true
	title.rematch_money = 7500
	_save(title, title.resource_path)

	# Mastery bouts: each tree's last lesson. Teachers give the rest.
	_mastery(&"whitestone", "Whitestone", "PLACEHOLDER mechanic", [garage], func(c: ChallengeData) -> void:
		c.required_family = IMPROVISED
		c.rule_text = "Improvised weapons only.")
	_mastery(&"astoria", "Astoria", "PLACEHOLDER retired Astoria boxer", [sparring], func(c: ChallengeData) -> void:
		c.bare_hands = true
		c.min_counters = 2
		c.rule_text = "Bare hands. Land two counters.")
	_mastery(&"flushing", "Flushing", "PLACEHOLDER Flushing bouncer", crowd, func(c: ChallengeData) -> void:
		c.rule_text = "Clear the crowd: four at once.")
	_mastery(&"jackson_heights", "Jackson Heights", "PLACEHOLDER Jackson Heights restaurant owner", [kitchen], func(c: ChallengeData) -> void:
		c.min_items_used = 1
		c.rule_text = "Use food or drink in the fight."
		# "Finish the restaurant owner's lessons" (The Sunday Gravy).
		c.reward_items = [load(GRAILS + "the_sunday_gravy.tres") as ItemData])
	_mastery(&"jamaica", "Jamaica", "PLACEHOLDER Jamaica teacher", [jamaica], func(c: ChallengeData) -> void:
		c.rule_text = "PLACEHOLDER rule.")
	_mastery(&"lic", "Long Island City", "PLACEHOLDER LIC teacher", [lic], func(c: ChallengeData) -> void:
		c.rule_text = "PLACEHOLDER rule.")

	_weapon_stories()
	print("challenges data written")
	quit()


func _weapon_stories() -> void:
	var stock := ItemData.new()
	stock.id = &"darius_stock"
	stock.display_name = "PLACEHOLDER Darius's stock"
	stock.description = PLACEHOLDER
	stock.quest_item = true
	stock.usable_in_combat = false
	_save(stock, QUEST_ITEMS + "darius_stock.tres")

	var stick := _quest(&"the_walking_stick", "The Walking Stick", "Long Island City", "PLACEHOLDER older tenant", [
		"PLACEHOLDER objective: help the tenant mark the missing businesses on the relocation plan.",
		"PLACEHOLDER objective: finish every tenant move (3).",
		"PLACEHOLDER objective: go back for the last set of keys.",
	])
	stick.reward_items = [load(PERSONAL + "the_walking_stick.tres") as ItemData]
	_save(stick, stick.resource_path)

	var gloves := _quest(&"paid_in_full", "Paid in Full", "Jamaica", "Darius", [
		"PLACEHOLDER objective: secure Darius's Jamaica storefront.",
		"PLACEHOLDER objective: get Darius's stock out of LIC.",
		"PLACEHOLDER objective: come back the next morning.",
		"PLACEHOLDER objective: load the next tenant's boxes (4).",
		"PLACEHOLDER objective: settle up with the next tenant.",
	])
	gloves.reward_items = [load(PERSONAL + "paid_in_full.tres") as ItemData]
	gloves.set_flags = [&"darius_storefront_open"]
	_save(gloves, gloves.resource_path)

	# Tina's and Sergio's personal stories aren't written yet: one
	# PLACEHOLDER step each, so the rewards stay reachable in play.
	var tina := _quest(&"tina_personal_story", "PLACEHOLDER title: Tina's personal story", "EMS station", "PLACEHOLDER Tina's partner", [
		"PLACEHOLDER objective: Tina's personal story.",
	])
	tina.reward_items = [load(PERSONAL + "night_shift.tres") as ItemData]
	tina.set_flags = [&"completed_tina_personal_story"]
	_save(tina, tina.resource_path)

	var sergio := _quest(&"sergio_personal_story", "PLACEHOLDER title: Sergio's personal story", "Whitestone", "PLACEHOLDER", [
		"PLACEHOLDER objective: Sergio's personal story.",
	])
	sergio.set_flags = [&"completed_sergio_personal_story"]
	_save(sergio, sergio.resource_path)


func _mastery(tree: StringName, where: String, host: String, foes: Array[CharacterData], rules: Callable) -> void:
	var id_: StringName = StringName(String(tree) + "_mastery")
	var bout := _challenge(id_, "%s mastery" % where, &"mastery", where, host, _encounter(String(id_), foes, true, false))
	bout.requires_lessons = [tree]
	bout.training = [tree]
	rules.call(bout)
	_save(bout, bout.resource_path)


func _challenge(id_: StringName, title: String, kind: StringName, where: String, host: String,
		fight: EncounterData) -> ChallengeData:
	var challenge := ChallengeData.new()
	challenge.id = id_
	challenge.title = title
	challenge.kind = kind
	challenge.neighborhood = where
	challenge.host = host
	challenge.encounter = fight
	challenge.resource_path = CHALLENGES + String(id_) + ".tres"
	return challenge


func _encounter(id_: String, foes: Array[CharacterData], solo: bool, no_items: bool) -> EncounterData:
	var fight := EncounterData.new()
	fight.id = StringName("challenge_" + id_)
	fight.enemies = foes
	fight.friendly = true
	fight.solo = solo
	fight.no_items = no_items
	_save(fight, ENCOUNTERS + id_ + ".tres")
	return fight


func _move(id_: String, title: String, base: AbilityData, fields: Dictionary) -> AbilityData:
	var move: AbilityData = base.duplicate() as AbilityData
	move.id = StringName(id_)
	move.display_name = title
	move.description = PLACEHOLDER
	for key: String in fields:
		move.set(key, fields[key])
	_save(move, MOVES + id_ + ".tres")
	return move


func _enemy(id_: String, title: String, tier: int, job: StringName, traits: Array[StringName],
		stats: StatBlock, moves: Array[AbilityData]) -> CharacterData:
	var data := CharacterData.new()
	data.id = StringName(id_)
	data.display_name = title
	data.base_stats = stats
	data.intelligence_tier = tier
	data.archetype = job
	data.traits = traits
	data.skills = moves
	data.special = moves[0]
	_save(data, ENEMIES + id_ + ".tres")
	return data


func _quest(id_: StringName, title: String, where: String, giver: String, objectives: Array[String]) -> QuestData:
	var quest := QuestData.new()
	quest.id = id_
	quest.title = title
	quest.neighborhood = where
	quest.giver = giver
	quest.objectives = objectives
	quest.resource_path = QUESTS + String(id_) + ".tres"
	return quest


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("can't save %s: %s" % [path, error_string(err)])
	resource.take_over_path(path)
