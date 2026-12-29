class_name Pet
extends Node2D
## A small animal the player can check on or pet: a sprite, an [Interactable]
## and a dialogue file played in the level's [DialogueBox] (Pippo, Substory #01).
## Shown or hidden by a [FlagGate] child like an [Npc]. Events in its
## dialogue go to [WorldEvents]; what they hand over is said afterwards.

signal talked

@export_file("*.txt") var dialogue_path: String = ""
@export var dialogue_box: DialogueBox
@export var texture: Texture2D
## The verb on the contextual prompt.
@export var verb: String = "Check"
## Size of the area the player can interact from, centred a little above the base.
@export var reach: Vector2 = Vector2(56.0, 40.0)

var interactable: Interactable
var sprite: Sprite2D
var last_notes := PackedStringArray()
var _notes := PackedStringArray()


func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.texture = texture
	sprite.centered = false
	if texture != null:
		sprite.scale = Vector2.ONE * MapScale.CHARACTER
		sprite.position = Vector2(-texture.get_width() / 2.0, -texture.get_height()) * MapScale.CHARACTER
	add_child(sprite)
	interactable = Interactable.new()
	interactable.name = "Interactable"
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = reach
	shape.shape = box
	shape.position = Vector2(0.0, -12.0)
	interactable.add_child(shape)
	add_child(interactable)
	interactable.interacted.connect(_on_interacted)


func get_prompt_verb() -> String:
	return verb


func get_prompt_anchor() -> Vector2:
	return global_position + Vector2(0.0, -(texture.get_height() if texture != null else 16.0) * MapScale.CHARACTER - 8.0)


## Called by [FlagGate].
func set_present(value: bool) -> void:
	visible = value
	if interactable != null:
		interactable.enabled = value
		interactable.monitorable = value
		# Also off the interact layer, so a hidden pet can't hide what's behind it.
		interactable.collision_layer = Interactable.LAYER_BIT if value else 0


func talk() -> void:
	if dialogue_path.is_empty() or dialogue_box == null or dialogue_box.is_open():
		return
	var dialogue: DialogueScript = DialogueScript.load_file(dialogue_path)
	if not dialogue.is_valid():
		push_error("\n".join(dialogue.errors))
		return
	var needed: Array[StringName] = PartyGate.missing_for_script(dialogue)
	if not needed.is_empty():
		PartyGate.explain(get_tree(), needed)
		return
	_notes = PackedStringArray()
	dialogue_box.event_raised.connect(_on_dialogue_event)
	dialogue_box.closed.connect(_on_dialogue_closed, CONNECT_ONE_SHOT)
	talked.emit()
	dialogue_box.play(dialogue)


func _on_interacted(_by: Node2D) -> void:
	talk()


func _on_dialogue_event(event_name: StringName) -> void:
	_notes.append_array(WorldEvents.handle(event_name))


func _on_dialogue_closed() -> void:
	dialogue_box.event_raised.disconnect(_on_dialogue_event)
	last_notes = _notes
	_notes = PackedStringArray()
	if not last_notes.is_empty():
		_say.call_deferred(last_notes)


func _say(notes: PackedStringArray) -> void:
	if dialogue_box != null and not dialogue_box.is_open():
		dialogue_box.play(DialogueScript.parse("== start\n" + "\n".join(notes).replace(":", " ·") + "\n"))
