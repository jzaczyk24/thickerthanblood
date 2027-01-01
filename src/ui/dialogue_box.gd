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
## A [code]~ do sfx_<id>[/code] line was reached, after the sound started.
signal sound_raised(id: StringName)
signal closed
## A line is on screen: who says it and with what mood, for a scene that
## draws its own portraits ([GantryFinale]).
signal line_staged(speaker: String, mood: String)

const CURSOR: String = "> "
## Events the box handles itself, for any conversation: [code]~ do
## title_card_<id>[/code] shows that [TitleCard] and holds the talk until it
## is gone; [code]~ do sfx_<name>[/code] plays that sound cue.
const TITLE_CARD_EVENT: String = "title_card_"
const SFX_EVENT: String = "sfx_"

## Locked while the box is open. Optional, so the box also works on its own.
@export var player: Player
## Letters revealed per second. 0 shows each line at once.
@export var reveal_speed: float = 60.0
## Speaker (lower case, as written in the script) to the start of their
## portrait files, such as [code]"dad": "res://assets/portraits/prologue/128/dad_1990_"[/code].
## A line written [code]Dad (tease): ...[/code] shows that prefix plus
## [code]tease.png[/code]; with no mood, [code]neutral.png[/code]. Speakers
## not listed get no portrait. Set by the scene (story scenes pick the year).
@export var portraits: Dictionary[String, String] = {}
## Off where the scene stages the faces itself.
var show_portraits: bool = true

var _runner: DialogueRunner
## The faces this one conversation brings ([DialoguePortraits]), over
## [member portraits].
var _cast: Dictionary[String, String] = {}
var _options: PackedStringArray = []
var _selected: int = 0
var _revealed: float = 0.0
## One press is never read twice: not the one that opened the box, and not
## by the next menu after it closes.
var _guard := PressGuard.new()

@onready var _speaker: Label = %Speaker
@onready var _text: Label = %Text
@onready var _choices: VBoxContainer = %Choices
@onready var _portrait: TextureRect = %Portrait

## Portrait ids that face left in their art, from the prologue's index.json:
## flipped so every speaker faces the text.
static var _left_facing: Dictionary[String, bool] = {}


func _ready() -> void:
	visible = false


## Puts the box along the top of the screen instead of the bottom, for a
## scene played low in the room that it would otherwise cover.
func set_at_top(value: bool) -> void:
	var panel: Control = $Panel
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if value else Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 16.0
	panel.offset_right = -16.0
	panel.offset_top = 12.0 if value else -112.0
	panel.offset_bottom = 112.0 if value else -12.0
	panel.grow_vertical = Control.GROW_DIRECTION_END if value else Control.GROW_DIRECTION_BEGIN


func is_open() -> bool:
	return _runner != null and _runner.is_running()


## Opens the box and plays [param dialogue] from [param section].
func play(dialogue: DialogueScript, section: StringName = DialogueScript.START) -> void:
	if is_open():
		return
	if not dialogue.is_valid():
		push_error("\n".join(dialogue.errors))
		return
	_cast = DialoguePortraits.for_conversation(dialogue.source)
	_runner = DialogueRunner.new(dialogue, GameState)
	_runner.line_shown.connect(_on_line)
	_runner.choices_shown.connect(_on_choices)
	_runner.event_raised.connect(_on_runner_event)
	_runner.finished.connect(_on_finished)
	_guard.arm(&"interact")
	if is_instance_valid(player):
		player.lock_controls(&"dialogue")
	visible = true
	# A conversation can open straight on a choice, so nothing from the last
	# one (or the scene file's sample text) may be left in the box.
	_speaker.text = ""
	_speaker.visible = false
	_text.text = ""
	_portrait.visible = false
	_portrait.texture = null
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
	var confirm: bool = _guard.take(&"interact")
	if is_choosing():
		if Input.is_action_just_pressed(&"move_down"):
			_select(_selected + 1)
		elif Input.is_action_just_pressed(&"move_up"):
			_select(_selected - 1)
	if confirm:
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


## Splits [code]Dad (tease)[/code] into the shown name and the mood.
static func split_speaker(speaker: String) -> PackedStringArray:
	var open: int = speaker.find("(")
	if open == -1 or not speaker.strip_edges().ends_with(")"):
		return PackedStringArray([speaker.strip_edges(), ""])
	var mood: String = speaker.substr(open + 1).strip_edges().trim_suffix(")").strip_edges()
	return PackedStringArray([speaker.substr(0, open).strip_edges(), mood])


## The portrait for [param speaker] with [param mood], or null.
func find_portrait(speaker: String, mood: String) -> Texture2D:
	var key: String = speaker.to_lower()
	var prefix: String = _cast.get(key, portraits.get(key, ""))
	if prefix.is_empty():
		return null
	for candidate: String in [mood, "neutral"]:
		if candidate.is_empty():
			continue
		var path: String = prefix + candidate.to_lower() + ".png"
		if ResourceLoader.exists(path):
			return load(path)
		var atlas_path: String = path.get_basename() + ".tres"
		if ResourceLoader.exists(atlas_path):
			return load(atlas_path) as Texture2D
	return null


func get_portrait() -> Texture2D:
	return _portrait.texture if _portrait.visible else null


func _show_portrait(speaker: String, mood: String) -> void:
	var texture: Texture2D = find_portrait(speaker, mood)
	_portrait.visible = texture != null and show_portraits
	_portrait.texture = texture
	if texture != null:
		_portrait.flip_h = _faces_left(texture.resource_path.get_file().get_basename())


static func _faces_left(id: String) -> bool:
	if _left_facing.is_empty():
		_left_facing[""] = false
		var file: FileAccess = FileAccess.open("res://assets/portraits/prologue/index.json", FileAccess.READ)
		if file != null:
			var index: Variant = JSON.parse_string(file.get_as_text())
			if index is Dictionary:
				for key: String in (index as Dictionary):
					var entry: Variant = (index as Dictionary)[key]
					if entry is Dictionary and (entry as Dictionary).get("facing", "") == "left":
						_left_facing[key] = true
	return _left_facing.get(id, false)


func _on_runner_event(event_name: StringName) -> void:
	var name: String = event_name
	if name.begins_with(TITLE_CARD_EVENT):
		_show_title_card(StringName(name.substr(TITLE_CARD_EVENT.length())))
	elif name.begins_with(SFX_EVENT):
		var sound := StringName(name.substr(SFX_EVENT.length()))
		Sfx.play(get_tree(), sound)
		sound_raised.emit(sound)
	else:
		event_raised.emit(event_name)


## Hides the box, shows the card, then carries on with the very next line.
func _show_title_card(id: StringName) -> void:
	var runner: DialogueRunner = _runner
	runner.hold()
	visible = false
	var card := TitleCard.new()
	get_tree().root.add_child(card)
	await card.play(TitleCard.text_for(id))
	if is_instance_valid(self) and runner == _runner and runner.is_running():
		visible = true
		runner.release()


func _on_line(speaker: String, text: String) -> void:
	_clear_choices()
	var parts: PackedStringArray = split_speaker(speaker)
	speaker = parts[0]
	_show_portrait(speaker, parts[1])
	line_staged.emit(speaker, parts[1])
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
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
		# Out of the list at once: the next menu counts the labels that are
		# in it, and a queued one would still be there this frame.
		_choices.remove_child(child)
		child.queue_free()


func _on_finished() -> void:
	_clear_choices()
	_portrait.visible = false
	visible = false
	closed.emit()
	# Give controls back a tick later, so the interact press that closed the
	# box doesn't also start a new conversation.
	await get_tree().physics_frame
	if is_instance_valid(player) and not is_open():
		player.unlock_controls(&"dialogue")
