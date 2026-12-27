class_name QuestMarker
extends Node2D
## The objective marker over a tracked side quest's NPC (ADR 0019): a "!"
## while [member quest_id] is at one of [member stages] (0 = not started
## yet, so the giver shows it until the quest begins). Ambient characters
## never get one.

@export var quest_id: StringName = &""
@export var stages: Array[int] = [0]
## Also shown only while this flag is set (a lead someone gave you).
@export var requires_flag: StringName = &""
@export var height: float = 64.0
## Extra shift for a spot where straight overhead would land on something.
@export var nudge: Vector2 = Vector2.ZERO

var _label: Label


func _ready() -> void:
	_label = Label.new()
	_label.text = "!"
	_label.add_theme_font_size_override(&"font_size", 16)
	_label.add_theme_color_override(&"font_color", Color(1.0, 0.85, 0.2))
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 4)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(16, 20)
	_label.position = Vector2(-8, -height * MapScale.CHARACTER - 20) + nudge
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	z_index = 40
	refresh()
	GameState.flag_changed.connect(func(_flag: StringName, _value: Variant) -> void: refresh())


func is_showing() -> bool:
	if quest_id == &"" or Quests.is_done(quest_id):
		return false
	if not Quests.is_available(quest_id):
		return false
	if requires_flag != &"" and not FlagGate.truthy(GameState.get_flag(requires_flag)):
		return false
	var parent: CanvasItem = get_parent() as CanvasItem
	if parent != null and not parent.visible:
		return false
	return stages.has(Quests.stage(quest_id))


func refresh() -> void:
	visible = is_showing()
