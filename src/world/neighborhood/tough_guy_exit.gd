class_name ToughGuyExit
extends Node
## A driveway man's part in Substory #01 (Scene 3), as a child of his [Npc].
## He waits there at quest stage 2. Once the post-fight exchange has played he
## turns, runs [member route] out of the map and is gone for good. It owns his
## visibility (in place of a [FlagGate]). Nobody is locked or blocked while he
## runs: he has no collision and no talk area, and leaving the map mid-run
## finds him already gone on return.

const QUEST: StringName = &"substory_01_pinche_gato"
## Set by pinche_gato_after_fight.txt as the exchange ends.
const SEEN: StringName = &"pg_after_fight_seen"
const FIGHT: String = "res://data/encounters/pinche_gato_tough_guys.tres"
const SPEED: float = 190.0

## Where he runs, in level coordinates. The last point is off the map.
@export var route: PackedVector2Array
@export var dialogue_box: DialogueBox

var running: bool = false
## Waiting for the open dialogue box to close.
var _leaving: bool = false


func _ready() -> void:
	_restore.call_deferred()
	GameState.flag_changed.connect(_on_flag_changed)
	if dialogue_box != null:
		dialogue_box.closed.connect(_on_box_closed)


func should_wait() -> bool:
	return Quests.stage(QUEST) == 2 and not GameState.is_flag_set(SEEN)


func _restore() -> void:
	_npc().set_present(should_wait())
	# Won, but the exchange never played (the game closed first): the level
	# plays it now, so the story can't stick at stage 2.
	var fight: EncounterData = load(FIGHT)
	if should_wait() and GameState.is_flag_set(fight.get_won_flag()) and GameState.after_fight_dialogue.is_empty():
		GameState.after_fight_dialogue = fight.after_dialogue


func _on_flag_changed(flag: StringName, _value: Variant) -> void:
	if flag == SEEN and GameState.is_flag_set(SEEN) and _npc().visible and not running:
		_leaving = true
		if dialogue_box == null or not dialogue_box.is_open():
			_run.call_deferred()
	elif flag == Quests.stage_flag(QUEST) and not _leaving and not running:
		_npc().set_present(should_wait())


func _on_box_closed() -> void:
	if _leaving:
		_run()


func _run() -> void:
	if not _leaving:
		return
	_leaving = false
	running = true
	var npc: Npc = _npc()
	npc.collision_layer = 0
	(npc.get_node(^"%Interactable") as Interactable).enabled = false
	for point: Vector2 in route:
		await npc.walk_to(point, SPEED)
	running = false
	npc.set_present(false)


func _npc() -> Npc:
	return get_parent() as Npc
