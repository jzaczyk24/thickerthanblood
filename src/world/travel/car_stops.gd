class_name CarStops
extends Node
## The brothers' car around Whitestone (Whitestone 09): one curb stop on every
## Whitestone block. It is parked at exactly one of them (the flag
## [code]whitestone_car_stop[/code]); using it opens [CarMenu]. [Level] adds one
## of these to every Whitestone street, so no scene carries a car of its own.
##
## Positions are pixels in the stop's own map. The car is on the road beside
## the curb, the brothers on the sidewalk facing it.

const STOP_FLAG: StringName = &"whitestone_car_stop"
## The spawn id a drive arrives at.
const SPAWN: StringName = &"car_stop"
const CAR_ART: String = "res://assets/vehicles/2002/alex_coupe_map.png"
const BLOCK_SCENE: String = "res://src/world/props/placeholder_block.tscn"
const BLOCK_SCRIPT: String = "res://src/world/props/story_prop.gd"
const MAPS: String = "res://src/levels/whitestone/"
const MAIN: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const WEST_STOP: StringName = &"14th_west"
const EAST_STOP: StringName = &"14th_east"
## Footprint of the car along an east-west street, and along a north-south one.
const SIDE_ON := Vector2(192.0, 89.6)
const END_ON := Vector2(102.4, 179.2)

## In menu order, north to south. {id, label, scene, car (the footprint's bottom
## centre), spawn, facing, end_on (parked on a north-south street)}.
static var STOPS: Array[Dictionary] = _stops()

var level: Level
var car: StoryProp
var menu: CarMenu


static func _stops() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# East-west streets: the north curb of a road at rows 12 to 18.
	for entry: Array in [
			[&"12th_ave_west", "12th Ave west, by 149th St", "12th_ave_west", 40],
			[&"12th_ave_east", "12th Ave east, toward Clintonville St", "12th_ave_east", 50],
			[&"12th_west", "12th Rd, 149th to 150th St", "12th_road", 50],
			[&"12th_east", "12th Rd, 150th to Clintonville St", "12th_road_east", 46],
			[WEST_STOP, "14th Ave west: deli and barber", "14th_ave_west", 66],
			[EAST_STOP, "14th Ave east: bakery", "14th_ave_east", 50],
	]:
		var x: float = float(entry[3]) * 32.0
		out.append(_stop(entry[0], entry[1], MAPS + String(entry[2]) + ".tscn", Vector2(x, 477.6), Vector2(x, 372.0), Vector2.DOWN, false))
	# North-south streets: the west curb, the brothers beside the driver's side.
	# {id, label, scene, road's first column, the car's south end in tiles}.
	for entry: Array in [
			[&"149th", "149th St, 12th Rd to 14th Ave", MAPS + "149th_street.tscn", 15, 16],
			[&"149th_north", "149th St, up to 12th Ave", MAPS + "149th_north.tscn", 15, 16],
			[&"150th_north", "150th St, up to 12th Ave", MAPS + "150th_north.tscn", 28, 40],
			[&"150th_12th_rd", "150th St and 12th Rd: Full Court Press", MAIN, 29, 26],
			[&"150th_jimmys", "150th St: Jimmy's Pizza", MAIN, 29, 55],
			[&"150th_14th_ave", "150th St and 14th Ave", MAIN, 29, 59.5],
			[&"150th_parkway", "150th St by the Cross Island Pkwy", MAIN, 29, 134],
			[&"clintonville_north", "Clintonville St, up to 12th Ave", MAPS + "clintonville_north.tscn", 35, 11],
			[&"clintonville", "Clintonville St, 12th Rd to 14th Ave", MAPS + "clintonville_street.tscn", 35, 19],
	]:
		var curb: float = float(entry[3]) * 32.0
		var y: float = float(entry[4]) * 32.0
		out.append(_stop(entry[0], entry[1], entry[2], Vector2(curb + END_ON.x / 2.0, y),
				Vector2(curb - 24.0, y - 64.0), Vector2.RIGHT, true))
	out.append(_stop(&"14th_road", "14th Rd, off 150th St", MAPS + "14th_road.tscn", Vector2(640.0, 1853.6), Vector2(640.0, 1748.0), Vector2.DOWN, false))
	return out


static func _stop(id: StringName, label: String, scene: String, car_at: Vector2, spawn: Vector2,
		facing: Vector2, end_on: bool) -> Dictionary:
	return {"id": id, "label": label, "scene": scene, "car": car_at, "spawn": spawn, "facing": facing, "end_on": end_on}


static func find(id: StringName) -> Dictionary:
	for stop: Dictionary in STOPS:
		if stop["id"] == id:
			return stop
	return {}


static func stops_in(scene_path: String) -> bool:
	return STOPS.any(func(stop: Dictionary) -> bool: return stop["scene"] == scene_path)


## Where the car is. Saves from before the stops only knew which end of 14th
## Avenue it was on.
static func current() -> StringName:
	var stop := StringName(str(GameState.get_flag(STOP_FLAG, "")))
	if not find(stop).is_empty():
		return stop
	return EAST_STOP if GameState.is_flag_set(&"whitestone_car_parked_east") else WEST_STOP


## Records where the car now is.
static func park(id: StringName) -> void:
	GameState.set_flag(STOP_FLAG, String(id))
	GameState.set_flag(&"whitestone_car_parked_east", id == EAST_STOP)


## Parks the car on this map if it is here. Called by [Level] before it places
## the player, so the arrival spawn exists.
func setup(for_level: Level) -> void:
	level = for_level
	var here: StringName = current()
	for stop: Dictionary in STOPS:
		if stop["scene"] == level.scene_file_path and stop["id"] == here:
			_park_here(stop)


func _park_here(stop: Dictionary) -> void:
	var world: Node = level.get_node(^"World")
	var spawn := SpawnPoint.new()
	spawn.name = "Spawn_car_stop"
	spawn.id = SPAWN
	spawn.position = stop["spawn"]
	spawn.facing = stop["facing"]
	world.add_child(spawn)
	spawn.owner = level

	var size: Vector2 = END_ON if stop["end_on"] else SIDE_ON
	var block: Node = (load(BLOCK_SCENE) as PackedScene).instantiate()
	block.set_script(load(BLOCK_SCRIPT))
	car = block as StoryProp
	car.name = "DiStefanoCar"
	car.position = stop["car"]
	car.label_text = "the brothers' car"
	car.solid = true
	car.interactive = true
	car.reach = Vector2(160, 220) if stop["end_on"] else Vector2(220, 160)
	car.size = size
	car.footprint_height = size.y
	car.color = Color(0, 0, 0, 0)
	var art := Sprite2D.new()
	art.name = "Art"
	art.texture = load(CAR_ART)
	art.scale = Vector2.ONE * MapScale.VEHICLE
	art.position = Vector2(0.0, -size.y / 2.0 - 3.2)
	art.rotation = 0.0 if stop["end_on"] else -PI / 2.0
	car.add_child(art)
	world.add_child(car)
	car.owner = level
	car.unique_name_in_owner = true

	menu = CarMenu.new()
	menu.name = "CarMenu"
	menu.stops = self
	level.add_child(menu)
	car.used.connect(func(_by: Node2D) -> void: ask_to_drive())


## After a drive: the others stand on the sidewalk beside the leader, not
## behind (which can be a wall or the car).
func seat_companion() -> void:
	if level.field_party == null or car == null:
		return
	var stop: Dictionary = find(current())
	var beside := Vector2(0.0, -48.0) if stop["end_on"] else Vector2(48.0, 0.0)
	var other := Vector2(0.0, 48.0) if stop["end_on"] else Vector2(-48.0, 0.0)
	level.field_party.place(stop["spawn"] as Vector2, [beside, other, beside * 2.0] as Array[Vector2])


func ask_to_drive() -> void:
	if menu == null or menu.is_open() or (level.dialogue_box != null and level.dialogue_box.is_open()):
		return
	menu.player = level.player
	menu.open()


## Drives to another Whitestone block. The car is there and nowhere else.
func drive_to_stop(id: StringName) -> void:
	var stop: Dictionary = find(id)
	if stop.is_empty() or id == current():
		return
	park(id)
	if id == EAST_STOP:
		GameState.set_flag(WhitestoneStreet.DRIVE_PENDING)
	_go(String(stop["scene"]), SPAWN)


## Drives out of Whitestone. Coming back, the car is on 14th Avenue's west end.
func drive_to_queens(destination: StringName) -> void:
	var entry: TravelDestination = WorldTravel.find(destination)
	if entry == null or not Requirements.met(entry.requires):
		return
	var target: Dictionary = WorldTravel.target_of(entry)
	if target.is_empty():
		return
	park(WEST_STOP)
	GameState.clear_flag(BusService.BY_BUS_FLAG)
	_go(String(target["scene"]), target["spawn"])


func _go(scene: String, spawn: StringName) -> void:
	GameState.set_location(scene, spawn)
	if level.is_inside_tree():
		level.get_tree().change_scene_to_file.call_deferred(scene)
