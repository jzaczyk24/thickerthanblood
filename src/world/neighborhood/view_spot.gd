class_name ViewSpot
extends Node2D
## An optional thing to look at: interact to see [member art] full screen.

@export var art: Texture2D
@export var verb: String = "Look"
@export var reach: Vector2 = Vector2(44.0, 44.0)

var interactable: Interactable


func _ready() -> void:
	interactable = Interactable.new()
	interactable.name = "Interactable"
	interactable.prompt_verb = verb
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = reach
	shape.shape = box
	interactable.add_child(shape)
	add_child(interactable)
	interactable.interacted.connect(func(_by: Node2D) -> void: look())


func look() -> void:
	var level: Level = get_tree().current_scene as Level
	if level != null and level.get_node_or_null(^"ViewInsert") == null:
		ViewInsert.open(level, art)
