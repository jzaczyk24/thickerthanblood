extends SceneTree
## Builds Whitestone beyond 150th Street (docs/levels/WHITESTONE.md):
##
##   tools/build_whitestone_all.sh          (every step, in order)
##   godot --headless --path . -s res://tools/build_whitestone.gd
##
## Writes src/levels/whitestone/: 14th Avenue west (149th St to 150th St)
## and east (150th St to Clintonville St), the deli, the barber shop, the
## electronics shop, the 2002 Morales apartment, 12th Avenue's west block, the four
## connecting streets, the five maps up to 12th Avenue, and 150th_street_life.tscn (the Q14 stop and the
## seams onto the neighboring maps), which
## tools/build_150th_street.gd instances into the 150th Street level.
## Derived scenes: re-run rather than edit by hand.
##
## Every character is a placeholder figure with a debug name (F3). Lines are
## in data/dialogue/whitestone_*.txt.

const Parts := preload("res://tools/level_parts.gd")

const TILE: int = 32
const SOURCE: int = 0
const DIR: String = "res://src/levels/whitestone/"
const WEST: String = DIR + "14th_ave_west.tscn"
const EAST: String = DIR + "14th_ave_east.tscn"
const DELI: String = DIR + "deli.tscn"
const BARBER: String = DIR + "barber_shop.tscn"
const ELECTRONICS: String = DIR + "electronics_shop.tscn"
const APARTMENT: String = DIR + "morales_apartment.tscn"
const JUNIPER: String = DIR + "juniper_valley.tscn"
const STREET_150TH: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const LOOP_SCRIPT: String = "res://src/world/neighborhood/street_loop.gd"
const LIFE: String = DIR + "150th_street_life.tscn"
const TWELFTH: String = DIR + "12th_ave_west.tscn"
const TWELFTH_DATA: String = "res://tools/data/12th_ave_west_blockout.json"
const TWELFTH_ART: String = DIR + "12th_ave_west_art.tscn"
const PET_SCRIPT: String = "res://src/world/neighborhood/pet.gd"
const WALK_SCRIPT: String = "res://src/world/neighborhood/walk_on_event.gd"
const WALK_OFF_SCRIPT: String = "res://src/world/neighborhood/pizza_walk_off.gd"
const MEOW_SCRIPT: String = "res://src/world/neighborhood/pinche_gato_meow.gd"
const CAST_SCRIPT: String = "res://src/world/neighborhood/street_cast.gd"
const EXIT_SCRIPT: String = "res://src/world/neighborhood/tough_guy_exit.gd"
const PIPPO_ART: String = "res://src/world/neighborhood/pippo_art.gd"
const PG_QUEST: StringName = &"substory_01_pinche_gato"
const PG_STAGE_FLAG: StringName = &"quest_substory_01_pinche_gato"
const WEST_DATA: String = "res://tools/data/14th_ave_west_blockout.json"
const EAST_DATA: String = "res://tools/data/14th_ave_east_blockout.json"
const WEST_ART: String = DIR + "14th_ave_west_art.tscn"
const EAST_ART: String = DIR + "14th_ave_east_art.tscn"

const STREET_SCRIPT: String = "res://src/levels/whitestone/whitestone_street.gd"
const ROOM_SCRIPT: String = "res://src/levels/neighborhood_level.gd"
const APARTMENT_SCRIPT: String = "res://src/levels/whitestone/morales_apartment.gd"
const CALLBACK_SCRIPT: String = "res://src/levels/whitestone/car_callback.gd"
const Q14_SCRIPT: String = "res://src/world/neighborhood/q14_stop.gd"
const GATE_SCRIPT: String = "res://src/world/neighborhood/flag_gate.gd"
const MARKER_SCRIPT: String = "res://src/world/neighborhood/quest_marker.gd"
const CHATTER_SCRIPT: String = "res://src/world/neighborhood/ambient_chatter.gd"
const ALARM_SCRIPT: String = "res://src/world/neighborhood/car_alarm.gd"
const STORY_PROP: String = "res://src/world/props/story_prop.gd"
const STORY_ZONE: String = "res://src/world/story_zone.gd"
const BLOCK_SCENE: String = "res://src/world/props/placeholder_block.tscn"
const PROP_SCENE: String = "res://src/world/props/street_prop.tscn"
const LOOT_SCENE: String = "res://src/world/props/loot_container.tscn"
const D: String = "res://data/dialogue/"
## Floor style (InteriorShell.Floor), floor and wall colour of each room.
const ROOM_LOOKS: Dictionary = {
	"WhitestoneDeli": [2, Color(0.74, 0.72, 0.66), Color(0.5, 0.64, 0.56)],
	"WhitestoneJuniperValley": [2, Color(0.74, 0.72, 0.66), Color(0.42, 0.55, 0.44)],
	"WhitestoneBarber": [0, Color(0.82, 0.8, 0.76), Color(0.45, 0.55, 0.66)],
	"WhitestoneElectronics": [2, Color(0.56, 0.56, 0.6), Color(0.62, 0.6, 0.52)],
	"MoralesApartment2002": [1, Color(0.6, 0.44, 0.3), Color(0.78, 0.7, 0.56)],
}
## Each townsperson's drawn figure (assets/characters/townsfolk) and the way
## they stand when the level loads (docs/art05/manifest.json "start"), as
## [actor, Direction8 index]. The two driveway men face front instead: their
## side views look away from the car from where they stand.
const ACTORS: Dictionary = {
	"DeliRegular1": ["deli_regular_1", 0], "DeliRegular2": ["deli_regular_2", 4],
	"SummitGuy1": ["summit_guy_1", 2], "SummitGuy2": ["summit_guy_2", 2], "SummitGuy3": ["summit_guy_3", 2],
	"Neighbor": ["porch_neighbor", 2], "CommunionKid": ["communion_kid", 2],
	"CommunionMother": ["communion_mother", 2], "Mechanic": ["mechanic", 2], "LostDriver": ["lost_driver", 6],
	"SanitationCrew": ["sanitation_crew", 6], "NeighborA": ["neighbor_a", 0], "NeighborB": ["neighbor_b", 4],
	"MrsRusso": ["mrs_russo", 2], "ToughGuy1": [PT06 + "driveway_1.frames.tres", 2],
	"ToughGuy2": [PT06 + "driveway_2.frames.tres", 2],
	"OldMan": [PT06 + "driveway_elder.frames.tres", 5], "Counter": ["deli_counter_guy", 2], "Barber": ["res://assets/characters/townsfolk/whitestone_barber_frames.tres", 2],
	"PersonalStory": ["neighbor_a", 0],
	"Clerk": ["electronics_clerk", 2], "PizzaMan": ["slice_man", 4],
	"Q14Woman": [PT06 + "q14_regular.frames.tres", 6], "Q14WomanInCar": [PT06 + "q14_regular.frames.tres", 4],
}
## The playtest 06 cast (docs/pt06/README.md).
const PT06: String = "res://assets/sprites/pt06/"
const TOWNSFOLK: String = "res://assets/characters/townsfolk/%s_frames.tres"
const ART: String = "res://assets/environment/whitestone/"
const PT06_STREET: String = "res://assets/environment/pt06/street/"
## Alex's Adler B32: the brothers' car, parked, driven and arriving. Other
## drivers (and the car Pippo hides under) keep the generic sedan. Sergio's
## Majima stays his own (assets/vehicles/2002/README.md).
const ALEX_CAR: String = "res://assets/vehicles/2002/alex_coupe_map.png"
const FRAMING: String = "res://data/prologue/street_hockey_framing.tres"

const GROUND_TILES: Dictionary[String, Vector2i] = {
	".": Vector2i(0, 0), "s": Vector2i(1, 0), "a": Vector2i(2, 0), "h": Vector2i(3, 0),
	"B": Vector2i(4, 0), "T": Vector2i(5, 0), "l": Vector2i(0, 5), "R": Vector2i(1, 5),
	"L": Vector2i(2, 5), "v": Vector2i(3, 5), "z": Vector2i(4, 5), "p": Vector2i(5, 5),
	"c": Vector2i(0, 8), "d": Vector2i(3, 8),
}
const FLOOR: Vector2i = Vector2i(0, 8)
const WALL_TOP: Vector2i = Vector2i(0, 6)
const WALL: Vector2i = Vector2i(1, 6)
const WALL_WINDOW: Vector2i = Vector2i(2, 6)
const WOOD: Color = Color(0.5, 0.36, 0.24)
const STEEL: Color = Color(0.6, 0.62, 0.66)
const FABRIC: Color = Color(0.55, 0.2, 0.2)
const INVISIBLE: Color = Color(0, 0, 0, 0)

var _hood: Neighborhood = load(Parts.NEIGHBORHOOD)
var _root: Node2D
var _world: Node2D
var _box: CanvasLayer
var _shop_menu: CanvasLayer
var _player: Node2D
var _ok: bool = true


func _initialize() -> void:
	_west()
	_east()
	_deli()
	_juniper()
	_barber()
	_electronics()
	_apartment()
	_twelfth_road()
	_connector("Whitestone149thSt", "149th", Vector2(14 * TILE, 12 * TILE))
	_connector("WhitestoneClintonvilleSt", "clintonville", Vector2(34 * TILE, 12 * TILE))
	_connector("WhitestoneTwelfthRoadEast", "12th_east", Vector2(56.0, 10 * TILE + 16.0))
	_connector("WhitestoneFourteenthRoad", "14th_road", Vector2(56.0, 53 * TILE + 16.0))
	_connector("WhitestoneTwelfthRoad", "12th_west", Vector2(94 * TILE, 10 * TILE + 16.0))
	_connector("Whitestone150thStNorth", "150th_north", Vector2(27 * TILE, 59 * TILE))
	_connector("WhitestoneTwelfthAvenueEast", "12th_ave_east", Vector2(56.0, 10 * TILE + 16.0))
	_connector("Whitestone149thStNorth", "149th_north", Vector2(14 * TILE, 12 * TILE))
	_connector("WhitestoneClintonvilleStNorth", "clintonville_north", Vector2(34 * TILE, 12 * TILE))
	_life_150th()
	quit(0 if _ok else 1)


# ---- streets -------------------------------------------------------------------------

func _west() -> void:
	var data: Dictionary = _street("WhitestoneWest", WEST_DATA, WEST_ART, false)
	var size: Vector2i = _size(data)
	var right: float = size.x * TILE
	Parts.add_seams(_root, _world, "14th_west")
	_shop_door("DeliDoor", _spot(data, "deli_door"), DELI, &"deli_front")
	_shop_door("BarberDoor", _spot(data, "barber_door"), BARBER, &"barber_front")
	_shop_door("ElectronicsDoor", _spot(data, "electronics_door"), ELECTRONICS, &"electronics_front")
	_player.position = Vector2(right - 56.0, 10 * TILE + 16.0)

	var car_cell: Vector2i = _spot(data, "car")
	var car: Node2D = _car("DiStefanoCar", Vector2(car_cell * TILE) + Vector2(0, 60), true, "the brothers' car", true, ALEX_CAR)
	_gate(car, &"", &"whitestone_car_parked_east")
	Parts.add_spawn(_root, _world, &"car_west", Vector2(car_cell.x * TILE, 10 * TILE + 16.0), Vector2.DOWN)

	_street_prop("Payphone", "props/payphone.png", _cell_base(_spot(data, "payphone")) + Vector2(0, -2), Vector2i(20, 78), 6.0)
	_street_prop("NewsBox", "props/news_box.png", _cell_base(_spot(data, "news_box")) + Vector2(0, -2), Vector2i(13, 44), 6.0)
	_street_prop("Mums1", "props/mums.png", Vector2(66 * TILE, 9 * TILE + 24), Vector2i(14, 28), 0.0)
	_street_prop("Mums2", "props/mums.png", Vector2(75 * TILE, 9 * TILE + 24), Vector2i(14, 28), 0.0)
	_street_prop("Flag1", "props/flag.png", Vector2(84 * TILE + 8, 9 * TILE + 6), Vector2i(4, 52), 0.0)
	_street_prop("Mailbox1", "props/mailbox.png", Vector2(62 * TILE, 10 * TILE + 26), Vector2i(16, 46), 8.0)
	_car("ParkedCar1", Vector2(30 * TILE, 18 * TILE + 28), false, "")
	_car("ParkedCar2", Vector2(80 * TILE, 18 * TILE + 28), false, "")

	# Regulars outside the deli: overheard, never a prompt.
	var a: Node2D = _npc("DeliRegular1", Vector2(34 * TILE, 10 * TILE + 20), "", 2, "PLACEHOLDER regular")
	var b: Node2D = _npc("DeliRegular2", Vector2(35 * TILE + 8, 10 * TILE + 20), "", 6, "PLACEHOLDER regular")
	_chatter("DeliChatter", Rect2(31 * TILE, 9 * TILE, 7 * TILE, 4 * TILE), [a, b], [
		"DeliRegular1: So you're telling me the hat doesn't matter?",
		"DeliRegular2: I'm telling you it's the only thing that matters.",
	])
	_save(WEST)


func _east() -> void:
	var data: Dictionary = _street("WhitestoneEast", EAST_DATA, EAST_ART, true)
	Parts.add_seams(_root, _world, "14th_east")
	_player.position = Vector2(56.0, 10 * TILE + 16.0)
	_shop_door("ApartmentDoor", _spot(data, "apartment_door"), APARTMENT, &"apartment_front")

	# James's bakery front, the landmark of the street hockey shot.
	var bakery: Vector2i = _spot(data, "bakery_front")
	_street_prop("Bakery", "shops/bakery.png", Vector2(bakery.x * TILE, (bakery.y + 1) * TILE), Vector2i(0, 224), 0.0)
	_callback(Vector2(bakery.x * TILE + 28.0, (bakery.y + 1) * TILE) - (load(FRAMING) as StreetHockeyFraming).landmark_offset)

	var car_cell: Vector2i = _spot(data, "car")
	var car: Node2D = _car("DiStefanoCar", Vector2(car_cell * TILE) + Vector2(0, 60), true, "the brothers' car", true, ALEX_CAR)
	_gate(car, &"whitestone_car_parked_east", &"")
	Parts.add_spawn(_root, _world, &"car_east", Vector2(car_cell.x * TILE, 10 * TILE + 16.0), Vector2.DOWN)

	# The lawn chair summit.
	var chairs: Vector2 = _cell_base(_spot(data, "summit_chairs"))
	var guy1: Node2D = _npc("SummitGuy1", chairs + Vector2(-8, -4), D + "whitestone_summit.txt", 0, "PLACEHOLDER retired guy")
	_marker(guy1, &"lawn_chair_summit", [1, 2])
	var guy2: Node2D = _npc("SummitGuy2", chairs + Vector2(32, -4), D + "whitestone_summit_2.txt", 0, "PLACEHOLDER retired guy")
	var guy3: Node2D = _npc("SummitGuy3", chairs + Vector2(72, -4), D + "whitestone_summit_3.txt", 0, "PLACEHOLDER retired guy")
	# Any of the three leads into the one group conversation once it's on.
	for member: Node2D in [guy2, guy3]:
		member.set(&"group_quest", &"lawn_chair_summit")
		member.set(&"group_dialogue_path", D + "whitestone_summit.txt")
	for i: int in 3:
		# The seated figures bring their own chairs; the block stays unseen.
		var chair: Node2D = _prop("LawnChair%d" % (i + 1), Rect2(chairs + Vector2(-20 + i * 40, -6), Vector2(24, 10)), FABRIC, "", false)
		chair.set(&"style", &"lawn_chair")
		chair.visible = false
	_chatter("SummitChatter", Rect2(chairs + Vector2(-96, -32), Vector2(240, 96)), [guy1, guy2, guy3], [
		"SummitGuy1: Guess what time he got in last night.",
		"SummitGuy2: I hear they're looking for guys.",
		"SummitGuy3: Haven't seen him at Mass in a while.",
	])
	var porch: Vector2 = _cell_base(_spot(data, "neighbor_porch"))
	var neighbor: Node2D = _npc("Neighbor", porch + Vector2(0, -4), D + "whitestone_neighbor.txt", 0, "PLACEHOLDER neighbor")
	_marker(neighbor, &"lawn_chair_summit", [0, 3])
	var package: Node2D = _prop("PackageOnPorch", Rect2(porch + Vector2(18, -14), Vector2(14, 10)), WOOD, "package", false)
	_gate(package, &"whitestone_package_delivered", &"")

	# The communion money.
	var kid: Node2D = _npc("CommunionKid", _cell_base(_spot(data, "kid")) + Vector2(0, -4), D + "whitestone_communion_kid.txt", 0, "PLACEHOLDER kid")
	_marker(kid, &"communion_money", [0, 3])
	var mother: Node2D = _npc("CommunionMother", _cell_base(_spot(data, "mother")) + Vector2(0, -4), D + "whitestone_communion_mother.txt", 0, "PLACEHOLDER mother")
	_marker(mother, &"communion_money", [1])

	# The mechanic (improvised weapons) and the jacket on his coat hook.
	_npc("Mechanic", _cell_base(_spot(data, "mechanic")) + Vector2(0, -4), D + "whitestone_mechanic.txt", 0, "PLACEHOLDER mechanic")
	var hook: Vector2 = _cell_base(_spot(data, "coat_hook"))
	_loot("CoatHook", hook + Vector2(0, -6), &"whitestone_coat_hook", "PLACEHOLDER coat hook",
			["res://data/equipment/neighborhood/whitestone_athletic_club_jacket.tres"])

	# Ambient: Wrong Whitestone, bulk pickup, neighbors talking, a car alarm.
	var driver: Node2D = _npc("LostDriver", _cell_base(_spot(data, "lost_driver")) + Vector2(0, 4), D + "whitestone_wrong_whitestone.txt", 4, "PLACEHOLDER lost guy")
	_gate(driver, &"", &"amb_wrong_whitestone_done", false)
	var pickup: Vector2 = _cell_base(_spot(data, "bulk_pickup"))
	_npc("SanitationCrew", pickup + Vector2(0, 4), D + "whitestone_bulk_pickup.txt", 4, "PLACEHOLDER sanitation crew")
	_prop("CurbCouch", Rect2(pickup + Vector2(24, -18), Vector2(56, 22)), FABRIC, "couch (bulk pickup)", true).set(&"style", &"couch")
	var chat: Vector2 = _cell_base(_spot(data, "neighbors_chat"))
	var n1: Node2D = _npc("NeighborA", chat + Vector2(-20, 4), "", 2, "PLACEHOLDER neighbor")
	var n2: Node2D = _npc("NeighborB", chat + Vector2(20, 4), "", 6, "PLACEHOLDER neighbor")
	_chatter("NeighborsChatter", Rect2(chat + Vector2(-112, -64), Vector2(224, 128)), [n1, n2], [
		"NeighborA: You make a left where the old video store was.",
		"NeighborB: No, no. You make a left where the video store was.",
	])
	var alarm_cell: Vector2i = _spot(data, "alarm_car")
	var alarm_car: Node2D = _car("AlarmCar", Vector2(alarm_cell * TILE) + Vector2(0, 28), false, "")
	var alarm := Area2D.new()
	alarm.set_script(load(ALARM_SCRIPT))
	alarm.name = "Alarm"
	Parts.own(_root, alarm_car, alarm)
	_box_shape(alarm, Rect2(-80, -72, 160, 96))
	_street_prop("Mums1", "props/mums.png", Vector2(64 * TILE, 9 * TILE + 24), Vector2i(14, 28), 0.0)
	_street_prop("Flag1", "props/flag.png", Vector2(13 * TILE, 9 * TILE + 6), Vector2i(4, 52), 0.0)
	_street_prop("Mailbox1", "props/mailbox.png", Vector2(46 * TILE + 16, 10 * TILE + 26), Vector2i(16, 46), 8.0)
	_car("ParkedCar1", Vector2(68 * TILE, 18 * TILE + 28), false, "")
	_save(EAST)


## The 2002 street hockey shot, built hidden; [CarCallback] stages it.
func _callback(anchor: Vector2) -> void:
	var node := Node2D.new()
	node.set_script(load(CALLBACK_SCRIPT))
	node.name = "CarCallback"
	node.position = anchor
	node.set(&"anchor", anchor)
	Parts.own(_root, _world, node)
	node.unique_name_in_owner = true
	node.y_sort_enabled = true
	var goal: Node2D = (load(BLOCK_SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	goal.set_script(load(STORY_PROP))
	goal.name = "Goal"
	goal.set(&"size", Vector2(48, 20))
	goal.set(&"color", Color(0.85, 0.2, 0.2))
	goal.set(&"label_text", "PLACEHOLDER hockey goal")
	goal.set(&"solid", false)
	Parts.own(_root, node, goal)
	for kid_name: String in ["StickKid", "Goalie"]:
		var kid: Node2D = Parts.add_npc(_root, node, kid_name, Vector2.ZERO, "", _box)
		var hockey_cast := "stick_kid" if kid_name == "StickKid" else "goalie"
		kid.set(&"frames", load("res://assets/characters/prologue/" + hockey_cast + "_frames.tres"))
	var car := Sprite2D.new()
	car.name = "Car"
	car.texture = load(ALEX_CAR)
	car.rotation = -PI / 2.0
	car.scale = Vector2.ONE * MapScale.VEHICLE
	car.z_index = 1
	Parts.own(_root, node, car)
	var point := Marker2D.new()
	point.name = "CameraPoint"
	Parts.own(_root, node, point)


func _street(root_name: String, data_path: String, art_path: String, is_east: bool, script_path: String = STREET_SCRIPT) -> Dictionary:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(data_path))
	var size: Vector2i = _size(data)
	_begin(root_name, script_path, size)
	_root.set(&"music_cue", &"150th_street")
	if script_path == STREET_SCRIPT:
		_root.set(&"is_east", is_east)
	var tile_set: TileSet = load("res://assets/placeholder/tiles/street_tiles.tres")
	var ground: TileMapLayer = _root.get_node(^"Ground")
	var rows: Array = data["ground"]
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			ground.set_cell(Vector2i(x, y), SOURCE, GROUND_TILES[row[x]])
	var solids := TileMapLayer.new()
	solids.name = "Buildings"
	solids.tile_set = tile_set
	solids.y_sort_enabled = true
	Parts.own(_root, _world, solids)
	for entry: Array in data["solids"]:
		solids.set_cell(Vector2i(int(entry[0]), int(entry[1])), SOURCE, Vector2i(int(entry[2]), int(entry[3])))
	solids.set_script(load("res://src/world/covered_tile_layer.gd"))
	var covered: Array[Rect2i] = [Rect2i(Vector2i.ZERO, size)]
	solids.set(&"covered_rects", covered)
	var art: Node2D = (load(art_path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	Parts.own(_root, _world, art)
	_finish_level(size)
	_labels(data["labels"])
	return data


## A door in a south-facing front at [param cell]: walk up into it.
func _shop_door(door_name: String, cell: Vector2i, level: String, spawn_id: StringName) -> void:
	var wall_bottom: float = (cell.y + 1) * TILE
	Parts.add_door(_root, _world, door_name, Rect2(cell.x * TILE + 4.0, wall_bottom, TILE - 8.0, 4.0), level, &"entrance")
	Parts.add_spawn(_root, _world, spawn_id, Vector2(cell.x * TILE + TILE / 2.0, wall_bottom + 24.0), Vector2.DOWN)
	_street_prop(door_name + "Art", "modules/door.png", Vector2(cell.x * TILE + TILE / 2.0, wall_bottom), Vector2i(18, 76), 0.0)


## 12th Avenue, 149th to 150th Street: Substory #01, Pinche Gato (Scenes 1, 3,
## 4 and 6). Mrs. Russo's house on the north side, a driveway with a parked
## car on the south. The east edge walks onto 150th Street.
func _twelfth_road() -> void:
	var data: Dictionary = _street("WhitestoneTwelfthAvenueWest", TWELFTH_DATA, TWELFTH_ART, false, ROOM_SCRIPT)
	var size: Vector2i = _size(data)
	var right: float = size.x * TILE
	Parts.add_seams(_root, _world, "12th_ave_west")
	var arrive := Vector2(right - 56.0, 10 * TILE + 16.0)
	_player.position = arrive
	_world.get_node(^"Alex").position = arrive + Vector2(40, 0)

	# Mrs. Russo, in front of her house, and Pippo's spot beside her once he is home.
	var house: Vector2 = _cell_base(_spot(data, "russo_house"))
	var russo: Node2D = _npc("MrsRusso", house + Vector2(0, -4), D + "pinche_gato_russo.txt", 0, "PLACEHOLDER Mrs. Russo")
	_marker(russo, PG_QUEST, [0, 6])
	var pippo_home: Node2D = _pet("PippoHome", house + Vector2(44, -2), D + "pinche_gato_pippo_home.txt", "Pet", ["idle", "tail"])
	# Beside her from the moment he's handed over; completed saves predate that
	# flag, so the finished quest shows him too.
	_gate(pippo_home, &"pg_pippo_home", &"")
	pippo_home.get_node(^"FlagGate").set(&"or_show_if", &"quest_substory_01_pinche_gato_done")

	# The driveway: the parked car, the two men, the old man, and Pippo under it.
	var car_base: Vector2 = _cell_base(_spot(data, "driveway_car"))
	var driveway_car: Node2D = _car("DrivewayCar", car_base, false, "parked car (stock rims)", false)
	# Nose toward the yard. Keep the front bumper beside Pippo.
	var driveway_art: Sprite2D = driveway_car.get_node(^"Art")
	driveway_art.texture = load("res://assets/pt08/drive.png")
	driveway_art.rotation = 0.0
	driveway_art.scale = Vector2.ONE
	driveway_art.position = Vector2(0, -67)
	driveway_car.set(&"size", Vector2(92, 113))
	driveway_car.set(&"footprint_height", 113.0)
	var men: Vector2 = car_base
	var man1: Node2D = _npc("ToughGuy1", men + Vector2(-126, -26), D + "pinche_gato_driveway.txt", 6, "PLACEHOLDER tough guy (Man 1)")
	var man2: Node2D = _npc("ToughGuy2", men + Vector2(126, -26), D + "pinche_gato_driveway.txt", 2, "PLACEHOLDER tough guy (Man 2)")
	# After the fight they run round the car to the street and off toward
	# 150th Street (ToughGuyExit): the east edge is the way out of the map.
	var street_y: float = 20.0 * TILE + 24.0
	var man_bases: Array[Node2D] = [man1, man2]
	for i: int in man_bases.size():
		var man: Node2D = man_bases[i]
		_marker(man, PG_QUEST, [2])
		var exit := Node.new()
		exit.set_script(load(EXIT_SCRIPT))
		exit.name = "Exit"
		var lane: float = street_y + 16.0 * i
		exit.set(&"route", PackedVector2Array([Vector2(man.position.x, lane), Vector2(right + 48.0, lane)]))
		Parts.own(_root, man, exit)
		exit.set(&"dialogue_box", _box)
	# In the backyard behind the driveway from the first visit, watching the
	# car past the open gate; he walks round it when he speaks up
	# (pinche_gato_pippo.txt) and is there from then on.
	var yard: Vector2 = car_base + Vector2(16, 109)
	_street_prop("BackyardGate", PT06_STREET + "gate.png", car_base + Vector2(88, 102), Vector2i(40, 80), 0.0)
	var old_man: Node2D = _npc("OldMan", yard, D + "pinche_gato_old_man.txt", 5, "PLACEHOLDER old man")
	var walk := Node.new()
	walk.set_script(load(WALK_SCRIPT))
	walk.name = "WalkOver"
	walk.set(&"event", &"pg_old_man_walks_over")
	walk.set(&"via", PackedVector2Array([Vector2(yard.x, car_base.y + 44.0), car_base + Vector2(106, 44)]))
	walk.set(&"to", car_base + Vector2(106, 16))
	walk.set(&"facing_after", 4)
	Parts.own(_root, old_man, walk)
	walk.set(&"dialogue_box", _box)
	var pippo: Node2D = _pet("PippoUnderTheCar", car_base + Vector2(-30, 12), D + "pinche_gato_pippo.txt", "Check", ["crouch"])
	_gate(pippo, &"pg_after_fight_seen", &"pg_rescued")
	var pippo_marker := Node2D.new()
	pippo_marker.set_script(load(MARKER_SCRIPT))
	pippo_marker.name = "QuestMarker"
	pippo_marker.set(&"quest_id", PG_QUEST)
	pippo_marker.set(&"stages", [3, 5] as Array[int])
	# Above the roof of the car.
	pippo_marker.set(&"height", 146.0)
	Parts.own(_root, pippo, pippo_marker)

	# A meow as Sergio walks past, once, while he is on the pizza man's lead.
	var meow := Area2D.new()
	meow.set_script(load(MEOW_SCRIPT))
	meow.name = "MeowZone"
	meow.position = Vector2(car_base.x, 21 * TILE)
	Parts.own(_root, _world, meow)
	_box_shape(meow, Rect2(-176, -96, 352, 192))

	# Street dressing.
	_street_prop("Mailbox1", "props/mailbox.png", Vector2(60 * TILE, 10 * TILE + 26), Vector2i(16, 46), 8.0)
	_street_prop("Mums1", "props/mums.png", Vector2(62 * TILE, 9 * TILE + 24), Vector2i(14, 28), 0.0)
	_street_prop("Flag1", "props/flag.png", Vector2(66 * TILE + 8, 9 * TILE + 6), Vector2i(4, 52), 0.0)
	_loops("12th_ave_west")
	_save(TWELFTH)


## A street that joins the main maps, all from its blockout: ground,
## houses, seams, the odd parked car and whoever is out ([method _loops]).
func _connector(root_name: String, map_id: String, start: Vector2) -> void:
	var entry: Dictionary = _hood.maps[map_id]
	var blockout: String = entry["blockout"]
	var data: Dictionary = _street(root_name, "res://tools/data/%s_blockout.json" % blockout, DIR + blockout + "_art.tscn", false, ROOM_SCRIPT)
	Parts.add_seams(_root, _world, map_id)
	_player.position = start
	_world.get_node(^"Alex").position = start + Vector2(0, -40)
	var spots: Dictionary = data["spots"]
	for spot: String in spots:
		var cell: Vector2i = _spot(data, spot)
		if spot.begins_with("parked_car"):
			# Along the kerb: nose in line with whichever street it's on.
			if map_id.begins_with("149th") or map_id.begins_with("clintonville"):
				_parked_north_south(spot.to_pascal_case(), Vector2(cell * TILE) + Vector2(16, 0), 1.0 if map_id.begins_with("149th") else -1.0)
			else:
				_car(spot.to_pascal_case(), Vector2(cell.x * TILE, cell.y * TILE + 28), false, "")
		elif spot == "mailbox":
			_street_prop("Mailbox1", "props/mailbox.png", Vector2(cell * TILE) + Vector2(16, 26), Vector2i(16, 46), 8.0)
		elif spot == "mums":
			_street_prop("Mums1", "props/mums.png", Vector2(cell * TILE) + Vector2(16, 24), Vector2i(14, 28), 0.0)
		elif spot == "flag":
			_street_prop("Flag1", "props/flag.png", Vector2(cell * TILE) + Vector2(8, 6), Vector2i(4, 52), 0.0)
	_loops(map_id)
	_save(entry["scene"] as String)


## James's sedan as drawn, parked along a north-south street, hugging the
## kerb on [param side] (1 east, -1 west).
func _parked_north_south(car_name: String, at: Vector2, side: float) -> void:
	# The footprint and the art grow together, keeping the kerb edge.
	var footprint: Vector2 = Vector2(64, 112) * MapScale.VEHICLE
	var middle: float = at.x + side * 18.0 - side * 36.0 * MapScale.VEHICLE
	var car: Node2D = _prop(car_name, Rect2(Vector2(middle - footprint.x / 2.0, at.y - footprint.y), footprint), INVISIBLE, "", true)
	var sprite := Sprite2D.new()
	sprite.name = "Art"
	sprite.texture = load(ART + "props/sedan.png")
	sprite.position = Vector2(0, -60) * MapScale.VEHICLE
	sprite.scale = Vector2.ONE * MapScale.VEHICLE
	Parts.own(_root, car, sprite)


# ---- rooms ---------------------------------------------------------------------------

func _deli() -> void:
	var size := Vector2i(14, 10)
	_room("WhitestoneDeli", size, WEST, &"deli_front")
	_deli_room()
	var counter: Node2D = _npc("Counter", Vector2(4 * TILE, 6 * TILE - Parts.COUNTER_APRON - Parts.CLERK_BEHIND), D + "whitestone_deli_counter.txt", 0, "PLACEHOLDER counter guy", 32.0)
	counter.set(&"shop", load("res://data/shops/whitestone_deli.tres"))
	counter.set(&"shop_menu", _shop_menu)
	_save(DELI)


## A deli's counter, case and coffee urn, painted.
func _deli_room(room: String = "deli") -> void:
	_block("CounterTop", Vector2(4 * TILE, 6 * TILE - Parts.COUNTER_APRON), Vector2(6 * TILE, 40), 24.0, WOOD, &"counter")
	Parts.add_counter_apron(_root, _world, Vector2(4 * TILE, 6 * TILE - Parts.COUNTER_APRON), 6 * TILE)
	_block("DeliCase", Vector2(10.5 * TILE, 3 * TILE + 24), Vector2(5 * TILE, 24), 24.0, Color(0.75, 0.85, 0.9), &"deli_case")
	_prop("CoffeeUrn", Rect2(Vector2(1.5 * TILE, 5 * TILE - 30), Vector2(20, 30)), STEEL, "coffee urn", true).set(&"style", &"urn")
	Parts.add_scaled_shop(_root, _world, room, {"prop_0": "CounterTop", "prop_1": "DeliCase", "prop_2": "CoffeeUrn"})


## Juniper Valley Deli and Grill (James, playtest 06), on the northeast corner
## of 150th Street and 12th Road.
func _juniper() -> void:
	var size := Vector2i(14, 10)
	_room("WhitestoneJuniperValley", size, STREET_150TH, &"juniper_front")
	_deli_room("juniper_valley")
	var counter: Node2D = _npc("Counter", Vector2(4 * TILE, 6 * TILE - Parts.COUNTER_APRON - Parts.CLERK_BEHIND), D + "whitestone_juniper_counter.txt", 0, "Juniper Valley counter man", 32.0)
	counter.set(&"frames", load(PT06 + "juniper_counter.frames.tres"))
	counter.set(&"shop", load("res://data/shops/juniper_valley.tres"))
	counter.set(&"shop_menu", _shop_menu)
	_save(JUNIPER)


func _barber() -> void:
	var size := Vector2i(12, 10)
	_room("WhitestoneBarber", size, WEST, &"barber_front")
	var visit: Array[StringName] = [&"barber_heard_this_visit"]
	_root.set(&"visit_flags", visit)
	for i: int in 3:
		_block("Chair%d" % (i + 1), Vector2((3 + i * 3) * TILE, 5 * TILE), Vector2(28, 28), 20.0, FABRIC, &"barber_chair")
	_block("Mirror", Vector2(6 * TILE, 3 * TILE + 8), Vector2(9 * TILE, 8), 8.0, Color(0.8, 0.9, 0.95), &"mirror")
	var barber: Node2D = _npc("Barber", Vector2(4.5 * TILE, 5 * TILE + 20), D + "whitestone_barber.txt", 0, "PLACEHOLDER barber")
	_marker(barber, &"barbers_story", [0, 1, 2])
	Parts.add_scaled_shop(_root, _world, "barber_shop", {"prop_0": "Mirror", "prop_1": "Chair1", "prop_2": "Chair2", "prop_3": "Chair3"})
	_save(BARBER)


func _electronics() -> void:
	var size := Vector2i(12, 10)
	_room("WhitestoneElectronics", size, WEST, &"electronics_front")
	_block("CounterTop", Vector2(4 * TILE, 6 * TILE - Parts.COUNTER_APRON), Vector2(6 * TILE, 40), 24.0, WOOD, &"counter")
	Parts.add_counter_apron(_root, _world, Vector2(4 * TILE, 6 * TILE - Parts.COUNTER_APRON), 6 * TILE)
	_block("Shelves", Vector2(9.5 * TILE, 3 * TILE + 24), Vector2(4 * TILE, 24), 24.0, Color(0.4, 0.4, 0.45), &"tv_shelf")
	var clerk: Node2D = _npc("Clerk", Vector2(4 * TILE, 6 * TILE - Parts.COUNTER_APRON - Parts.CLERK_BEHIND), D + "whitestone_electronics_clerk.txt", 0, "PLACEHOLDER clerk", 32.0)
	clerk.set(&"shop", load("res://data/shops/templates/electronics.tres"))
	clerk.set(&"shop_menu", _shop_menu)
	_marker(clerk, &"communion_money", [2])
	Parts.add_scaled_shop(_root, _world, "electronics_shop", {"prop_0": "CounterTop", "prop_1": "Shelves"})
	_save(ELECTRONICS)


## The Morales apartment in 2002 (STORY_BIBLE.md: "let him go back to the
## apartment"). Hall closet, the crucifix, the kitchen where his father
## stood. Where its door belongs on 14th Avenue is James's call.
func _apartment() -> void:
	var size := Vector2i(16, 12)
	_room("MoralesApartment2002", size, EAST, &"apartment_front", APARTMENT_SCRIPT)
	_block("KitchenCounter", Vector2(12 * TILE, 3 * TILE + 24), Vector2(6 * TILE, 24), 24.0, Color(0.85, 0.85, 0.82), &"cabinets")
	_block("KitchenTable", Vector2(11 * TILE, 7 * TILE), Vector2(3 * TILE, 40), 30.0, WOOD, &"table")
	_block("HallWall", Vector2(6.5 * TILE, 7 * TILE), Vector2(16, 4 * TILE), 4 * TILE, Color(0.55, 0.5, 0.45), &"partition")
	_prop("TV", Rect2(Vector2(454, 5 * TILE), Vector2(32, 24)), Color(0.15, 0.15, 0.2), "TV", true, true).set(&"style", &"tv_shelf")
	_loot("HallCloset", Vector2(2 * TILE, 4 * TILE), &"morales_hall_closet", "hall closet", [
		"res://data/equipment/neighborhood/jhs_194_gym_shirt.tres",
		"res://data/equipment/neighborhood/plastic_couch_cover.tres",
		"res://data/keepsakes/the_good_towels.tres",
	])
	_loot("Crucifix", Vector2(4.5 * TILE, 3 * TILE + 8), &"morales_crucifix_palm", "crucifix",
			["res://data/keepsakes/last_years_palm.tres"])
	# Where his father stood (FathersHandsMemory.FATHER_SPOT's place in the
	# kitchen). Walking onto it starts the memory once it's unlocked.
	_zone("FatherSpot", Rect2(Vector2(12 * TILE, 5 * TILE), Vector2(32, 28)))
	Parts.add_spawn(_root, _world, &"from_memory", Vector2(10 * TILE, 5 * TILE + 16), Vector2.DOWN)
	# Sergio's personal story (PLACEHOLDER until it's written, ADR 0020):
	# the last story requirement for His Father's Hands.
	var story: Node2D = _npc("PersonalStory", Vector2(3 * TILE, 8 * TILE), D + "whitestone_sergio_story.txt", 0,
			"PLACEHOLDER Sergio's personal story")
	_marker(story, &"sergio_personal_story", [0])
	_paint_apartment()
	_save(APARTMENT)


## The painted apartment at people size (docs/pt06, docs/production/scale.md):
## floor and walls, the surround, and each prop on its base in rooms.json.
## The blocks take the painted footprints; the things you check stay where
## the story put them.
func _paint_apartment() -> void:
	var blocks: Dictionary[String, String] = {"counter": "KitchenCounter", "partition": "HallWall", "table": "KitchenTable"}
	var props: Dictionary[String, String] = {"tv": "TV", "closet": "HallCloset", "crucifix": "Crucifix"}
	Parts.add_scaled_shop(_root, _world, "apartment", blocks, props.keys())
	for id: String in props:
		var piece: Dictionary = Parts.scaled_piece("apartment", id)
		var prop: StoryProp = _world.get_node(NodePath(props[id])) as StoryProp
		var art: Texture2D = load(Parts.SCALED_ART % ["apartment", id])
		prop.art = art
		prop.art_rect = Rect2(Vector2(piece["base"][0] - piece["pivot"][0], piece["base"][1] - piece["pivot"][1]) - prop.position, art.get_size())


# ---- 150th Street --------------------------------------------------------------------

## The Q14 stop and the seams onto the neighboring maps, instanced into the
## 150th Street level by tools/build_150th_street.gd.
func _life_150th() -> void:
	_root = Node2D.new()
	_root.name = "WhitestoneLife"
	_root.y_sort_enabled = true
	_world = _root
	_box = null
	Parts.add_seams(_root, _root, "150th")

	# Substory #01 (Scene 2): the man eating a slice outside Jimmy's Pizza,
	# the pizzeria on this sidewalk. Only there once Mrs. Russo has asked.
	var cast := Node2D.new()
	cast.set_script(load(CAST_SCRIPT))
	cast.name = "PincheGatoCast"
	cast.y_sort_enabled = true
	Parts.own(_root, _root, cast)
	_world = cast
	var slice_man: Node2D = _npc("PizzaMan", Vector2(910, 1736), D + "pinche_gato_pizza_man.txt", 4, "PLACEHOLDER man with a slice")
	_marker(slice_man, PG_QUEST, [1])
	_gate(slice_man, PG_STAGE_FLAG, &"")
	var walk_off := Node.new()
	walk_off.set_script(load(WALK_OFF_SCRIPT))
	walk_off.name = "WalkOff"
	Parts.own(_root, slice_man, walk_off)
	_world = _root

	# The 150th Street stop south of 14th Avenue (OSM bus stop at 912, 2520).
	var stop := Node2D.new()
	stop.set_script(load(Q14_SCRIPT))
	stop.name = "Q14Stop"
	stop.y_sort_enabled = true
	Parts.own(_root, _root, stop)
	_world = stop
	# On the sidewalk by the pole, looking up 150th Street for the bus.
	var woman: Node2D = _npc("Q14Woman", Vector2(886, 2546), D + "whitestone_q14_woman.txt", 0, "PLACEHOLDER older woman")
	_gate(woman, &"", &"amb_q14_lift_ready", false)
	# Pulled up at the kerb just past the stop; she leans over to ask.
	_parked_north_south("Q14WomansCar", Vector2(936, 2760), -1.0)
	var car: Node2D = _world.get_node(^"Q14WomansCar")
	_gate(car, &"amb_q14_lift_ready", &"")
	var driver: Node2D = _npc("Q14WomanInCar", Vector2(904, 2690), D + "whitestone_q14_woman.txt", 2, "PLACEHOLDER older woman (in her car)")
	driver.set(&"dialogue_section", &"lift")
	_gate(driver, &"amb_q14_lift_ready", &"")
	_world = _root
	_loops("150th")
	_save(LIFE)


# ---- street loops (playtest 06) ----------------------------------------------------------

## Small things going on along the quieter blocks: who, where they are on this
## map and what they do there, by stage (StreetLoop). One person's spots share
## an id, each busy in its own stage, so nobody is on two streets at once.
func _loops(map_id: String) -> void:
	var bagging: Array = [
		{"cels": ["pose_sweeper:0", "pose_sweeper:1"], "seconds": 6.0, "fps": 2.0, "sound": &"leaves"},
		{"cels": ["pose_sweeper:1"], "seconds": 2.0},
		{"cels": ["pose_sweeper:2"], "seconds": 7.0},
	]
	var shifting: Array = [
		{"cels": ["pose_exit:0"], "seconds": 10.0, "sound": &"vehicle"},
		{"cels": ["idle_e:0"], "seconds": 1.2},
		{"cels": ["pose_exit:0"], "seconds": 4.0, "west": true},
	]
	var chasing: Array = [
		{"cels": ["pose_exit:0"], "seconds": 2.4},
		{"cels": ["pose_ball_kid:0"], "seconds": 1.4, "to": Vector2(120, 0)},
		{"cels": ["idle_e:0"], "seconds": 1.0},
		{"cels": ["pose_exit:0"], "seconds": 1.8, "west": true},
		{"cels": ["pose_ball_kid:0"], "seconds": 1.4, "to": Vector2.ZERO, "west": true},
	]
	var sniffing: Array = [
		{"cels": ["walk_e:0", "walk_e:1"], "seconds": 2.4, "to": Vector2(110, 0), "fps": 8.0},
		{"cels": ["pose_sniff:0", "pose_sniff:1", "pose_sniff:2"], "seconds": 3.2},
		{"cels": ["idle_e:0"], "seconds": 1.8},
		{"cels": ["walk_w:0", "walk_w:1"], "seconds": 2.4, "to": Vector2.ZERO, "fps": 8.0},
		{"cels": ["idle_w:0"], "seconds": 2.6},
	]
	var bags: Array = [
		{"cels": ["pose_neighbor:0"], "seconds": 4.0},
		{"cels": ["idle_e:0"], "seconds": 1.6},
	]
	var lunch: Array = [{"cels": ["pose_exit:0"], "seconds": 5.0}, {"cels": ["pose_exit:0"], "seconds": 3.0, "west": true}]
	match map_id:
		"150th":
			_loop("JuniperDelivery", &"delivery", "delivery", Vector2(1470, 184), [[
				{"cels": ["idle_e:0"], "seconds": 3.0, "west": true},
				{"cels": ["pose_delivery:0", "pose_delivery:1"], "seconds": 3.6, "to": Vector2(-230, 0), "west": true, "fps": 5.0},
				{"cels": ["idle_e:0"], "seconds": 0.6, "to": Vector2(-230, -14), "west": true, "sound": &"shop_bell"},
				{"cels": ["idle_e:0"], "seconds": 7.0, "hidden": true},
				{"cels": ["pose_exit:0"], "seconds": 0.5, "to": Vector2(-230, 0), "sound": &"shop_bell"},
				{"cels": ["pose_exit:0"], "seconds": 3.6, "to": Vector2.ZERO},
			], [
				{"cels": ["idle_e:0"], "seconds": 5.0, "to": Vector2(-20, 0)},
				{"cels": ["idle_e:0"], "seconds": 3.0, "to": Vector2(-20, 0), "west": true},
			]])
			_car("DeliveryCar", Vector2(1560, 286), false, "", false)
			_loop("JuniperLunch", &"groceries", "neighbor", Vector2(1360, 180), [[], lunch, []], true)
			_loop("Q14Rider", &"groceries", "neighbor", Vector2(886, 2608), [[], [], lunch], true)
			_loop("Q14Kid", &"ball_kid", "ball_kid", Vector2(886, 2606), [shifting, [], [], []], true)
		"12th_west":
			_loop("Sweeper", &"sweeper", "sweeper", Vector2(1424, 316), [bagging, [], []], true)
			_loop_prop("BaggedLeaves", &"sweeper", "leaves", Vector2(1476, 318), Vector2i(28, 54), [1, 2])
		"12th_ave_west":
			_loop("Sweeper", &"sweeper", "sweeper", Vector2(1232, 316), [[], bagging, []], true)
			_loop_prop("BaggedLeaves", &"sweeper", "leaves", Vector2(1284, 318), Vector2i(28, 54), [2])
		"clintonville_north":
			_loop("Sweeper", &"sweeper", "sweeper", Vector2(944, 372), [[], [], bagging], true)
			_loop_prop("BaggedLeaves", &"sweeper", "leaves", Vector2(1000, 374), Vector2i(28, 54), [0])
		"12th_east":
			Parts.add_feet(_root, _world, "OpenTrunkFeet", Rect2(1132, 286, 104, 28))
			_street_prop("OpenTrunk", PT06_STREET + "trunk.png", Vector2(1184, 314), Vector2i(55, 90), 0.0)
			_loop("Groceries", &"groceries", "neighbor", Vector2(1264, 316), [bags, [], []], true)
		"12th_ave_east":
			_loop("PorchCoat", &"porch", "porch_coat", Vector2(1430, 312), [[
				{"cels": ["pose_talk:0", "pose_talk:1", "pose_talk:2", "pose_talk:3", "pose_talk:4"], "seconds": 5.0, "fps": 2.2},
				{"cels": ["pose_listen:0", "pose_listen:1", "pose_listen:2"], "seconds": 5.0, "fps": 1.6},
			], [
				{"cels": ["idle_e:0"], "seconds": 4.0, "to": Vector2(150, 0)},
				{"cels": ["pose_listen:0", "pose_listen:1"], "seconds": 4.0, "to": Vector2(150, 0), "fps": 1.0},
			]], true)
			_loop("PorchPaper", &"porch", "porch_paper", Vector2(1512, 314), [[
				{"cels": ["pose_listen:0", "pose_listen:1"], "seconds": 5.0, "fps": 1.6},
				{"cels": ["pose_reply:0", "pose_reply:1", "pose_reply:2", "pose_reply:3"], "seconds": 5.0, "fps": 2.0},
			], []], true)
		"149th":
			_street_prop("YardGate", PT06_STREET + "gate.png", Vector2(1010, 372), Vector2i(40, 80), 0.0)
			_loop("FenceDog", &"fence_dog", "fence_terrier", Vector2(848, 380), [sniffing, [], []])
		"149th_north":
			_street_prop("YardGate", PT06_STREET + "gate.png", Vector2(1030, 404), Vector2i(40, 80), 0.0)
			_loop("FenceDog", &"fence_dog", "fence_terrier", Vector2(866, 412), [[], sniffing, []])
		"14th_road":
			_street_prop("YardGate", PT06_STREET + "gate.png", Vector2(2430, 1694), Vector2i(40, 80), 0.0)
			_loop("FenceDog", &"fence_dog", "fence_terrier", Vector2(2266, 1702), [[], [], sniffing])
			_loop("BallKid", &"ball_kid", "ball_kid", Vector2(1660, 1698), [[], chasing, [], []])
		"clintonville":
			_loop("BallKid", &"ball_kid", "ball_kid", Vector2(860, 372), [[], [], chasing, []])
		"150th_north":
			_loop("BallKid", &"ball_kid", "ball_kid", Vector2(1290, 960), [[], [], [], chasing])


func _loop(loop_name: String, id: StringName, actor: String, at: Vector2, stages: Array, solid: bool = false) -> void:
	var loop := Node2D.new()
	loop.set_script(load(LOOP_SCRIPT))
	loop.name = loop_name
	loop.position = at
	loop.set(&"id", id)
	loop.set(&"frames", load(PT06 + actor + ".frames.tres"))
	var typed: Array[Array] = []
	typed.assign(stages)
	loop.set(&"stages", typed)
	loop.set(&"solid", solid)
	Parts.own(_root, _world, loop)


## Something a loop leaves behind, out in [param stages] only.
func _loop_prop(prop_name: String, id: StringName, art: String, at: Vector2, base: Vector2i, stages: Array) -> void:
	_street_prop(prop_name, PT06_STREET + art + ".png", at, base, 0.0)
	var prop: Node = _world.get_node(NodePath(prop_name))
	prop.set_meta(&"loop_id", id)
	prop.set_meta(&"loop_stages", stages)


# ---- pieces --------------------------------------------------------------------------

func _begin(root_name: String, script_path: String, size: Vector2i) -> void:
	_root = Node2D.new()
	_root.set_script(load(script_path))
	_root.name = root_name
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = load("res://assets/placeholder/tiles/street_tiles.tres")
	ground.z_index = -10
	Parts.own(_root, _root, ground)
	Parts.add_bounds(_root, Vector2(size * TILE))
	_world = Node2D.new()
	_world.name = "World"
	_world.y_sort_enabled = true
	Parts.own(_root, _root, _world)


func _finish_level(size: Vector2i) -> void:
	_player = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_player.name = "Player"
	Parts.own(_root, _world, _player)
	_player.unique_name_in_owner = true
	Parts.add_follower(_root, _world, _player)
	var camera: GameCamera = (load("res://src/camera/game_camera.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	Parts.own(_root, _root, camera)
	camera.unique_name_in_owner = true
	camera.target = _player
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = size.x * TILE
	camera.limit_bottom = size.y * TILE
	var overlay: CanvasLayer = (load("res://src/debug/debug_overlay.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	Parts.own(_root, _root, overlay)
	overlay.set(&"player", _player)
	_box = Parts.add_dialogue_box(_root, _player)
	_shop_menu = Parts.add_menus(_root, _player)


## A placeholder room like the bodega: back wall with windows, side walls,
## a doorway at the bottom back out to [param street] at [param street_spawn].
func _room(root_name: String, size: Vector2i, street: String, street_spawn: StringName, script_path: String = ROOM_SCRIPT) -> void:
	_begin(root_name, script_path, size)
	var ground: TileMapLayer = _root.get_node(^"Ground")
	var walls := TileMapLayer.new()
	walls.name = "Buildings"
	walls.tile_set = ground.tile_set
	walls.y_sort_enabled = true
	Parts.own(_root, _world, walls)
	var door_columns: Array[int] = [size.x / 2 - 1, size.x / 2]
	for y: int in size.y:
		for x: int in size.x:
			var cell := Vector2i(x, y)
			ground.set_cell(cell, SOURCE, FLOOR)
			if y < 3:
				walls.set_cell(cell, SOURCE, WALL_WINDOW if y == 2 and x % 4 == 2 else WALL)
			elif x == 0 or x == size.x - 1 or (y == size.y - 1 and x not in door_columns):
				walls.set_cell(cell, SOURCE, WALL_TOP)
	var door_left: float = door_columns[0] * TILE
	var bottom: float = size.y * TILE
	var look: Array = ROOM_LOOKS[root_name]
	Parts.add_interior_shell(_root, walls, Vector2(size * TILE), door_left, look[0], look[1], look[2])
	Parts.add_door(_root, _world, "ExitDoor", Rect2(door_left, bottom - 12.0, 2 * TILE, 12.0), street, street_spawn)
	var spawn_at := Vector2(door_left + TILE, bottom - 32.0)
	Parts.add_spawn(_root, _world, &"entrance", spawn_at, Vector2.UP)
	_finish_level(size)
	_player.position = spawn_at
	_world.get_node(^"Alex").position = spawn_at + Vector2(0, -40)


func _npc(npc_name: String, at: Vector2, dialogue: String, facing: int, debug_name: String, reach: float = 0.0) -> Node2D:
	var npc: Node2D = Parts.add_npc(_root, _world, npc_name, at, dialogue, _box, reach)
	npc.set(&"start_facing", facing)
	if ACTORS.has(npc_name):
		npc.set(&"start_facing", ACTORS[npc_name][1])
		var actor: String = ACTORS[npc_name][0]
		npc.set(&"frames", load(actor if actor.begins_with("res://") else TOWNSFOLK % actor))
	_debug_name(npc, debug_name)
	return npc


## Who a placeholder figure stands for, shown with the F3 debug labels.
func _debug_name(node: Node2D, text: String) -> void:
	var label := Label.new()
	label.name = "DebugName"
	label.text = text
	label.add_theme_font_size_override(&"font_size", 8)
	label.add_theme_constant_override(&"outline_size", 3)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(120, 12)
	label.position = Vector2(-60, -64)
	label.z_index = 50
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Parts.own(_root, node, label)
	label.add_to_group(&"debug_only", true)


func _marker(node: Node2D, quest: StringName, stages: Array[int]) -> void:
	var marker := Node2D.new()
	marker.set_script(load(MARKER_SCRIPT))
	marker.name = "QuestMarker"
	marker.set(&"quest_id", quest)
	marker.set(&"stages", stages)
	Parts.own(_root, node, marker)


func _gate(node: Node, show_if: StringName, hide_if: StringName, live: bool = true) -> void:
	var gate := Node.new()
	gate.set_script(load(GATE_SCRIPT))
	gate.name = "FlagGate"
	gate.set(&"show_if", show_if)
	gate.set(&"hide_if", hide_if)
	gate.set(&"live", live)
	Parts.own(_root, node, gate)


## A small animal that talks through the level's box (Pippo).
func _pet(pet_name: String, at: Vector2, dialogue: String, verb: String, loop: PackedStringArray) -> Node2D:
	var pet := Node2D.new()
	pet.set_script(load(PET_SCRIPT))
	pet.name = pet_name
	pet.position = at
	pet.set(&"dialogue_path", dialogue)
	pet.set(&"verb", verb)
	Parts.own(_root, _world, pet)
	pet.set(&"dialogue_box", _box)
	var art := Node.new()
	art.set_script(load(PIPPO_ART))
	art.name = "Art"
	Parts.own(_root, pet, art)
	art.set(&"loop", loop)
	return pet


func _chatter(chat_name: String, rect: Rect2, speakers: Array[Node2D], lines: PackedStringArray) -> void:
	var chat := Area2D.new()
	chat.set_script(load(CHATTER_SCRIPT))
	chat.name = chat_name
	chat.position = rect.get_center()
	Parts.own(_root, _world, chat)
	_box_shape(chat, Rect2(-rect.size / 2.0, rect.size))
	chat.set(&"lines", lines)
	var paths: Array[NodePath] = []
	for speaker: Node2D in speakers:
		paths.append(chat.get_path_to(speaker))
	chat.set(&"speakers", paths)


func _box_shape(area: Node, rect: Rect2) -> void:
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	Parts.own(_root, area, shape)


func _zone(zone_name: String, rect: Rect2) -> void:
	var zone := Area2D.new()
	zone.set_script(load(STORY_ZONE))
	zone.name = zone_name
	zone.position = rect.get_center()
	Parts.own(_root, _world, zone)
	zone.unique_name_in_owner = true
	_box_shape(zone, Rect2(-rect.size / 2.0, rect.size))


func _block(block_name: String, at: Vector2, size: Vector2, footprint: float, color: Color, style: StringName = &"") -> void:
	var block: PlaceholderBlock = (load(BLOCK_SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	block.name = block_name
	block.position = at
	block.size = size
	block.footprint_height = footprint
	block.color = color
	block.style = style
	Parts.own(_root, _world, block)


func _prop(prop_name: String, rect: Rect2, color: Color, label: String, solid: bool, interactive: bool = false) -> Node2D:
	var block: Node2D = (load(BLOCK_SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	block.set_script(load(STORY_PROP))
	block.name = prop_name
	block.position = Vector2(rect.get_center().x, rect.end.y)
	block.set(&"size", rect.size)
	block.set(&"footprint_height", rect.size.y)
	block.set(&"color", color)
	block.set(&"label_text", label)
	block.set(&"solid", solid)
	block.set(&"interactive", interactive)
	Parts.own(_root, _world, block)
	block.unique_name_in_owner = true
	return block


## A car parked along 14th Avenue: [param texture] (James's sedan unless
## it's the brothers'), turned to face east. At the
## kerb it stands lower than [param base] by what it grew (MapScale.VEHICLE),
## so it spreads into the road and leaves the sidewalk as wide as it was; in a
## driveway ([param kerb] false) it grows back up the drive instead.
func _car(car_name: String, base: Vector2, interactive: bool, label: String, kerb: bool = true,
		texture: String = ART + "props/sedan.png") -> Node2D:
	if kerb:
		base.y += 56.0 * (MapScale.VEHICLE - 1.0)
	var footprint: Vector2 = Vector2(120, 56) * MapScale.VEHICLE
	var car: Node2D = _prop(car_name, Rect2(base - Vector2(footprint.x / 2.0, footprint.y), footprint), INVISIBLE, label, true, interactive)
	car.set(&"reach", Vector2(220, 160))
	var sprite := Sprite2D.new()
	sprite.name = "Art"
	sprite.texture = load(texture)
	sprite.rotation = -PI / 2.0
	sprite.position = Vector2(0, -30) * MapScale.VEHICLE
	sprite.scale = Vector2.ONE * MapScale.VEHICLE
	Parts.own(_root, car, sprite)
	return car


func _loot(loot_name: String, at: Vector2, loot_id: StringName, label: String, items: Array[String]) -> void:
	var box: Node2D = (load(LOOT_SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	box.name = loot_name
	box.position = at
	box.set(&"loot_id", loot_id)
	box.set(&"label_text", label)
	box.set(&"size", Vector2(28, 28))
	box.set(&"footprint_height", 16.0)
	box.set(&"color", WOOD)
	var contents: Array[ItemData] = []
	for path: String in items:
		contents.append(load(path) as ItemData)
	box.set(&"contents", contents)
	box.set(&"style", &"crucifix" if loot_name == "Crucifix" else &"closet")
	Parts.own(_root, _world, box)


func _street_prop(prop_name: String, texture: String, at: Vector2, base: Vector2i, radius: float) -> void:
	var prop: Node2D = (load(PROP_SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	prop.name = prop_name
	prop.position = at
	prop.set(&"texture", load(texture if texture.begins_with("res://") else ART + texture))
	prop.set(&"base", base)
	prop.set(&"footprint_radius", radius)
	Parts.own(_root, _world, prop)


func _labels(labels: Array) -> void:
	var holder := Node2D.new()
	holder.name = "MapLabels"
	holder.z_index = 50
	Parts.own(_root, _root, holder)
	holder.add_to_group(&"debug_only", true)
	for i: int in labels.size():
		var entry: Dictionary = labels[i]
		var label := Label.new()
		label.name = "Label%d" % (i + 1)
		label.text = String(entry["name"])
		label.position = Vector2(float(entry["x"]) * TILE - 80.0, float(entry["y"]) * TILE - 16.0)
		label.size = Vector2(160.0, 32.0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", 12)
		label.add_theme_constant_override(&"outline_size", 4)
		label.add_theme_color_override(&"font_outline_color", Color.BLACK)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Parts.own(_root, holder, label)


func _size(data: Dictionary) -> Vector2i:
	return Vector2i(int(data["size"][0]), int(data["size"][1]))


func _spot(data: Dictionary, spot_name: String) -> Vector2i:
	var xy: Array = data["spots"][spot_name]
	return Vector2i(int(xy[0]), int(xy[1]))


## The bottom-centre of [param cell]: where a figure standing in it has its feet.
func _cell_base(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * TILE + TILE / 2.0, (cell.y + 1) * TILE - 4.0)


func _save(path: String) -> void:
	var packed := PackedScene.new()
	var err: Error = packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	print("Saved %s: %s" % [path, error_string(err)])
	if err != OK:
		_ok = false
	_root.free()
