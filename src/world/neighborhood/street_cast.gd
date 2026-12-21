class_name StreetCast
extends Node2D
## A few characters built into their own scene (a street's "life" layer)
## that talk through the level's dialogue box: gives every [Npc] and [Pet] child
## the level's box when the scene comes up, like the Q14 stop does.


func _ready() -> void:
	var level: Node = get_tree().current_scene if is_inside_tree() else null
	var box: DialogueBox = level.get_node_or_null(^"%DialogueBox") as DialogueBox if level != null else null
	if box == null:
		return
	for child: Node in get_children():
		if child is Npc and (child as Npc).dialogue_box == null:
			(child as Npc).dialogue_box = box
		elif child is Pet and (child as Pet).dialogue_box == null:
			(child as Pet).dialogue_box = box
