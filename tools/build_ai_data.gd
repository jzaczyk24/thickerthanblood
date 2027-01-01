extends SceneTree
## Writes the enemy-intelligence test content (docs/COMBAT_DESIGN.md, "How
## enemies make decisions"; ADR 0016): PLACEHOLDER enemies for each
## intelligence tier, copies of the dev moves with cooldowns, the Enraged
## morale status, and one representative encounter per tier.
##
##   godot --headless --path . -s res://tools/build_combat_lab_data.gd
##   godot --headless --path . -s res://tools/build_kits_data.gd
##   godot --headless --path . -s res://tools/build_equipment_data.gd
##   godot --headless --path . -s res://tools/build_weapons_data.gd
##   godot --headless --path . -s res://tools/build_firearms_data.gd
##   godot --headless --path . -s res://tools/build_ai_data.gd
##
## Everything it writes is derived and PLACEHOLDER. One authored difficulty:
## the stats here are the stats in the fight, never scaled.

const MOVES: String = "res://data/abilities/dev/ai/"
const DEV: String = "res://data/abilities/dev/"
const STREET_ART: Dictionary[String, String] = {
	"ai_street_punk": "dev_punk",
	"ai_thug": "tough_guy_b",
	"ai_enforcer": "dev_heavy",
	"ai_lieutenant": "dev_shot_caller",
	"ai_professional": "tough_guy_a",
}
const ENEMIES: String = "res://data/enemies/dev/ai/"
const ENCOUNTERS: String = "res://data/encounters/dev/"
const ENRAGED: String = "res://data/statuses/dev/ai_enraged.tres"


func _initialize() -> void:
	for dir: String in [MOVES, ENEMIES, ENCOUNTERS, "res://data/statuses/dev/"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var enraged := StatusData.new()
	enraged.id = &"ai_enraged"
	enraged.display_name = "Enraged"
	enraged.description = "Hits harder, guards worse."
	enraged.harmful = false
	enraged.duration = 9
	enraged.strength_percent = 20
	enraged.vitality_percent = -15
	_save(enraged, ENRAGED)
	var haymaker: AbilityData = _copy("haymaker", 2)
	var sweep: AbilityData = _copy("sweep", 2)
	var breaker: AbilityData = _copy("guard_break", 1)
	var cover: AbilityData = _copy("cover", 1)
	var jab: AbilityData = load(DEV + "jab.tres")
	var stun: AbilityData = load(DEV + "stun.tres")
	var haste: AbilityData = load(DEV + "haste.tres")
	var weaken: AbilityData = load(DEV + "weaken.tres")
	var bleed: AbilityData = load(DEV + "bleed.tres")
	var heal: AbilityData = load(DEV + "heal.tres")
	var delay: AbilityData = load(DEV + "delay.tres")
	var flash: AbilityData = load(DEV + "flash.tres")
	var punk: CharacterData = _enemy("ai_street_punk", "Street punk (I)", 1, &"street_punk",
			[&"coward"], StatBlock.make(45, 10, 9, 3, 11, 6, 6), [jab], 0.3)
	var thug: CharacterData = _enemy("ai_thug", "Thug (II)", 2, &"thug",
			[&"hired"], StatBlock.make(70, 24, 11, 5, 9, 8, 5), [jab, haymaker])
	var enforcer: CharacterData = _enemy("ai_enforcer", "Enforcer (III)", 3, &"enforcer",
			[&"loyal"], StatBlock.make(90, 30, 11, 7, 9, 9, 6), [jab, cover, stun, breaker])
	var lieutenant: CharacterData = _enemy("ai_lieutenant", "Lieutenant (IV)", 4, &"lieutenant",
			[&"leader", &"loyal"], StatBlock.make(110, 40, 12, 6, 10, 10, 7), [haste, weaken, bleed, sweep, heal])
	var pro: CharacterData = _enemy("ai_professional", "Professional (V)", 5, &"professional",
			[&"professional"], StatBlock.make(120, 40, 13, 7, 12, 12, 8), [jab, breaker, sweep, delay, flash])
	var boss: CharacterData = _enemy("ai_mastermind", "Mastermind (VI)", 6, &"mastermind",
			[&"never_surrenders", &"leader"], StatBlock.make(200, 60, 14, 8, 12, 14, 8), [haymaker, sweep, delay, weaken, stun])
	boss.ignores_morale = true
	boss.is_boss = true
	_save(boss, ENEMIES + "ai_mastermind.tres")
	_encounter(1, [punk, punk, punk])
	_encounter(2, [thug, thug, punk])
	_encounter(3, [enforcer, punk, punk])
	_encounter(4, [lieutenant, thug, thug])
	_encounter(5, [pro, enforcer])
	_encounter(6, [boss, pro])
	print("ai data written")
	quit()


func _copy(id_: String, cooldown: int) -> AbilityData:
	var move: AbilityData = (load(DEV + id_ + ".tres") as AbilityData).duplicate() as AbilityData
	move.id = StringName("ai_" + id_)
	move.cooldown_turns = cooldown
	_save(move, MOVES + "ai_" + id_ + ".tres")
	return move


func _enemy(id_: String, title: String, tier: int, job: StringName, traits: Array[StringName],
		stats: StatBlock, moves: Array[AbilityData], special_chance: float = 0.0) -> CharacterData:
	var data := CharacterData.new()
	data.id = StringName(id_)
	if STREET_ART.has(id_):
		data.battle_frames = load("res://assets/combat/enemies/street/%s.tres" % STREET_ART[id_])
		data.battle_sprite_height = 64
	data.display_name = title
	data.base_stats = stats
	data.intelligence_tier = tier
	data.archetype = job
	data.traits = traits
	data.skills = moves
	data.special = moves[0]
	data.special_chance = special_chance
	_save(data, ENEMIES + id_ + ".tres")
	return data


func _encounter(tier: int, foes: Array[CharacterData]) -> void:
	var fight := EncounterData.new()
	fight.id = StringName("ai_tier_%d" % tier)
	fight.enemies = foes
	_save(fight, ENCOUNTERS + "ai_tier_%d.tres" % tier)


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("can't save %s: %s" % [path, error_string(err)])
	resource.take_over_path(path)
