class_name DialogueBox
extends CanvasLayer
## On-screen dialogue: speaker, text revealed letter by letter, and choice
## menus. Plays a [DialogueScript] through a [DialogueRunner] and locks the
## player's controls while open.
##
## Interact reveals the rest of a line, then advances. In a menu, move up and
## down to pick, interact to confirm. "~ do" events are passed on through
## [signal event_raised] for whoever opened the box (a shop, a fight...).

signal event_raised(event_name: StringName)
signal closed

const CURSOR: String = "> "

## Locked while the box is open. Optional, so the box also works on its own.
@export var player: Player
## Letters revealed per second. 0 shows each line at once.
@export var reveal_speed: float = 60.0

var _runner: DialogueRunner
var _options: PackedStringArray = []
var _selected: int = 0
var _revealed: float = 0.0
## True until interact has been let go after opening or confirming, so one
## press is never read twice.
var _needs_release: bool = false

@onready var _speaker: Label = %Speaker
@onready var _text: Label = %Text
@onready var _choices: VBoxContainer = %Choices


func _ready() -> void:
	visible = false


func is_open() -> bool:
	return _runner != null and _runner.is_running()


## Opens the box and plays [param dialogue] from [param section].
func play(dialogue: DialogueScript, section: StringName = DialogueScript.START) -> void:
	if is_open():
		return
	if not dialogue.is_valid():
		push_error("\n".join(dialogue.errors))
		return
	_runner = DialogueRunner.new(dialogue, GameState)
	_runner.line_shown.connect(_on_line)
	_runner.choices_shown.connect(_on_choices)
	_runner.event_raised.connect(func(event_name: StringName) -> void: event_raised.emit(event_name))
	_runner.finished.connect(_on_finished)
	# The press that opened the box may already be let go but still count as
	# "just pressed" for the rest of this physics frame.
	_needs_release = Input.is_action_pressed(&"interact") or Input.is_action_just_pressed(&"interact")
	if is_instance_valid(player):
		player.controls_enabled = false
	visible = true
	_runner.start(section)


func is_revealing() -> bool:
	return _text.visible_ratio < 1.0


func is_choosing() -> bool:
	return not _options.is_empty()


func get_selected() -> int:
	return _selected


func _physics_process(_delta: float) -> void:
	if not is_open():
		return
	# A press only counts once the previous one was let go, checked before
	# clearing so a quick tap that opened the box can't also advance it.
	var confirm: bool = not _needs_release and Input.is_action_just_pressed(&"interact")
	if _needs_release and not Input.is_action_pressed(&"interact"):
		_needs_release = false
	if is_choosing():
		if Input.is_action_just_pressed(&"move_down"):
			_select(_selected + 1)
		elif Input.is_action_just_pressed(&"move_up"):
			_select(_selected - 1)
	if confirm:
		_needs_release = true
		_confirm()


func _process(delta: float) -> void:
	if visible and is_revealing():
		if reveal_speed <= 0.0:
			_text.visible_ratio = 1.0
			return
		_revealed += reveal_speed * delta
		_text.visible_characters = int(_revealed)


func _confirm() -> void:
	if is_revealing():
		_text.visible_ratio = 1.0
	elif is_choosing():
		var choice: int = _selected
		_clear_choices()
		_runner.choose(choice)
	else:
		_runner.advance()


func _on_line(speaker: String, text: String) -> void:
	_clear_choices()
	_speaker.text = speaker
	_speaker.visible = not speaker.is_empty()
	_text.text = text
	_revealed = 0.0
	_text.visible_characters = 0 if reveal_speed > 0.0 else -1


func _on_choices(options: PackedStringArray) -> void:
	_text.visible_ratio = 1.0
	_options = options
	for option: String in options:
		var label := Label.new()
		label.add_theme_font_size_override(&"font_size", 12)
		_choices.add_child(label)
	_select(0)


func _select(index: int) -> void:
	_selected = wrapi(index, 0, _options.size())
	for i: int in _choices.get_child_count():
		var label: Label = _choices.get_child(i)
		label.text = (CURSOR if i == _selected else "  ") + _options[i]


func _clear_choices() -> void:
	_options = PackedStringArray()
	_selected = 0
	for child: Node in _choices.get_children():
		child.queue_free()


func _on_finished() -> void:
	_clear_choices()
	visible = false
	closed.emit()
	# Give controls back a tick later, so the interact press that closed the
	# box doesn't also start a new conversation.
	await get_tree().physics_frame
	if is_instance_valid(player) and not is_open():
		player.controls_enabled = true
