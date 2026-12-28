extends TestCase
## Playtest 03: the brothers drive Alex's Adler B32 (parked, arriving, driving
## away); other drivers keep the generic sedan, and Ettore's 1990 car stays his.

const ADLER: String = "res://assets/vehicles/2002/alex_coupe_map.png"
const SEDAN: String = "res://assets/environment/whitestone/props/sedan.png"
const WEST: String = "res://src/levels/whitestone/14th_ave_west.tscn"
const EAST: String = "res://src/levels/whitestone/14th_ave_east.tscn"


func test_the_brothers_parked_and_driving_car_is_the_adler() -> void:
	# Parked, it is built on whichever block it was left ([CarStops]).
	for path: String in [WEST, EAST]:
		GameState.reset()
		CarStops.park(CarStops.WEST_STOP if path == WEST else CarStops.EAST_STOP)
		var street: Node = (load(path) as PackedScene).instantiate()
		scratch.add_child(street)
		var art: Sprite2D = street.get_node(^"World/DiStefanoCar/Art")
		assert_eq(art.texture.resource_path, ADLER, path)
		assert_eq(art.scale, Vector2.ONE * MapScale.VEHICLE)
		street.free()
	GameState.reset()
	var east: Node = (load(EAST) as PackedScene).instantiate()
	var driven: Sprite2D = east.get_node(^"World/CarCallback/Car")
	assert_eq(driven.texture.resource_path, ADLER, "the hockey drive")
	assert_eq((east.get_node(^"World/AlarmCar/Art") as Sprite2D).texture.resource_path, SEDAN, "other drivers")
	assert_eq((east.get_node(^"World/ParkedCar1/Art") as Sprite2D).texture.resource_path, SEDAN, "other drivers")
	east.free()


func test_the_trip_home_and_the_arrival_use_the_adler() -> void:
	assert_eq(TravelHome.CAR_ART, ADLER)
	assert_eq(CarArrival.CAR_ART, ADLER)


func test_the_adler_drops_into_the_sedans_footprint() -> void:
	# Same map canvas, so curb alignment and stick clearance carry over.
	assert_eq((load(ADLER) as Texture2D).get_size(), (load(SEDAN) as Texture2D).get_size())
