class_name GantryFinale
extends Control
## Gantry Plaza State Park, the final battle (ADR 0021; docs/STORY_BIBLE.md
## "Finale"): Across the River through the settlement Volkov came to make,
## then the fight in three movements, then Sergio's moment. Leaves Volkov's
## fate open.
##
## Staged on James's plates (GP01): the establishing shot, the settlement with
## Sergio's side on the left and Volkov on the right, the aftermath with
## whoever landed the last hit, and His Father's Son. [GantryStage] holds the
## storyboard.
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
## Longest a wordless shot is held before moving on; a press moves on sooner.
var hold_seconds: float = 6.0
## Who landed the last hit, a party member id; &"" until somebody has.
var finisher: StringName = &""
var stage: GantryStage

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
	stage = GantryStage.new()
	stage.visible = false
	add_child(stage)
	if preset == null:
		return_scene = GantryParkPlan.scene_of(&"arena")
	dialogue_box = DIALOGUE_BOX.instantiate() as DialogueBox
	dialogue_box.portraits = PORTRAITS
	add_child(dialogue_box)
	dialogue_box.show_portraits = false
	# The plates put everyone on the boards at the bottom of the frame.
	dialogue_box.set_at_top(true)
	dialogue_box.line_staged.connect(_on_line_staged)
	if skip_dialogue:
		start_fight.call_deferred()
	else:
		_negotiate.call_deferred()


func _negotiate() -> void:
	MusicManager.play(NEGOTIATION_CUE)
	stage.show_plate("across_the_river")
	if not await _hold():
		return
	stage.settlement(dialogue_box.find_portrait("sergio", ""), dialogue_box.find_portrait("volkov", ""))
	dialogue_box.closed.connect(start_fight, CONNECT_ONE_SHOT)
	dialogue_box.play(DialogueScript.load_file(BEFORE))


func _on_line_staged(speaker: String, mood: String) -> void:
	if not stage.visible:
		return
	match speaker.to_lower():
		"sergio":
			stage.set_faces(dialogue_box.find_portrait("sergio", mood), stage.right_face.texture)
		"volkov":
			stage.set_faces(stage.left_face.texture, dialogue_box.find_portrait("volkov", mood))
		"":
			# The one stage direction: he rolls up his sleeves. The art faces
			# right, so it is mirrored to face them.
			stage.pose(&"volkov", &"pose_sleeves", true)


## Holds a shot until a press or [member hold_seconds]. False if the finale
## was closed meanwhile. With no turn delay (tests, sims) it only takes a
## frame.
func _hold() -> bool:
	var left: float = hold_seconds if turn_delay > 0.0 else 0.0
	var guard := PressGuard.new()
	guard.arm(&"interact")
	while true:
		if not is_inside_tree():
			return false
		await get_tree().physics_frame
		left -= get_physics_process_delta_time()
		if left <= 0.0 or guard.take(&"interact"):
			break
	return is_inside_tree()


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
	finisher = &""
	stage.visible = false
	combat.finished.connect(_on_finished)
	combat.boss_hud_ready.connect(func(hud: BossHud) -> void:
		hud.stall_choice.connect(_on_stall_choice)
		combat.battle.action_resolved.connect(_note_last_hit))
	add_child(combat)


## Keeps track of who hurt him last, so the aftermath shows the one who
## actually finished it, counters and lingering damage included.
func _note_last_hit(action: BattleAction) -> void:
	var boss: Combatant = combat.battle.enemies[0]
	for hit: BattleAction.Hit in action.hits:
		var by: Combatant = hit.by if hit.by != null else action.actor
		if hit.target == boss and hit.damage > 0 and combat.battle.party.has(by):
			finisher = by.state.data.id
	if action.actor == boss and action.tick_damage > 0 and boss.state.health <= 0:
		for effect: StatusEffect in boss.statuses:
			if effect.source != null and combat.battle.party.has(effect.source):
				finisher = effect.source.state.data.id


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
		stage.aftermath(finisher, dialogue_box.find_portrait("sergio", ""))
		dialogue_box.closed.connect(_last_shot, CONNECT_ONE_SHOT)
		dialogue_box.play(DialogueScript.load_file(AFTER))
		return
	MusicManager.cancel_transition()
	MusicManager.clear_section_loop()
	MusicManager.cancel_jump()
	_finish(&"lost")


## His Father's Son: the two brothers at the water.
func _last_shot() -> void:
	stage.last_shot()
	if await _hold():
		_finish(&"won")


func _finish(result: StringName) -> void:
	_result = result
	done.emit(result)
	if done.get_connections().is_empty() and is_inside_tree():
		if result == &"lost":
			MusicManager.play_game_over()
			get_tree().change_scene_to_file.call_deferred(GameState.GAME_OVER_SCENE)
		elif return_scene != "":
			if preset == null:
				_come_back(result)
			get_tree().change_scene_to_file.call_deferred(return_scene)


## The story's finale returns to the transfer bridge; winning is remembered.
func _come_back(result: StringName) -> void:
	if result == &"won":
		GameState.set_flag(GantryGate.WON_FLAG)
		GameState.set_location(return_scene, GantryGate.AFTER_SPAWN)
	else:
		GameState.set_location(return_scene, &"entrance")
	GameState.has_return_point = false


func _keep_report() -> void:
	if combat != null and combat.boss_hud != null:
		report = combat.boss_hud.kit.report()


func get_result() -> StringName:
	return _result
