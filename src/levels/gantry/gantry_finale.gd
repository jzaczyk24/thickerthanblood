class_name GantryFinale
extends Control
## Gantry Plaza State Park, the final battle (ADR 0021; docs/STORY_BIBLE.md
## "Finale"): Across the River through the settlement Volkov came to make,
## then the fight in three movements, then Sergio's moment. Leaves Volkov's
## fate open.
##
## The fight keeps a pre-fight snapshot of the party (HP, SP, rounds, the
## bag): Retry, from the stall report or after a loss, starts the fight
## again from it, and Return to Queens leaves with it restored. The Gantry
## lab runs the same scene with a [GantryPreset] instead of the saved game.

## The finale is over: &"won", &"lost" or &"left" (back to Queens).
signal done(result: StringName)

const COMBAT: PackedScene = preload("res://src/combat/combat_scene.tscn")
const DIALOGUE_BOX: PackedScene = preload("res://src/ui/dialogue_box.tscn")
const BEFORE: String = "res://data/dialogue/gantry_finale.txt"
const AFTER: String = "res://data/dialogue/gantry_after.txt"
const BROTHERS: String = "res://assets/portraits/brothers/128/"
const ALIASES: String = "res://assets/portraits/gantry/aliases/"
const PORTRAITS: Dictionary[String, String] = {
	"sergio": BROTHERS + "adviser_", "alex": BROTHERS + "heir_", "volkov": ALIASES + "volkov_2002_",
}
const NEGOTIATION_CUE: StringName = &"across_the_river"

## Lab or test: fight with this preset instead of the saved game's party.
var preset: GantryPreset
## Lab: the movement to start in (-1: the preset's) and that bar's HP %.
var start_phase: int = -1
var start_health: int = -1
## Skip the pre-fight conversation (Retry, or the lab's phase selector).
var skip_dialogue: bool = false
## Seconds between turns in the fight (tests set 0).
var turn_delay: float = 0.9
## Where Return to Queens goes in the story.
var return_scene: String = GameState.FIRST_LEVEL

var combat: CombatScene
var dialogue_box: DialogueBox
var setup: GantrySetup
var retries: int = 0
var _snapshot: Array[Dictionary] = []
var _bag_snapshot: Dictionary[ItemData, int] = {}
var _result: StringName = &""
## The last fight's playtest record ([method BossKit.report]).
var report: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var back := ColorRect.new()
	back.color = Color(0.07, 0.08, 0.14)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	dialogue_box = DIALOGUE_BOX.instantiate() as DialogueBox
	dialogue_box.portraits = PORTRAITS
	add_child(dialogue_box)
	if skip_dialogue:
		start_fight.call_deferred()
	else:
		_negotiate.call_deferred()


func _negotiate() -> void:
	MusicManager.play(NEGOTIATION_CUE)
	dialogue_box.closed.connect(start_fight, CONNECT_ONE_SHOT)
	dialogue_box.play(DialogueScript.load_file(BEFORE))


## The party for this fight: the preset's, or the saved game's.
func _party() -> Dictionary:
	if preset != null:
		setup = GantrySetup.build(preset, start_phase, start_health)
		return {"members": setup.members, "bag": setup.bag, "progression": setup.progression,
				"volkov": setup.volkov, "seed": preset.seed + retries}
	var members: Array[CharacterState] = GameState.party.members.duplicate()
	if members.is_empty():
		members.append(GameState.player)
	return {"members": members, "bag": GameState.inventory, "progression": GameState.progression,
			"volkov": GantrySetup.volkov_for(), "seed": -1}


## Starts (or restarts) the fight.
func start_fight() -> void:
	if combat != null:
		combat.queue_free()
		combat = null
	var party: Dictionary = _party()
	var members: Array[CharacterState] = []
	members.assign(party["members"])
	if _snapshot.is_empty():
		_take_snapshot(members, party["bag"] as Inventory)
	var rng := RandomNumberGenerator.new()
	if int(party["seed"]) >= 0:
		rng.seed = int(party["seed"])
	else:
		rng.randomize()
	combat = COMBAT.instantiate() as CombatScene
	combat.turn_delay = turn_delay
	combat.backdrop = (load(GantrySetup.ENCOUNTER) as EncounterData).backdrop
	combat.setup([party["volkov"]] as Array[CharacterData], members[0], party["bag"] as Inventory, rng)
	var allies: Array[CharacterState] = []
	allies.assign(members.slice(1))
	combat.setup_party(allies, false, false)
	combat.progression = party["progression"] as Progression
	combat.finished.connect(_on_finished)
	combat.boss_hud_ready.connect(func(hud: BossHud) -> void: hud.stall_choice.connect(_on_stall_choice))
	add_child(combat)


func _take_snapshot(members: Array[CharacterState], bag: Inventory) -> void:
	_snapshot.clear()
	for state: CharacterState in members:
		_snapshot.append({"state": state, "health": state.health, "stamina": state.stamina,
				"rounds": state.loaded_rounds, "taser": state.taser_cartridges})
	_bag_snapshot.clear()
	for item: ItemData in bag.get_items():
		_bag_snapshot[item] = bag.get_count(item)


## Puts the party back as it was before the fight (the pre-fight save).
func restore_snapshot(bag: Inventory) -> void:
	for saved: Dictionary in _snapshot:
		var state: CharacterState = saved["state"]
		state.health = int(saved["health"])
		state.stamina = int(saved["stamina"])
		state.loaded_rounds = int(saved["rounds"])
		state.taser_cartridges = int(saved["taser"])
	if bag != null:
		bag.clear()
		for item: ItemData in _bag_snapshot:
			bag.add(item, _bag_snapshot[item])


func _on_stall_choice(choice: StringName) -> void:
	match choice:
		&"retry":
			retry()
		&"leave":
			leave()


## Starts the fight again from the pre-fight state (no conversation).
func retry() -> void:
	MusicManager.cancel_transition()
	MusicManager.clear_section_loop()
	MusicManager.cancel_jump()
	retries += 1
	if preset == null:
		restore_snapshot(GameState.inventory)
	start_fight()


## Back to Queens with the pre-fight state.
func leave() -> void:
	_keep_report()
	MusicManager.cancel_transition()
	MusicManager.clear_section_loop()
	MusicManager.cancel_jump()
	MusicManager.stop(0.5)
	if preset == null:
		restore_snapshot(GameState.inventory)
	_finish(&"left")


func _on_finished(outcome: Battle.Outcome) -> void:
	_keep_report()
	if outcome == Battle.Outcome.VICTORY:
		combat.queue_free()
		combat = null
		dialogue_box.closed.connect(func() -> void: _finish(&"won"), CONNECT_ONE_SHOT)
		dialogue_box.play(DialogueScript.load_file(AFTER))
		return
	MusicManager.cancel_transition()
	MusicManager.clear_section_loop()
	MusicManager.cancel_jump()
	_finish(&"lost")


func _finish(result: StringName) -> void:
	_result = result
	done.emit(result)
	if done.get_connections().is_empty() and is_inside_tree():
		if result == &"lost":
			MusicManager.play_game_over()
			get_tree().change_scene_to_file.call_deferred(GameState.GAME_OVER_SCENE)
		elif return_scene != "":
			get_tree().change_scene_to_file.call_deferred(return_scene)


func _keep_report() -> void:
	if combat != null and combat.boss_hud != null:
		report = combat.boss_hud.kit.report()


func get_result() -> StringName:
	return _result
