class_name DialogueRunner
extends RefCounted
## Plays a [DialogueScript] one step at a time, with no UI. A dialogue box
## (task 8) listens to the signals and calls [method advance] and
## [method choose]. Flags are read from and written to a [GameStateNode].

signal line_shown(speaker: String, text: String)
signal choices_shown(options: PackedStringArray)
## A "~ do name" step: the game decides what it means (open a shop, ...).
signal event_raised(event_name: StringName)
signal finished

var dialogue: DialogueScript
var state: GameStateNode

var _section: StringName = &""
var _index: int = 0
var _running: bool = false
var _open_options: Array[Dictionary] = []
var _held: bool = false


func _init(dialogue_script: DialogueScript, game_state: GameStateNode) -> void:
	dialogue = dialogue_script
	state = game_state


func is_running() -> bool:
	return _running


func is_waiting_for_choice() -> bool:
	return not _open_options.is_empty()


## Starts at [param section] and shows the first line or menu.
func start(section: StringName = DialogueScript.START) -> void:
	assert(dialogue.is_valid(), "dialogue has errors: %s" % "\n".join(dialogue.errors))
	_running = true
	_open_options.clear()
	if not dialogue.sections.has(section):
		push_error("%s has no section '%s'" % [dialogue.source, section])
		_finish()
		return
	_jump(section)
	advance()


## Called by a handler of [signal event_raised] to stop the runner before its
## next step (a title card, a pause): nothing more is shown until
## [method release]. Only meaningful while an event is being raised.
func hold() -> void:
	_held = true


## Lets a held runner carry on with the next step.
func release() -> void:
	if _held:
		_held = false
		advance()


func is_held() -> bool:
	return _held


## Moves past the current line. Does nothing while a menu is open or held.
func advance() -> void:
	if not _running or is_waiting_for_choice() or _held:
		return
	while _running:
		var steps: Array = dialogue.sections[_section]
		if _index >= steps.size():
			_finish()
			return
		var step: Dictionary = steps[_index]
		_index += 1
		if not _passes(step["condition"]):
			continue
		match step["kind"]:
			DialogueScript.Kind.LINE:
				line_shown.emit(step["speaker"], step["text"])
				return
			DialogueScript.Kind.CHOICES:
				for option: Dictionary in step["options"]:
					if _passes(option["condition"]):
						_open_options.append(option)
				if _open_options.is_empty():
					continue
				var texts := PackedStringArray()
				for option: Dictionary in _open_options:
					texts.append(option["text"])
				choices_shown.emit(texts)
				return
			DialogueScript.Kind.SET:
				state.set_flag(step["flag"], step["value"])
			DialogueScript.Kind.CLEAR:
				state.clear_flag(step["flag"])
			DialogueScript.Kind.EVENT:
				event_raised.emit(step["name"])
				if _held:
					return
			DialogueScript.Kind.GOTO:
				_jump(step["target"])


## Picks option [param index] of the open menu (0 = first shown).
func choose(index: int) -> void:
	if index < 0 or index >= _open_options.size():
		return
	var target: StringName = _open_options[index]["target"]
	_open_options.clear()
	_jump(target)
	advance()


func _jump(target: StringName) -> void:
	if target == DialogueScript.END:
		_section = &""
		_finish()
		return
	_section = target
	_index = 0


func _finish() -> void:
	if not _running:
		return
	_running = false
	_open_options.clear()
	finished.emit()


func _passes(condition: Dictionary) -> bool:
	if condition.is_empty():
		return true
	var result: bool
	if condition.has("party"):
		result = state.travel.is_leader(condition["who"]) if condition["party"] == "leading" \
				else state.travel.is_present(condition["who"])
		return not result if condition["negate"] else result
	var value: Variant = state.get_flag(condition["flag"])
	if condition.has("equals"):
		var expected: Variant = condition["equals"]
		# An unset flag (false) never equals a number or text, and comparing
		# them would be an error.
		var numbers: bool = (value is int or value is float) and (expected is int or expected is float)
		result = value == expected if numbers or typeof(value) == typeof(expected) else false
	else:
		result = FlagGate.truthy(value)
	return not result if condition["negate"] else result
