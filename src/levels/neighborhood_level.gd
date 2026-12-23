class_name NeighborhoodLevel
extends Level
## A street or room in a neighborhood (Whitestone first). Clears the
## once-per-visit flags on arrival, so the barber tells one chapter a visit
## and every teacher gives one lesson a visit ([code]lesson_today_<tree>[/code]).
## After an optional challenge fight, plays its result here ([Challenges]).

@export var visit_flags: Array[StringName] = []


func _ready() -> void:
	# Coming back to where you stood (Continue, the end of a fight) is the
	# same visit: the once-a-visit flags stay. Read before super() spends it.
	if not (GameState.has_return_point and GameState.level_path == scene_file_path):
		_start_visit()
	super()
	var lines: PackedStringArray = Challenges.take_pending()
	if not lines.is_empty():
		_play_result.call_deferred(lines)


func _start_visit() -> void:
	for flag: StringName in visit_flags:
		GameState.clear_flag(flag)
	for tree: TrainingData in Progression.get_training():
		GameState.clear_flag(WorldEvents.lesson_today_flag(tree.id))


func _play_result(lines: PackedStringArray) -> void:
	if dialogue_box == null or dialogue_box.is_open():
		return
	var body := PackedStringArray()
	for line: String in lines:
		# Win lines are script (SPEAKER: line); the notes are narration.
		body.append(line if _is_script_line(line) else line.replace(":", " ·"))
	dialogue_box.play(DialogueScript.parse("== start\n" + "\n".join(body) + "\n"))


static func _is_script_line(line: String) -> bool:
	var colon: int = line.find(":")
	return colon > 0 and line.substr(0, colon) == line.substr(0, colon).to_upper() \
			and not line.substr(0, colon).contains(" ·")
