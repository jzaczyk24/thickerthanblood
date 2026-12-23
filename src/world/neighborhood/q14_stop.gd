class_name Q14Stop
extends Node2D
## The Q14 at the 150th Street stop (docs/QUEENS_DEEP_CUTS.md, Whitestone).
## An ambient regular, not a side quest: no marker, no log entry. The first
## time, the older woman asks how long Sergio's been waiting; every visit
## after that brings another complaint about the bus to Flushing. After a
## few separate visits she pulls up in her car instead and offers him a
## lift (the doc says "one Saturday"; the game has no calendar yet, so the
## visit count stands in for it).

const MET: StringName = &"amb_q14_met"
const VISITS: StringName = &"amb_q14_visits"
const LIFT_READY: StringName = &"amb_q14_lift_ready"
const LIFT_DONE: StringName = &"amb_q14_lift_done"


func _ready() -> void:
	# Built as its own scene: borrow the level's dialogue box.
	var level: Node = get_tree().current_scene if is_inside_tree() else null
	var box: DialogueBox = level.get_node_or_null(^"%DialogueBox") as DialogueBox if level != null else null
	if box != null:
		for child: Node in get_children():
			if child is Npc and (child as Npc).dialogue_box == null:
				(child as Npc).dialogue_box = box
	# Continue and the end of a fight are not another visit. (This readies
	# before the level, so the return point is still unspent.)
	if not (level is Level and (level as Level).is_resuming()):
		arrive()


## One visit to the stop's street. Counts visits after the first meeting.
func arrive() -> void:
	if not GameState.is_flag_set(MET) or GameState.is_flag_set(LIFT_DONE):
		return
	var visits: int = int(GameState.get_flag(VISITS, 0)) + 1
	GameState.set_flag(VISITS, visits)
	if visits >= WorldEvents.Q14_VISITS_BEFORE_LIFT:
		GameState.set_flag(LIFT_READY, true)
