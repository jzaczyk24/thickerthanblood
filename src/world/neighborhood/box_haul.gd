class_name BoxHaul
extends Node2D
## A short playable stretch of carrying boxes to a truck (Paid in Full:
## "Spend a short playable stretch loading the next tenant's boxes").
## Children: StoryProps named Box1..BoxN and one named Truck. Use a box to
## pick it up, the truck to load it. Loaded boxes stay loaded (flags);
## one in hand when the player leaves goes back where it was.
## Active only while [member quest_id] is at [member stage]; the last box
## moves the quest to stage + 1.

@export var quest_id: StringName = &"paid_in_full"
@export var stage: int = 4
@export var flag_prefix: String = "paid_in_full_box_"

var carrying: int = 0


func _ready() -> void:
	for box: StoryProp in boxes():
		var n: int = box_number(box)
		box.used.connect(func(_by: Node2D) -> void: pick_up(n))
	var truck: StoryProp = get_node_or_null(^"Truck") as StoryProp
	if truck != null:
		truck.used.connect(func(_by: Node2D) -> void: load_box())
	refresh.call_deferred()


func boxes() -> Array[StoryProp]:
	var out: Array[StoryProp] = []
	for child: Node in get_children():
		if child is StoryProp and String(child.name).begins_with("Box"):
			out.append(child as StoryProp)
	return out


static func box_number(box: Node) -> int:
	return int(String(box.name).substr(3))


func loaded_flag(n: int) -> StringName:
	return StringName(flag_prefix + str(n))


func is_active() -> bool:
	return Quests.stage(quest_id) == stage and not Quests.is_done(quest_id)


func loaded() -> int:
	var count: int = 0
	for box: StoryProp in boxes():
		if GameState.is_flag_set(loaded_flag(box_number(box))):
			count += 1
	return count


func pick_up(n: int) -> bool:
	if not is_active() or carrying != 0 or GameState.is_flag_set(loaded_flag(n)):
		return false
	carrying = n
	refresh()
	return true


func load_box() -> bool:
	if not is_active() or carrying == 0:
		return false
	GameState.set_flag(loaded_flag(carrying))
	carrying = 0
	if loaded() >= boxes().size():
		Quests.advance(quest_id, stage + 1)
	refresh()
	return true


## Boxes show while the stretch is on and they're still on the sidewalk.
func refresh() -> void:
	var active: bool = is_active()
	visible = active
	for box: StoryProp in boxes():
		var n: int = box_number(box)
		var shown: bool = active and carrying != n and not GameState.is_flag_set(loaded_flag(n))
		box.visible = shown
		_switch(box, shown)
	var truck: StoryProp = get_node_or_null(^"Truck") as StoryProp
	if truck != null:
		truck.visible = active
		_switch(truck, active)


static func _switch(prop: StoryProp, on: bool) -> void:
	FlagGate._switch(prop, on)
