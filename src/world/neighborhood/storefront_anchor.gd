class_name StorefrontAnchor
extends Interactable
## A reserved doorway: it names itself on the prompt and, until its interior
## exists, says it is closed (the same line as a locked [Door]).

## What it says instead of the closed line, for a spot that is not a door.
@export var line: String = ""


## A live service can take over a reserved entrance without two prompts.
var service: Callable


func _ready() -> void:
	interacted.connect(_use)


func _use(by: Node2D) -> void:
	if service.is_valid():
		service.call(by)
	else:
		_say()


func _say() -> void:
	var level: Level = get_tree().current_scene as Level
	if level != null and level.dialogue_box != null and not level.dialogue_box.is_open():
		level.dialogue_box.play(DialogueScript.parse("== start\n%s\n" % (Door.CLOSED_LINE if line == "" else line)))
