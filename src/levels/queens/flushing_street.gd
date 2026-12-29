class_name FlushingStreet
extends QueensStreet
## Downtown Flushing. The brothers' car waits on Northern Boulevard only when
## they drove: arriving by Q14 leaves it at home.


func _ready() -> void:
	super()
	var car: StoryProp = get_node_or_null(^"%DiStefanoCar") as StoryProp
	if car != null and GameState.is_flag_set(BusService.BY_BUS_FLAG):
		car.set_present(false)
	# Keep the Q14 landing and boarding prompt clear. The shelter has no body.
	var shelter := Sprite2D.new()
	shelter.name = "RooseveltShelter"
	shelter.texture = preload("res://assets/environment/flushing/shelter.png")
	shelter.position = $World/BusStop1.position + Vector2(112, -43)
	shelter.z_index = -1
	$World.add_child(shelter)
