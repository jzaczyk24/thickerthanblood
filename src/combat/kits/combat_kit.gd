class_name CombatKit
extends RefCounted
## One fighter's kit during one fight: the meter and every hook [Battle]
## calls. The base class does nothing, so a fighter without a kit and a kit
## that ignores a hook behave the same. See ADR 0012.
##
## Order within an action (docs/COMBAT_DESIGN.md, "Turn order"): protection,
## hit or dodge, damage, fatal protection ([method fatal_guard]), then the
## end of the actor's turn, meters ([method on_action], once per action) and
## medical reactions ([method react], once per action).

var battle: Battle
var owner: Combatant
var data: KitData


func setup(fight: Battle, fighter: Combatant, kit_data: KitData) -> void:
	battle = fight
	owner = fighter
	data = kit_data


## The fight is starting (everyone is in the queue).
func on_battle_start() -> void:
	pass


## The owner's turn is starting.
func on_turn_start() -> void:
	pass


## The owner started charging [param _ability] (ADR 0037): cut-ins to play
## now rather than when it goes off.
func on_charge(_ability: AbilityData) -> Array[Dictionary]:
	return []


## An enemy kit that decides its owner's turns itself (a boss's movements,
## ADR 0021). Null leaves the choice to [EnemyMind].
func take_turn() -> BattleAction:
	return null


## True if this kit's ordinary work already denies [param action] (Crack
## Shot) disabling [param item], worn by [param on]. Not a save: the kit's
## usual skills got there first (Tina's preventive care, James 2026-12-20).
func denies_gear_disable(_on: Combatant, _item: EquipmentData, _action: BattleAction) -> bool:
	return false


## The owner's choice to draw a holstered handgun this turn (ADR 0022), for
## kits that take their own turns: call it where the character would think
## about the gun. Null: it keeps fighting.
func consider_draw() -> BattleAction:
	return battle.firearms.decide_to_draw(owner)


## The owner just hit 0 HP in [param _action]. True keeps them in the fight
## (a boss moving on to its next health bar): Battle then skips the knockout.
func hold_knockout(_action: BattleAction) -> bool:
	return false


## What the owner is going to do, when the kit shows it ("" for Battle's own
## intent text).
func intent_text() -> String:
	return ""


## Percent change to a [StatBlock] field.
func stat_percent(_field: StringName) -> int:
	return 0


## Percentage points of &"crit", &"evasion" or &"counter".
func points(_kind: StringName) -> int:
	return 0


## Percent change to damage the owner deals with [param ability] (null for
## a basic attack); [param single] is false for area moves.
func damage_percent(_ability: AbilityData, _single: bool) -> int:
	return 0


## Percent change to damage the owner deals to [param on] ([param opts] as
## [method Battle._strike] got them: "single", "counter").
func strike_percent(_on: Combatant, _ability: AbilityData, _opts: Dictionary) -> int:
	return 0


## The owner's hit on [param on] is a guaranteed critical (The Kid's fourth).
func forces_crit(_on: Combatant, _ability: AbilityData) -> bool:
	return false


## The owner's attacks never miss (La Chancla).
func never_misses(_ability: AbilityData) -> bool:
	return false


## Extra critical damage, in percent of the damage (Claw Hammer).
func crit_damage_percent() -> int:
	return 0


## After the owner's hit landed on [param on], still standing: on-hit
## weapon effects (disarm, bleed, guard damage, splash).
func after_hit(_on: Combatant, _ability: AbilityData, _hit: BattleAction.Hit) -> void:
	pass


## A line added to the preview of [param ability] (what Put It on My Tab
## costs in Heat bonuses).
## A persistent story flag (GameState), looked up at run time so kits
## compile in tools that run before autoloads exist. False without one.
func story_flag(flag: StringName) -> bool:
	var state: Node = _game_state()
	return state != null and bool(state.call(&"is_flag_set", flag))


func set_story_flag(flag: StringName) -> void:
	var state: Node = _game_state()
	if state != null:
		state.call(&"set_flag", flag, true)


static func _game_state() -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null(^"GameState") if tree != null else null


## A line for the victory message, or "" (His Father's Hands).
func victory_note() -> String:
	return ""


func skill_note(_ability: AbilityData) -> String:
	return ""


## Extra power on the owner's basic attack, in percent of a basic attack.
func basic_attack_bonus() -> int:
	return 0


## Cosmetic hits on the owner's basic attack.
func basic_attack_hits() -> int:
	return 1


## Points added to the owner's stagger chances; basic attacks get this as
## their stagger chance.
func stagger_bonus() -> int:
	return 0


## Points added to the owner's status chances.
func status_bonus() -> int:
	return 0


## Percent more HP and SP from items the owner uses.
func item_bonus_percent() -> int:
	return 0


## Percent of each skill's SP cost the owner pays.
func cost_percent(_ability: AbilityData) -> int:
	return 100


## Work added after each of the owner's actions (longer recovery).
func recovery_extra() -> float:
	return 0.0


## Extra recovering work after [param _action] (ADR 0037), on top of the
## move's own: the user stays open with an empty gauge.
func recovering_extra(_action: BattleAction) -> float:
	return 0.0


## Percent added to (or taken off) the charge work of [param _ability]
## (ADR 0037).
func charge_percent(_ability: AbilityData) -> int:
	return 0


## Percent added to this fighter's ATB fill rate (ADR 0037): Running on
## Fumes. Applied after SPD.
func atb_rate_percent() -> int:
	return 0


## How strongly enemies prefer the owner as a target (1 is normal).
func threat() -> int:
	return 1


## The owner takes interceptions with Guard applied.
func guards_interceptions() -> bool:
	return false


## The owner's knockouts are nonlethal (Do No Harm).
func is_nonlethal() -> bool:
	return false


## Why the owner can't use [param ability] now ("" if it can), for rules
## only the kit knows (nothing to run back, no Heat to cash out).
func why_not(_ability: AbilityData) -> String:
	return ""


## The move [param ability] actually becomes when used (Run It Back's
## repeat, Final Sale's cash-out).
func resolve_skill(ability: AbilityData) -> AbilityData:
	return ability


## Chance, 0-100, that Double or Nothing pays off.
func double_chance() -> int:
	return 50


## Fatal protection: [param damage] is about to knock out
## [member BattleAction.Hit.target]. Return less to leave them standing.
func fatal_guard(_hit: BattleAction.Hit, damage: int) -> int:
	return damage


## Meters, once per resolved action (anyone's).
func on_action(_action: BattleAction) -> void:
	pass


## Reactions, once per resolved action, after every kit's meters.
func react(_action: BattleAction) -> void:
	pass


## The Signature menu, for the owner's turn.
func get_signature() -> Array[KitOption]:
	return []


## Chooses Signature row [param index] (validated by Battle). Returns the
## action, kind FREE when the turn goes on.
func use_signature(_index: int, _target: Combatant) -> BattleAction:
	return null


## Short meter readout for the party panel.
func meter_text() -> String:
	return ""


## Longer readout for inspection and the lab.
func describe() -> String:
	return meter_text()


func ultimate_ready() -> bool:
	return false


## Why the ultimate isn't available ("" when it is): the missing condition.
func why_no_ultimate() -> String:
	return "No ultimate."


## How the ultimate is aimed ([enum AbilityData.Target]), or -1 for none.
func ultimate_target() -> int:
	return -1


## Runs the ultimate (Battle has checked it's ready and the target).
## Empties the ultimate meter (Thicker Than Blood spends all four).
func empty_meter() -> void:
	pass


func run_ultimate(_target: Combatant) -> BattleAction:
	return null


## Helper for subclasses: a cut-in entry.
static func cut_in(speaker: String, portrait: Texture2D, text: String) -> Dictionary:
	return {"speaker": speaker, "portrait": portrait, "text": text}
