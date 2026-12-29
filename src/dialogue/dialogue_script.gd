class_name DialogueScript
extends RefCounted
## A parsed dialogue script: James's plain-text format (docs/DIALOGUE_FORMAT.md)
## turned into steps the [DialogueRunner] plays.
##
## Scripts are .txt files under res://data/dialogue/. Parsing never throws:
## problems go into [member errors] with file and line number, so a typo is
## easy to find.

## Step kinds.
enum Kind { LINE, CHOICES, SET, CLEAR, EVENT, GOTO }

## Jump target that ends the conversation.
const END: StringName = &"END"
## The section a conversation starts in unless told otherwise.
const START: StringName = &"start"

## Section name -> Array of step Dictionaries. Every step has "kind", "line"
## (source line number) and "condition" (see [method _parse_condition]).
var sections: Dictionary[StringName, Array] = {}
var errors: PackedStringArray = []
var source: String = ""
## Set when [member source] is a Dialogic timeline (.dtl) instead of a script
## in James's format: the [DialogueBox] hands it to Dialogic.
var timeline_path: String = ""


## Reads and parses a script file. Check [member errors] afterwards.
static func load_file(path: String) -> DialogueScript:
	if path.get_extension() == "dtl":
		return _load_timeline(path)
	if not FileAccess.file_exists(path):
		var missing := DialogueScript.new()
		missing.source = path
		missing.errors.append("%s: file not found" % path)
		return missing
	return parse(FileAccess.get_file_as_string(path), path)


static func _load_timeline(path: String) -> DialogueScript:
	var script := DialogueScript.new()
	script.source = path
	if ResourceLoader.exists(path):
		script.timeline_path = path
	else:
		script.errors.append("%s: file not found" % path)
	return script


static func parse(text: String, source_name: String = "<text>") -> DialogueScript:
	var script := DialogueScript.new()
	script.source = source_name
	script._parse(text)
	return script


func is_valid() -> bool:
	return errors.is_empty()


## Every flag a condition reads, for checks across all scripts.
func get_flags_read() -> Array[StringName]:
	var found: Array[StringName] = []
	for steps: Array in sections.values():
		for step: Dictionary in steps:
			_collect_condition_flag(step, found)
			if step["kind"] == Kind.CHOICES:
				for option: Dictionary in step["options"]:
					_collect_condition_flag(option, found)
	return found


## Every flag a SET step writes.
func get_flags_set() -> Array[StringName]:
	var found: Array[StringName] = []
	for steps: Array in sections.values():
		for step: Dictionary in steps:
			if step["kind"] == Kind.SET and not found.has(step["flag"]):
				found.append(step["flag"])
	return found


func _collect_condition_flag(item: Dictionary, found: Array[StringName]) -> void:
	var condition: Dictionary = item["condition"]
	if not condition.is_empty() and not found.has(condition["flag"]):
		found.append(condition["flag"])


func _parse(text: String) -> void:
	var current: StringName = &""
	var lines: PackedStringArray = text.replace("\r\n", "\n").split("\n")
	for i: int in lines.size():
		var number: int = i + 1
		var raw: String = lines[i].strip_edges()
		if raw.is_empty() or raw.begins_with("#"):
			continue
		if raw.begins_with("=="):
			current = StringName(raw.trim_prefix("=").trim_prefix("=").lstrip("= ").strip_edges())
			if String(current).is_empty() or " " in String(current):
				_error(number, "section names are one word, like == start")
			elif sections.has(current):
				_error(number, "section '%s' is defined twice" % current)
			else:
				sections[current] = []
			continue
		if current == &"":
			_error(number, "this line is outside any section; start the file with == start")
			continue
		var condition: Dictionary = {}
		if raw.begins_with("[if "):
			var close: int = raw.find("]")
			if close == -1:
				_error(number, "missing ] after [if ...")
				continue
			condition = _parse_condition(raw.substr(4, close - 4).strip_edges(), number)
			raw = raw.substr(close + 1).strip_edges()
		var step: Dictionary = _parse_step(raw, number)
		if step.is_empty():
			continue
		step["line"] = number
		step["condition"] = condition
		_add_step(current, step)
	_check_targets()


func _parse_step(raw: String, number: int) -> Dictionary:
	if raw.begins_with("*"):
		var body: String = raw.substr(1).strip_edges()
		var option_condition: Dictionary = {}
		if body.begins_with("[if "):
			var close: int = body.find("]")
			if close == -1:
				_error(number, "missing ] after [if ...")
				return {}
			option_condition = _parse_condition(body.substr(4, close - 4).strip_edges(), number)
			body = body.substr(close + 1).strip_edges()
		var arrow: int = body.rfind("->")
		if arrow == -1:
			_error(number, "a choice needs a target: * Choice text -> section")
			return {}
		var option_text: String = body.substr(0, arrow).strip_edges()
		var target: StringName = StringName(body.substr(arrow + 2).strip_edges())
		if option_text.is_empty():
			_error(number, "choice text is empty")
			return {}
		return {"kind": Kind.CHOICES, "options": [{"text": option_text, "target": target, "condition": option_condition, "line": number}]}
	if raw.begins_with("->"):
		return {"kind": Kind.GOTO, "target": StringName(raw.substr(2).strip_edges())}
	if raw.begins_with("~"):
		return _parse_command(raw.substr(1).strip_edges(), number)
	var colon: int = raw.find(":")
	if colon > 0:
		return {"kind": Kind.LINE, "speaker": raw.substr(0, colon).strip_edges(), "text": raw.substr(colon + 1).strip_edges()}
	return {"kind": Kind.LINE, "speaker": "", "text": raw}


func _parse_command(command: String, number: int) -> Dictionary:
	var words: PackedStringArray = command.split(" ", false, 1)
	if words.is_empty():
		_error(number, "empty ~ command")
		return {}
	var rest: String = words[1].strip_edges() if words.size() > 1 else ""
	match words[0]:
		"set":
			var parts: PackedStringArray = rest.split("=", true, 1)
			var flag: String = parts[0].strip_edges()
			if flag.is_empty() or " " in flag:
				_error(number, "~ set needs one flag name, like ~ set sub_pizza_met")
				return {}
			var value: Variant = true if parts.size() == 1 else _parse_value(parts[1].strip_edges())
			return {"kind": Kind.SET, "flag": StringName(flag), "value": value}
		"clear":
			if rest.is_empty() or " " in rest:
				_error(number, "~ clear needs one flag name")
				return {}
			return {"kind": Kind.CLEAR, "flag": StringName(rest)}
		"do":
			if rest.is_empty() or " " in rest:
				_error(number, "~ do needs one event name, like ~ do open_shop")
				return {}
			return {"kind": Kind.EVENT, "name": StringName(rest)}
	_error(number, "unknown command '~ %s' (use set, clear or do)" % words[0])
	return {}


## Supports "flag" (is set), "not flag" and "flag = value".
func _parse_condition(text: String, number: int) -> Dictionary:
	var negate: bool = false
	if text.begins_with("not "):
		negate = true
		text = text.substr(4).strip_edges()
	var parts: PackedStringArray = text.split("=", true, 1)
	var flag: String = parts[0].strip_edges()
	if flag.is_empty() or " " in flag:
		_error(number, "a condition is one flag: [if flag], [if not flag] or [if flag = 3]")
		return {}
	var condition: Dictionary = {"flag": StringName(flag), "negate": negate}
	if parts.size() == 2:
		condition["equals"] = _parse_value(parts[1].strip_edges())
	return condition


func _parse_value(text: String) -> Variant:
	if text == "true":
		return true
	if text == "false":
		return false
	if text.is_valid_int():
		return text.to_int()
	return text


func _add_step(section: StringName, step: Dictionary) -> void:
	var steps: Array = sections[section]
	# Consecutive choice lines form one menu.
	if step["kind"] == Kind.CHOICES and not steps.is_empty():
		var last: Dictionary = steps[-1]
		if last["kind"] == Kind.CHOICES and step["condition"].is_empty() and last["condition"].is_empty():
			(last["options"] as Array).append_array(step["options"])
			return
	steps.append(step)


func _check_targets() -> void:
	for section: StringName in sections:
		for step: Dictionary in sections[section]:
			if step["kind"] == Kind.GOTO:
				_check_target(step["target"], step["line"])
			elif step["kind"] == Kind.CHOICES:
				for option: Dictionary in step["options"]:
					_check_target(option["target"], option["line"])


func _check_target(target: StringName, number: int) -> void:
	if target != END and not sections.has(target):
		_error(number, "jumps to section '%s', which doesn't exist" % target)


func _error(number: int, message: String) -> void:
	errors.append("%s:%d: %s" % [source, number, message])
