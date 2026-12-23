class_name AmbientChatter
extends Area2D
## An overheard conversation (docs/QUEENS_DEEP_CUTS.md: "leave room for the
## player to hear the end of a conversation"). Walking within range plays
## the lines as speech bubbles over the speakers, one after another. No
## dialogue box, no button, no marker: it never stops the player. Plays
## once per visit to the area.

## Physics layer 2, the player.
const PLAYER_LAYER_BIT: int = 1 << 1

## "SPEAKER: text" lines; the speaker picks the bubble's owner from
## [member speakers] (by node name, case ignored).
@export var lines: PackedStringArray = []
@export var speakers: Array[NodePath] = []
@export var seconds_per_line: float = 2.6
## Only while this flag is set (empty: always).
@export var requires_flag: StringName = &""

var played: bool = false
## Lines shown so far (for tests).
var shown: PackedStringArray = []


func _init() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER_BIT
	monitorable = false


func _ready() -> void:
	body_entered.connect(func(body: Node2D) -> void:
		if body is Player:
			play())


func play() -> void:
	if played or (requires_flag != &"" and not FlagGate.truthy(GameState.get_flag(requires_flag))):
		return
	played = true
	for line: String in lines:
		var parts: PackedStringArray = line.split(":", true, 1)
		var who: String = parts[0].strip_edges() if parts.size() == 2 else ""
		var text: String = parts[1].strip_edges() if parts.size() == 2 else line
		shown.append(line)
		var over: Node2D = _speaker(who)
		if over != null and is_inside_tree():
			SpeechBubble.show_over(over, text, seconds_per_line)
		if is_inside_tree():
			await get_tree().create_timer(seconds_per_line, false).timeout


func _speaker(who: String) -> Node2D:
	for path: NodePath in speakers:
		var node: Node2D = get_node_or_null(path) as Node2D
		if node != null and String(node.name).to_lower() == who.to_lower():
			return node
	return null
