class_name PippoArt
extends Node
## Pippo's drawn poses for a parent [Pet]: one 32 x 24 cell of the sheet at a
## time (docs/art05/manifest.json "pippo"). Loops [member loop] while idle and
## changes pose with what the conversation does; back to the loop when the box
## closes.

const SHEET: Texture2D = preload("res://assets/characters/townsfolk/pippo.png")
const CELL: Vector2i = Vector2i(32, 24)
## Cells left to right, and how long each shows.
const STATES: Array[String] = ["crouch", "hiss", "approach1", "approach2", "idle", "tail", "purr", "pet"]
const MS: Array[int] = [500, 280, 125, 125, 500, 300, 600, 500]
## What the dialogue raises (sounds and events) to the poses it brings.
const REACTIONS: Dictionary[StringName, PackedStringArray] = {
	&"hiss": ["hiss"],
	&"use_can_of_tuna": ["approach1", "approach2"],
	&"purr": ["purr", "pet"],
}

## The poses shown while nothing is happening.
@export var loop: PackedStringArray = ["idle"]

## The poses now looping.
var playing: PackedStringArray
var _atlas := AtlasTexture.new()
var _index: int = 0
var _elapsed: float = 0.0


func _ready() -> void:
	var pet: Pet = get_parent() as Pet
	_atlas.atlas = SHEET
	_show(loop)
	# Before the pet readies, so it sizes its sprite from one cell.
	pet.texture = _atlas
	_connect.call_deferred(pet)


## The pose on screen.
func current_state() -> String:
	return playing[_index]


func _process(delta: float) -> void:
	if playing.size() < 2:
		return
	_elapsed += delta * 1000.0
	if _elapsed >= MS[STATES.find(playing[_index])]:
		_elapsed = 0.0
		_index = (_index + 1) % playing.size()
		_frame()


func _connect(pet: Pet) -> void:
	var box: DialogueBox = pet.dialogue_box
	if box == null:
		return
	box.sound_raised.connect(_react.bind(pet))
	box.event_raised.connect(_react.bind(pet))
	box.closed.connect(_show.bind(loop))


func _react(id: StringName, pet: Pet) -> void:
	# The box is shared by the whole level: only while this pet is the one there.
	if REACTIONS.has(id) and pet.is_visible_in_tree():
		_show(REACTIONS[id])


func _show(states: PackedStringArray) -> void:
	playing = states
	_index = 0
	_elapsed = 0.0
	_frame()


func _frame() -> void:
	_atlas.region = Rect2(Vector2(STATES.find(playing[_index]) * CELL.x, 0), CELL)
