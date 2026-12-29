class_name Npc
extends StaticBody2D
## A character the player can talk to. Solid (physics layer 3), with an
## [Interactable] that plays a dialogue script in the level's [DialogueBox]
## and turns to face whoever started the conversation.

signal talked

## A file in data/dialogue/, in James's plain-text format.
@export_file("*.txt") var dialogue_path: String = ""
@export var dialogue_section: StringName = DialogueScript.START
## A conversation this character shares with others (the lawn chair summit):
## while [member group_quest] is active they lead into it instead of their own.
@export var group_quest: StringName = &""
@export_file("*.txt") var group_dialogue_path: String = ""
## Wired by the level (call down): the box this NPC talks through.
@export var dialogue_box: DialogueBox
## What this NPC sells, if anything. "~ do open_shop" in their dialogue
## opens it once the conversation ends.
@export var shop: ShopData
## Wired by the level, like the dialogue box.
@export var shop_menu: ShopMenu
## Extra reach of the talk area below the NPC, for talking across a counter.
@export_range(0.0, 128.0, 1.0, "suffix:px") var talk_reach: float = 0.0
## Facing when the level loads, as a [Direction8] index.
@export_range(0, 7) var start_facing: int = Direction8.SOUTH
## Replaces the placeholder look. Feet at the bottom of each frame (32x48
## prologue cast, 48x64 townsfolk).
@export var frames: SpriteFrames

var facing: int = Direction8.SOUTH
var _shop_requested: bool = false
## What neighborhood events handed over or took during the conversation,
## said as narration once it ends.
var _notes := PackedStringArray()
## The last notes said (for tests).
var last_notes := PackedStringArray()

@onready var _sprite: DirectionalSprite = %Sprite
@onready var _interactable: Interactable = %Interactable
@onready var _talk_shape: CollisionShape2D = %Shape


func _ready() -> void:
	if frames != null:
		_sprite.sprite_frames = frames
		_sprite.modulate = Color.WHITE
		var first: StringName = frames.get_animation_names()[0]
		_sprite.offset = Vector2(0, -frames.get_frame_texture(first, 0).get_height() / 2.0)
	face(start_facing)
	if talk_reach > 0.0:
		var base: RectangleShape2D = _talk_shape.shape
		var rect := RectangleShape2D.new()
		rect.size = base.size + Vector2(0.0, talk_reach)
		_talk_shape.shape = rect
		_talk_shape.position.y += talk_reach / 2.0
	_interactable.interacted.connect(_on_interacted)
	_sync_talk_layer()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		_sync_talk_layer()


## Hidden, however it happened: nothing for the player to face or be prompted
## about.
func _sync_talk_layer() -> void:
	_interactable.collision_layer = Interactable.LAYER_BIT if is_visible_in_tree() else 0


## The [InteractPrompt] says "Talk" for people.
func get_prompt_verb() -> String:
	return "Talk"


## Just above the head, so the prompt never covers the face.
func get_prompt_anchor() -> Vector2:
	var height: float = 48.0
	if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(_sprite.animation):
		var frame: Texture2D = _sprite.sprite_frames.get_frame_texture(_sprite.animation, 0)
		if frame != null:
			height = frame.get_height()
	return _sprite.global_position + Vector2(0.0, (_sprite.offset.y - height / 2.0) * _sprite.scale.y)


func face(direction: int) -> void:
	facing = direction
	_sprite.show_state(direction, false)


## Turns toward [param target] and starts this NPC's conversation.
func talk_to(target: Node2D) -> void:
	var path: String = current_dialogue_path()
	if path.is_empty():
		# A story scene's director decides what talking to them does.
		face(Direction8.to_index(target.global_position - global_position))
		talked.emit()
		return
	if dialogue_box == null or dialogue_box.is_open():
		return
	var dialogue: DialogueScript = DialogueScript.load_file(path)
	if not dialogue.is_valid():
		push_error("\n".join(dialogue.errors))
		return
	face(Direction8.to_index(target.global_position - global_position))
	var needed: Array[StringName] = PartyGate.missing_for_script(dialogue)
	if not needed.is_empty():
		# The shop stays open for business; the story waits for its people.
		if shop != null and shop_menu != null:
			shop_menu.open(shop)
		else:
			PartyGate.explain(get_tree(), needed)
		return
	_shop_requested = false
	dialogue_box.event_raised.connect(_on_dialogue_event)
	dialogue_box.closed.connect(_on_dialogue_closed, CONNECT_ONE_SHOT)
	talked.emit()
	dialogue_box.play(dialogue, dialogue_section)


## The file a talk would play now: the shared one while it applies.
func current_dialogue_path() -> String:
	if group_quest != &"" and not group_dialogue_path.is_empty() and Quests.is_active(group_quest):
		return group_dialogue_path
	return dialogue_path


## Walks to [param point] at [param speed] px/s with the walk cycle, facing
## the way they go, and returns when they arrive. Ignores collision: for
## staged moves in story scenes.
func walk_to(point: Vector2, speed: float = 70.0) -> void:
	var step: Vector2 = point - global_position
	if step.length() < 0.5:
		return
	facing = Direction8.to_index(step)
	_sprite.show_state(facing, true)
	# Staged walks pass by (and around) the player: no collision on the way,
	# or the player would be shoved along by a body that never stops.
	var layer: int = collision_layer
	collision_layer = 0
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"global_position", point, step.length() / speed)
	await tween.finished
	if visible:
		collision_layer = layer
	_sprite.show_state(facing, false)


## Shows or hides them, with their collision and their talk area.
func set_present(value: bool) -> void:
	visible = value
	collision_layer = 4 if value else 0
	_interactable.enabled = value


## Stops the player starting a conversation (they're on their way somewhere).
func set_talkable(value: bool) -> void:
	_interactable.enabled = value
	_interactable.collision_layer = Interactable.LAYER_BIT if value and is_visible_in_tree() else 0


## Plays the walk cycle in place while facing [param direction] (backing up).
func show_walking(direction: int, walking: bool) -> void:
	facing = direction
	_sprite.show_state(direction, walking)


func _on_dialogue_event(event_name: StringName) -> void:
	if event_name == &"open_shop":
		_shop_requested = true
	else:
		_notes.append_array(WorldEvents.handle(event_name))


func _on_dialogue_closed() -> void:
	dialogue_box.event_raised.disconnect(_on_dialogue_event)
	if _shop_requested and shop != null and shop_menu != null:
		shop_menu.open(shop)
	_shop_requested = false
	# ~ do challenge_<id>: the bout starts once the talking is done.
	if Challenges.requested != &"" and is_inside_tree():
		var scene: Node = get_tree().current_scene
		var player: Node2D = scene.get_node_or_null(^"%Player") as Node2D if scene != null else null
		if Challenges.begin_requested(get_tree(), player):
			_notes = PackedStringArray()
	# ~ do pinche_gato_fight: the street fight starts once the talking is done.
	if WorldEvents.requested_fight != null and is_inside_tree():
		var arena: Node = get_tree().current_scene
		var fighter: Node2D = arena.get_node_or_null(^"%Player") as Node2D if arena != null else null
		if WorldEvents.begin_requested_fight(get_tree(), fighter):
			_notes = PackedStringArray()
	last_notes = _notes
	_notes = PackedStringArray()
	if not last_notes.is_empty():
		_say.call_deferred(last_notes)


func _say(notes: PackedStringArray) -> void:
	if dialogue_box != null and not dialogue_box.is_open():
		dialogue_box.play(DialogueScript.parse("== start\n" + "\n".join(notes).replace(":", " ·") + "\n"))


func _on_interacted(by: Node2D) -> void:
	talk_to(by)
