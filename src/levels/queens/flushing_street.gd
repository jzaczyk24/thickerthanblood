class_name FlushingStreet
extends QueensStreet
## Downtown Flushing. The brothers' car waits on Northern Boulevard only when
## they drove: arriving by Q14 leaves it at home.


func _ready() -> void:
	super()
	var car: StoryProp = get_node_or_null(^"%DiStefanoCar") as StoryProp
	if car != null and GameState.is_flag_set(BusService.BY_BUS_FLAG):
		car.set_present(false)
