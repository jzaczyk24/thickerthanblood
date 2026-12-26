extends SceneTree
## Builds the blocked-out places of the 1990 prologue and the 2002 kitchen.
##
##   godot --headless --path . -s res://tools/build_prologue.gd
##
## Writes src/levels/prologue/*.tscn. Every wall, floor and object is a
## labelled placeholder block standing in for ChatGPT's art; the layouts are
## staging for review, not designs. Overwrites the scenes, so stop using it
## once a room is edited by hand. Each scene's director script (same name,
## .gd) plays its beats; see docs/PROLOGUE.md.

const Parts := preload("res://tools/level_parts.gd")
const DIR: String = "res://src/levels/prologue/"
## James's Before Eleven cast (tools/bake_before_eleven.gd).
const CAST: String = "res://assets/characters/prologue/"
## Before Eleven art rendered at its destination size (same tool).
const DERIVED: String = "res://assets/environment/prologue/derived/"
const PACK: String = "res://assets/environment/prologue/before_eleven/"
const CLEAR: Color = Color(0, 0, 0, 0)
const STORY_PROP: String = "res://src/world/props/story_prop.gd"
const STORY_ZONE: String = "res://src/world/story_zone.gd"
const HAND_TRUCK: String = "res://src/world/props/hand_truck.gd"
## The street hockey reference shared with the 2002 callback.
const FRAMING: String = "res://data/prologue/street_hockey_framing.tres"

const WALL: Color = Color(0.36, 0.33, 0.32)
const GLASS: Color = Color(0.6, 0.8, 0.9, 0.35)
const WOOD: Color = Color(0.5, 0.36, 0.24)
const APPLIANCE: Color = Color(0.85, 0.85, 0.82)
const ROOM: Vector2 = Vector2(640, 360)
## How far the Morales board's art rides above its base, resting.
const BOARD_LIFT: float = 34.0
const MORALES: String = "res://assets/environment/prologue/derived/morales/"
## The Morales kitchen's floor and wall, in the 640 x 360 frame.
const KITCHEN: Rect2 = Rect2(96, 30, 448, 300)
const ENV: String = "res://assets/environment/prologue/"
## James's sheets are vertical pairs of 1182 x 665 rooms.
const SHEET_ROOM: Vector2 = Vector2(1182, 665)

var _root: Node2D
var _world: Node2D
var _ground: Node2D
var _player: Node2D
var _box: Node
var _block_scene: PackedScene


## Furniture in the painted rooms that actors can get behind, traced from the
## backgrounds in room coordinates. Cut from the art itself, never a copy of it.
const DI_STEFANO_TABLE: Array[Vector2] = [Vector2(0, 198), Vector2(7, 197), Vector2(11, 193), Vector2(18, 192), Vector2(27, 195), Vector2(30, 200), Vector2(36, 197), Vector2(45, 200), Vector2(51, 208), Vector2(50, 220), Vector2(45, 221), Vector2(45, 227), Vector2(38, 229), Vector2(38, 235), Vector2(36, 243), Vector2(48, 243), Vector2(50, 226), Vector2(58, 219), Vector2(70, 216), Vector2(88, 216), Vector2(99, 223), Vector2(104, 230), Vector2(105, 240), Vector2(102, 252), Vector2(100, 256), Vector2(101, 258), Vector2(97, 268), Vector2(91, 276), Vector2(87, 281), Vector2(73, 289), Vector2(0, 292)]
const DI_STEFANO_NEAR_CHAIR: Array[Vector2] = [Vector2(90, 285), Vector2(91, 275), Vector2(98, 262), Vector2(109, 256), Vector2(119, 254), Vector2(127, 258), Vector2(123, 272), Vector2(118, 292), Vector2(114, 315), Vector2(116, 323), Vector2(110, 330), Vector2(119, 360), Vector2(108, 360), Vector2(102, 336), Vector2(70, 338), Vector2(55, 360), Vector2(38, 360), Vector2(42, 332), Vector2(39, 326), Vector2(42, 318), Vector2(63, 308), Vector2(90, 308)]
const BAKERY_CASE: Array[Vector2] = [Vector2(316, 144), Vector2(322, 131), Vector2(333, 124), Vector2(350, 119),
	Vector2(362, 126), Vector2(376, 138),
	# The register and the flowers stand on the counter, in front of anyone behind it.
	Vector2(536, 139), Vector2(539, 135), Vector2(539, 119), Vector2(574, 119), Vector2(574, 135), Vector2(576, 139),
	Vector2(587, 139), Vector2(584, 116), Vector2(590, 101), Vector2(624, 101), Vector2(633, 118), Vector2(625, 139),
	Vector2(640, 139), Vector2(640, 200), Vector2(316, 200)]


func _initialize() -> void:
	_block_scene = load("res://src/world/props/placeholder_block.tscn")
	var ok: bool = true
	ok = _morales_house() and ok
	ok = _street() and ok
	ok = _lou_landing() and ok
	ok = _bakery() and ok
	ok = _malba_house() and ok
	ok = _alex_room() and ok
	ok = _sergio_room() and ok
	ok = _fathers_hands_memory() and ok
	quit(0 if ok else 1)


# Interiors use James's fixed-camera backgrounds (assets/environment/prologue,
# README there): each is 640 x 360 room space. The painted room is drawn as
# it is; invisible blocks keep feet on the floor and off the furniture, and
# invisible spots mark what can be used. Placeholder blocks with labels are
# only for objects that move or change and have no overlay art yet.

# --- 1 / The garage: the Morales kitchen -------------------------------------------

func _morales_house() -> bool:
	_begin("MoralesHouse", "morales_house", ROOM, "prologue_1_garage", false, Vector2(330, 280))
	_morales_kitchen()
	# The board rides above its base, at hand height and then on the chairs'
	# seats; morales_house.gd moves the art, not the base, between the two.
	var board: Node2D = _prop("Board", Rect2(149, 180, 112, 8), Color(0.82, 0.68, 0.44), "BOARD", true, true, Vector2(132, 44))
	_art(board, PACK + "props/board.png", Rect2(board.position + Vector2(-56, -BOARD_LIFT), Vector2(112, 9)))
	_painted(_prop("Chair1", Rect2(197, 224, 20, 12), WOOD, "CHAIR", true), "wood_chair")
	_painted(_prop("Chair2", Rect2(269, 224, 20, 12), WOOD, "CHAIR", true), "wood_chair")
	_spot("Shoes", Vector2(470, 214), Vector2(150, 90))
	# Labelled stand-ins until there's art (docs/PROLOGUE.md, missing art).
	_prop("Coffee", Rect2(362, 92, 18, 12), CLEAR, "COFFEE", false)
	_prop("GloriaPlate", Rect2(298, 100, 12, 4), CLEAR, "GLORIA PIZZA PLATE", false)
	_prop("GymShirt", Rect2(474, 162, 14, 12), CLEAR, "JHS 914 GYM SHIRT (MORALES)", false)
	_npc("Dad", Vector2(138, 172), "dad", Direction8.EAST)
	# Low enough that she never covers Dad, who waits above and left of her.
	_npc("Mom", Vector2(414, 262), "mom", Direction8.EAST)
	_zone("YardZone", Rect2(104, 146, 160, 52))
	_zone("GarageZone", Rect2(114, 146, 54, 14))
	_zone("MomZone", Rect2(186, 146, 90, 184))
	# The way out, drawn: the painting has none, and the garage door reads as one.
	var exit := Node2D.new()
	exit.set_script(load("res://src/world/props/exit_cue.gd"))
	exit.name = "FrontDoor"
	exit.position = Vector2(320, KITCHEN.end.y)
	Parts.own(_root, _root, exit)
	exit.unique_name_in_owner = true
	_zone("FrontDoorZone", Rect2(272, KITCHEN.end.y - 24, 96, 24))   # the mat and sill
	_spawn(&"kitchen", Vector2(330, 280), Vector2.LEFT)
	return _save("morales_house")


## The Morales kitchen at people scale (Playtest 06): James's painting laid out
## again by tools/scale/bake_morales_kitchen.py, whose layout these follow.
## Walls 30 px or so past the floor line, so feet can come right up to it.
func _morales_kitchen(tint: Color = Color.WHITE) -> void:
	var art := Sprite2D.new()
	art.name = "Backdrop"
	art.texture = load(MORALES + "room.png")
	art.centered = false
	art.scale = Vector2(0.5, 0.5)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	Parts.own(_root, _ground, art)
	_solid(Rect2(0, 0, 640, 146))                 # back wall, counters, garage door
	_solid(Rect2(0, 0, KITCHEN.position.x, 360))
	_solid(Rect2(KITCHEN.end.x, 0, 640 - KITCHEN.end.x, 360))
	_solid(Rect2(0, KITCHEN.end.y, 640, 360 - KITCHEN.end.y))
	# The dinette, against the back and right walls, and the chair pulled out.
	var table: Node2D = _prop("Table", Rect2(428, 146, 116, 86), CLEAR, "", true)
	table.position.x = 482
	table.set(&"size", Vector2(108, 86))
	_painted(table, "table", tint)
	_painted(_prop("NearChair", Rect2(496, 240, 30, 12), CLEAR, "", true), "near_chair", tint)
	_solid(Rect2(530, 146, 14, 86))


## A piece from the Morales bake, standing on [param prop]'s base. Baked at two
## texels per room pixel.
func _painted(prop: Node2D, piece: String, tint: Color = Color.WHITE) -> void:
	var texture: Texture2D = load(MORALES + piece + ".png")
	var size: Vector2 = texture.get_size() / 2.0
	prop.set(&"art", texture)
	prop.set(&"art_rect", Rect2(Vector2(-size.x / 2.0, -size.y), size))
	prop.set(&"art_modulate", tint)


# --- 2 and 3 / 150th Street, 1990 ----------------------------------------------------------

# James's street (before_eleven/README.md): one painted strip, 1600 x 480, with
# the blockout kept underneath as invisible collision, zones and hotspots.
func _street() -> bool:
	_begin("Street1990", "street_1990", Vector2(1600, 480), "prologue_2_one_flight", true, Vector2(168, 252))
	var art := Sprite2D.new()
	art.name = "StreetArt"
	art.texture = load(DERIVED + "street_1990.png")
	art.centered = false
	Parts.own(_root, _ground, art)
	# The painted back edge of the sidewalk, end to end, so there is no way
	# into the yards and trees between the buildings.
	_solid(Rect2(0, 192, 1600, 32))
	_prop("MoralesHouse", Rect2(40, 40, 248, 184), CLEAR, "", true)
	_prop("LouBuilding", Rect2(336, 40, 304, 184), CLEAR, "", true)
	_zone("LouDoorZone", Rect2(452, 224, 56, 30))
	_prop("BakeryBuilding", Rect2(696, 40, 272, 176), CLEAR, "", true)
	_prop("GlassWest", Rect2(704, 208, 96, 16), CLEAR, "", true)
	_prop("GlassEast", Rect2(864, 208, 96, 16), CLEAR, "", true)
	_prop("BakeryDoor", Rect2(808, 208, 48, 16), CLEAR, "", true)
	# The cart left inside, smaller and dimmed behind the window glass.
	var window: Node2D = _prop("CartInWindow", Rect2(744, 196, 20, 12), CLEAR, "", false)
	var turns := AtlasTexture.new()
	turns.atlas = load(PACK + "props/cart_turns.png")
	turns.region = Rect2(48, 0, 48, 80)
	window.set(&"art", turns)
	window.set(&"art_rect", Rect2(-14, -47, 28, 47))
	window.set(&"art_modulate", Color(0.78, 0.74, 0.66, 0.8))
	window.z_index = -1
	_zone("BakeryDoorZone", Rect2(808, 224, 48, 30))
	_prop("SellerBuilding", Rect2(1200, 40, 240, 184), CLEAR, "", true)
	_art(_prop("Clock", Rect2(1384, 150, 32, 20), CLEAR, "", false), PACK + "props/clock.png")
	_art(_prop("Stereo", Rect2(1356, 236, 36, 22), CLEAR, "", true, true, Vector2(56, 56)), DERIVED + "props/stereo.png")
	_prop("SellerSpot", Rect2(1240, 240, 56, 36), CLEAR, "", false, true, Vector2(72, 72))
	_npc("Seller", Vector2(1312, 222), "seller", Direction8.SOUTH)
	# The sedan, standing where the old trunk and car blocks did: middle x 817,
	# wheels on y 361, at MapScale.VEHICLE.
	var size: Vector2 = Vector2(166, 60) * MapScale.VEHICLE
	var west: float = 817.0 - size.x / 2.0
	var car: Node2D = _prop("Car", Rect2(west + 41, 320, size.x - 41, 40), CLEAR, "", true)
	_art(car, DERIVED + "props/car.png", Rect2(Vector2(west, 361 - size.y), size))
	_prop("Trunk", Rect2(west, 320, 41, 40), CLEAR, "", true, true, Vector2(60, 110))
	_prop("CarDoor", Rect2(804, 306, 48, 12), CLEAR, "", false, true, Vector2(56, 40))
	_npc("Ettore", Vector2(976, 344), "ettore_1990", Direction8.WEST)
	# In the bakery doorway: hidden until he steps out to ask for the cart.
	_npc("Baker", Vector2(832, 222), "baker", Direction8.SOUTH)
	_zone("CarZone", Rect2(west + 10, 262, size.x + 4, 42))
	# Beside the refrigerator, not behind it: he speaks first.
	_npc("Lou", Vector2(442, 246), "lou", Direction8.SOUTH)
	_cart(Vector2(480, 268), 1)
	_street_hockey()
	_spawn(&"morales_front", Vector2(168, 252), Vector2.DOWN)
	_spawn(&"lou_stoop", Vector2(476, 302), Vector2.UP)
	_spawn(&"bakery_front", Vector2(832, 282), Vector2.DOWN)
	return _save("street_1990")


## "Car!" (QUEENS_DEEP_CUTS.md): the street hockey game on the way to the
## bakery, laid out from the shared framing reference, which this also writes.
func _street_hockey() -> void:
	var framing := StreetHockeyFraming.new()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FRAMING.get_base_dir()))
	ResourceSaver.save(framing, FRAMING)
	var goal_at: Vector2 = framing.goal_play()
	_prop("Goal", Rect2(goal_at - Vector2(framing.post_half_width, 10), Vector2(framing.post_half_width * 2.0, 10)),
			Color(0.92, 0.92, 0.95, 0.9), "HOCKEY GOAL", false)
	_spot("PostWest", goal_at + Vector2(-framing.post_half_width, -4), Vector2(26, 26))
	_spot("PostEast", goal_at + Vector2(framing.post_half_width, -4), Vector2(26, 26))
	var car: Node2D = _prop("PassingCar", Rect2(Vector2(framing.curb_anchor.x + framing.car_wait_offset_x - 70,
			framing.curb_anchor.y + framing.car_lane_offset_y - 40), Vector2(140, 40)), CLEAR, "", false)
	_art(car, DERIVED + "props/car.png")
	car.set(&"art_modulate", Color(0.62, 0.74, 1.0))
	_npc("StickKid", framing.curb_anchor + framing.stick_kid_offset, "stick_kid", Direction8.SOUTH)
	_npc("Goalie", framing.curb_anchor + framing.goalie_offset, "goalie", Direction8.NORTH)
	var puck := Node2D.new()
	puck.set_script(load("res://src/world/props/hockey_puck.gd"))
	puck.name = "Puck"
	puck.position = goal_at + framing.faceoff_offset
	Parts.own(_root, _world, puck)
	puck.unique_name_in_owner = true
	var marker := Node2D.new()
	marker.name = "HockeyCamera"
	marker.position = framing.camera_center()
	Parts.own(_root, _root, marker)
	marker.unique_name_in_owner = true
	_zone("HockeyZone", Rect2(290, 226, 30, 244))


# --- 2 / Lou's landing ----------------------------------------------------------------------

func _lou_landing() -> bool:
	_begin("LouLanding", "lou_landing", ROOM, "prologue_2_one_flight", true, Vector2(450, 340))
	_backdrop("whitestone", 1)
	_solid(Rect2(0, 0, 640, 184))                 # wall, apartment door, window
	_solid(Rect2(0, 184, 40, 176))                # left wall
	_solid(Rect2(150, 100, 30, 118))              # banister of the next flight and its post
	_solid(Rect2(486, 196, 154, 164))             # banister around the stairwell
	_zone("LandingZone", Rect2(160, 184, 326, 100))   # the whole landing in front of the door
	_zone("TopZone", Rect2(44, 190, 110, 70))
	_cart(Vector2(450, 318), 1)
	_spawn(&"stairs", Vector2(450, 340), Vector2.UP)
	return _save("lou_landing")


# --- 3 / The bakery ------------------------------------------------------------------------------

func _bakery() -> bool:
	_begin("Bakery", "bakery", ROOM, "prologue_3_three_fifty_eight", true, Vector2(166, 266))
	_backdrop("whitestone", 0)
	_solid(Rect2(0, 0, 640, 184))                 # storefront, door, shelves
	_solid(Rect2(0, 150, 62, 160))                # side table
	_solid(Rect2(312, 120, 328, 142))             # the display case and counter
	_foreground("ForeCase", "whitestone", 0, 200.0, BAKERY_CASE)
	# The left end of the display case, where the cart is set down.
	_spot("CounterSpot", Vector2(296, 262), Vector2(76, 88))
	# Behind the counter, left of the register; bakery.gd draws him sunk
	# behind the case.
	_npc("Baker", Vector2(492, 145), "baker", Direction8.SOUTH)
	_npc("Ettore", Vector2(166, 196), "ettore_1990", Direction8.SOUTH)
	_cart(Vector2(245, 202), 0)
	# Short of the entry spawn by the reach of a pushed cart (MapScale).
	_zone("DoorZone", Rect2(136, 184, 60, 36))
	_spawn(&"entry", Vector2(166, 266), Vector2.DOWN)
	return _save("bakery")


# --- 4, 6 and 7 / The DiStefano kitchen in Malba -------------------------------------------------

func _malba_house() -> bool:
	_begin("MalbaHouse", "malba_house", ROOM, "prologue_4_kitchen_phone", false, Vector2(200, 309))
	_backdrop("kitchens", 1)
	_solid(Rect2(0, 0, 572, 248))                 # garden door, phone, counters, mirror
	_solid(Rect2(572, 0, 68, 228))                # the stairs
	_solid(Rect2(0, 276, 126, 84))                # breakfast table and chairs
	_foreground("ForeTable", "kitchens", 1, 276.0, DI_STEFANO_TABLE)
	_foreground("ForeNearChair", "kitchens", 1, 355.0, DI_STEFANO_NEAR_CHAIR)
	_overlay("WindowDim", Rect2(240, 52, 156, 70), Color(0.03, 0.04, 0.16, 0.7))
	_worn_patch("WornPaint", Rect2(120, 50, 50, 52), Color(1, 0.97, 0.9, 0.22))
	_art(_prop("Keys", Rect2(140, 76, 10, 9), Color(0.9, 0.78, 0.3), "", false), DERIVED + "props/keys.png")
	_spot("KeyHook", Vector2(145, 220), Vector2(40, 80))
	_spot("WallPhone", Vector2(145, 220), Vector2(40, 80))
	_spot("BySink", Vector2(384, 232), Vector2(56, 60))
	_spot("Cabinet", Vector2(422, 230), Vector2(80, 60))
	_art(_prop("Groceries", Rect2(196, 238, 26, 14), Color(0.75, 0.6, 0.4), "GROCERIES", false), DERIVED + "props/groceries.png")
	# On the painted countertop, right of the sink: above the cabinet fronts.
	var plates: Node2D = _prop("Plates", Rect2(371, 155, 22, 6), Color(0.95, 0.95, 0.95), "", false)
	_art(plates, DERIVED + "props/plates.png", Rect2(plates.position + Vector2(-15, -19), Vector2(30, 19)))
	_art(_prop("Towel", Rect2(358, 252, 16, 8), Color(0.85, 0.3, 0.3), "TOWEL", false, true, Vector2(40, 48)), DERIVED + "props/towel.png")
	_zone("StairsZone", Rect2(588, 228, 52, 30))
	_zone("MirrorZone", Rect2(490, 248, 70, 40))
	_zone("NextRoomZone", Rect2(622, 268, 18, 92))
	_zone("BackDoorZone", Rect2(96, 248, 44, 10))   # foot of the garden door, right edge
	_npc("Ettore", Vector2(118, 262), "ettore_1990", Direction8.EAST)
	_npc("Alex", Vector2(566, 262), "", Direction8.NORTH)
	_spawn(&"kitchen", Vector2(200, 309), Vector2.UP)
	_spawn(&"back_step", Vector2(134, 270), Vector2.RIGHT)
	_spawn(&"stairs", Vector2(600, 272), Vector2.LEFT)
	return _save("malba_house")


# --- 5 and 6 / Alex's room ---------------------------------------------------------------------------

func _alex_room() -> bool:
	_begin("AlexRoom", "alex_room", ROOM, "prologue_5_left_channel", false, Vector2(299, 311))
	_backdrop("bedrooms", 0)
	_solid(Rect2(0, 0, 640, 214))                 # wall, stereo, window, dresser
	_solid(Rect2(16, 214, 202, 18))               # the stereo cabinet's feet
	_solid(Rect2(402, 214, 90, 14))               # the dresser's feet
	_solid(Rect2(10, 212, 60, 50))                # milk crate
	_solid(Rect2(506, 108, 134, 198))             # bed
	_solid(Rect2(572, 280, 68, 46))               # folded laundry
	_overlay("WindowDim", Rect2(256, 14, 96, 124), Color(0.02, 0.03, 0.12, 0.0))
	_spot("Wire", Vector2(50, 240), Vector2(90, 60))
	_spot("Stereo", Vector2(130, 215), Vector2(70, 60))
	_spot("Crate", Vector2(40, 236), Vector2(80, 80))
	_spot("CassetteCase", Vector2(200, 215), Vector2(60, 60))
	_spot("Dresser", Vector2(447, 215), Vector2(90, 60))
	# The foot of the bed, where the three of them sit.
	_spot("Bed", Vector2(556, 304), Vector2(80, 40))
	_art(_prop("Laundry", Rect2(586, 224, 40, 14), Color(0.95, 0.95, 0.9), "LAUNDRY", false), DERIVED + "props/laundry.png")
	_prop("TopDrawer", Rect2(420, 132, 58, 16), CLEAR, "TOP DRAWER (EMPTY)", false)
	_npc("Alex", Vector2(300, 262), "alex_1990", Direction8.SOUTH)
	_npc("Ettore", Vector2(300, 372), "ettore_1990", Direction8.NORTH)
	_spawn(&"door", Vector2(299, 311), Vector2.UP)
	return _save("alex_room")


# --- 6 / Sergio's room ---------------------------------------------------------------------------------

func _sergio_room() -> bool:
	_begin("SergioRoom", "sergio_room", ROOM, "prologue_6_the_ride", false, Vector2(395, 336))
	_backdrop("bedrooms", 1)
	_solid(Rect2(0, 0, 640, 262))                 # wall, closet, dresser, desk
	_solid(Rect2(496, 120, 144, 214))             # bed
	_solid(Rect2(312, 262, 66, 22))               # the desk chair
	_spot("Closet", Vector2(85, 200), Vector2(110, 220))
	_spot("Drawer", Vector2(209, 200), Vector2(100, 220))
	_spot("Tape", Vector2(389, 200), Vector2(60, 220))
	# Once taken: the dark of the closet over the painted bag, and bare desk
	# (the strip of wood beside it, from the painting) over the painted tape.
	_dark_patch("ShelfPatch", Rect2(56, 36, 75, 34), Color8(14, 9, 19), Color8(30, 19, 25))
	_copy_patch("DeskPatch", "bedrooms", 1, Rect2(376, 160, 26, 13), Vector2(349, 160))
	_art(_prop("Bag", Rect2(452, 318, 36, 18), Color(0.3, 0.36, 0.25), "BAG", false, true, Vector2(56, 56)), DERIVED + "props/bag.png")
	_prop("EttoreInCar", Rect2(366, 98, 14, 12), Color(0.26, 0.27, 0.3), "ETTORE (BEHIND THE WHEEL)", false)
	_npc("Ettore", Vector2(395, 372), "ettore_1990", Direction8.NORTH)
	_spawn(&"door", Vector2(395, 336), Vector2.UP)
	return _save("sergio_room")


# --- His Father's Hands (2002): the Morales kitchen again ------------------------------

func _fathers_hands_memory() -> bool:
	_begin("FathersHandsMemory", "fathers_hands_memory", ROOM, "memory_his_fathers_hands", false, Vector2(290, 292))
	_root.set(&"teen_cast", false)
	# The tint's colour over the dinette too: it stands in front of the wash.
	_morales_kitchen()
	# The memory: a warm tint over the kitchen and a labelled armchair until
	# there's living room art (docs/PROLOGUE.md, missing art).
	_overlay("MemoryTint", Rect2(0, 0, 640, 360), Color(0.58, 0.38, 0.16, 0.5))
	_prop("Armchair", Rect2(270, 256, 48, 20), Color(0.45, 0.22, 0.2), "ARMCHAIR (LIVING ROOM STAND-IN)", false)
	_npc("Father", Vector2(290, 280), "dad", Direction8.SOUTH)
	_npc("YoungSergio", Vector2(324, 300), "sergio_1990", Direction8.WEST)
	_zone("FatherSpot", Rect2(340, 160, 32, 28))
	_zone("ExitZone", Rect2(220, 320, 200, 10))
	_spawn(&"home", Vector2(290, 292), Vector2.UP)
	return _save("fathers_hands_memory")


# --- Helpers ---------------------------------------------------------------------

func _begin(root_name: String, scene_name: String, size: Vector2, dialogue: String, follower: bool, player_at: Vector2) -> void:
	_root = Node2D.new()
	_root.set_script(load(DIR + scene_name + ".gd"))
	_root.name = root_name
	_root.set(&"dialogue_path", "res://data/dialogue/%s.txt" % dialogue)
	_ground = Node2D.new()
	_ground.name = "Ground"
	_ground.z_index = -10
	Parts.own(_root, _root, _ground)
	_floor(Rect2(Vector2.ZERO, size), Color(0.08, 0.08, 0.09))
	Parts.add_bounds(_root, size)
	_world = Node2D.new()
	_world.name = "World"
	_world.y_sort_enabled = true
	Parts.own(_root, _root, _world)
	_player = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	_player.name = "Player"
	_player.position = player_at
	Parts.own(_root, _world, _player)
	_player.unique_name_in_owner = true
	if follower:
		Parts.add_follower(_root, _world, _player)
	var camera: GameCamera = (load("res://src/camera/game_camera.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	Parts.own(_root, _root, camera)
	camera.unique_name_in_owner = true
	camera.target = _player
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(size.x)
	camera.limit_bottom = int(size.y)
	var overlay: CanvasLayer = (load("res://src/debug/debug_overlay.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	Parts.own(_root, _root, overlay)
	overlay.set(&"player", _player)
	# Hidden until F3: the prologue has no HP or money to show, and it covers the art.
	overlay.visible = false
	_box = Parts.add_dialogue_box(_root, _player)


## One room of one of James's sheets, scaled to fill 640 x 360.
func _backdrop(sheet: String, half: int) -> void:
	var atlas := AtlasTexture.new()
	atlas.atlas = load(ENV + sheet + ".png")
	atlas.region = Rect2(Vector2(0, half * SHEET_ROOM.y), SHEET_ROOM)
	var art := Sprite2D.new()
	art.name = "Backdrop"
	art.texture = atlas
	art.centered = false
	art.scale = ROOM / SHEET_ROOM
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	Parts.own(_root, _ground, art)


## A piece of the painted room redrawn above actors: whoever stands behind it
## (feet above [param sort_y]) is hidden by it. [param points] are room
## coordinates, textured from the backdrop sheet itself. [param tint] repeats
## a wash laid over the room.
func _foreground(piece_name: String, sheet: String, half: int, sort_y: float, points: Array[Vector2],
		tint: Color = Color(0, 0, 0, 0)) -> void:
	var piece := Polygon2D.new()
	piece.name = piece_name
	piece.position = Vector2(0, sort_y)
	piece.texture = load(ENV + sheet + ".png")
	piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var local := PackedVector2Array()
	var uv := PackedVector2Array()
	for point: Vector2 in points:
		local.append(point - piece.position)
		uv.append(point * (SHEET_ROOM / ROOM) + Vector2(0, half * SHEET_ROOM.y))
	piece.polygon = local
	piece.uv = uv
	Parts.own(_root, _world, piece)
	if tint.a > 0.0:
		var wash := Polygon2D.new()
		wash.name = "Wash"
		wash.polygon = local
		wash.color = tint
		Parts.own(_root, piece, wash)


## An invisible solid block (a wall, a bed) in a painted room.
func _solid(rect: Rect2) -> void:
	var block: PlaceholderBlock = _block_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	block.name = "Solid%d" % _world.get_child_count()
	block.position = Vector2(rect.get_center().x, rect.end.y)
	block.size = rect.size
	block.color = Color(0, 0, 0, 0)
	Parts.own(_root, _world, block)


## Something painted in the room that can be used: an invisible interact
## area of [param size] centred on [param center].
func _spot(spot_name: String, center: Vector2, size: Vector2) -> Node2D:
	var spot: Node2D = _prop(spot_name, Rect2(center - Vector2(1, 1), Vector2(2, 2)), Color(0, 0, 0, 0), "", false, true, size)
	spot.position = center
	return spot


## A tint over part of the painted room (an evening window, worn paint),
## shown by the director when the beat calls for it.
func _overlay(overlay_name: String, rect: Rect2, color: Color) -> void:
	var tint := ColorRect.new()
	tint.name = overlay_name
	tint.position = rect.position
	tint.size = rect.size
	tint.color = color
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Parts.own(_root, _ground, tint)
	tint.unique_name_in_owner = true


## A soft, edgeless wash: strongest in the middle of [param rect], gone at
## its edges, so it never reads as a box.
func _worn_patch(patch_name: String, rect: Rect2, color: Color) -> void:
	var centre: Vector2 = rect.get_center()
	var points := PackedVector2Array([centre])
	var colors := PackedColorArray([color])
	const SIDES: int = 16
	for i: int in SIDES + 1:
		points.append(centre + Vector2.from_angle(TAU * i / SIDES) * rect.size / 2.0)
		colors.append(Color(color, 0.0))
	var fan: Array[PackedInt32Array] = []
	for i: int in SIDES:
		fan.append(PackedInt32Array([0, i + 1, i + 2]))
	var wash: Polygon2D = _patch_node(patch_name, points)
	wash.polygons = fan
	wash.vertex_colors = colors


## A hidden patch in two shades, top to bottom, for something that has been
## taken out of a dark corner of the painting.
func _dark_patch(patch_name: String, rect: Rect2, top: Color, bottom: Color) -> void:
	var patch: Polygon2D = _patch_node(patch_name, _corners(rect))
	patch.vertex_colors = PackedColorArray([top, top, bottom, bottom])
	patch.modulate.a = 0.0


## A hidden patch cut from the painting itself: the pixels at [param from]
## redrawn over [param rect].
func _copy_patch(patch_name: String, sheet: String, half: int, rect: Rect2, from: Vector2) -> void:
	var patch: Polygon2D = _patch_node(patch_name, _corners(rect))
	patch.texture = load(ENV + sheet + ".png")
	patch.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var uv := PackedVector2Array()
	for point: Vector2 in _corners(Rect2(from, rect.size)):
		uv.append(point * (SHEET_ROOM / ROOM) + Vector2(0, half * SHEET_ROOM.y))
	patch.uv = uv
	patch.modulate.a = 0.0


func _corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
			rect.end, Vector2(rect.position.x, rect.end.y)])


func _patch_node(patch_name: String, points: PackedVector2Array) -> Polygon2D:
	var patch := Polygon2D.new()
	patch.name = patch_name
	patch.polygon = points
	Parts.own(_root, _ground, patch)
	patch.unique_name_in_owner = true
	return patch


func _floor(rect: Rect2, color: Color) -> void:
	var tile := ColorRect.new()
	tile.name = "Floor%d" % _ground.get_child_count()
	tile.position = rect.position
	tile.size = rect.size
	tile.color = color
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Parts.own(_root, _ground, tile)


func _wall(rect: Rect2) -> void:
	var block: PlaceholderBlock = _block_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	block.name = "Wall%d" % _world.get_child_count()
	block.position = Vector2(rect.get_center().x, rect.end.y)
	block.size = rect.size
	block.color = WALL
	Parts.own(_root, _world, block)


func _prop(prop_name: String, rect: Rect2, color: Color, label: String, solid: bool, interactive: bool = false, reach: Vector2 = Vector2(40, 40)) -> Node2D:
	var block: Node2D = _block_scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	block.set_script(load(STORY_PROP))
	block.name = prop_name
	block.position = Vector2(rect.get_center().x, rect.end.y)
	block.set(&"size", rect.size)
	block.set(&"color", color)
	block.set(&"label_text", label)
	block.set(&"solid", solid)
	block.set(&"interactive", interactive)
	block.set(&"reach", reach)
	Parts.own(_root, _world, block)
	block.unique_name_in_owner = true
	return block


## Gives [param prop] its art, drawn at [param rect] in scene space, or by
## default at the texture's own size standing on the prop's base.
func _art(prop: Node2D, texture_path: String, rect: Rect2 = Rect2()) -> void:
	var texture: Texture2D = load(texture_path)
	var size: Vector2 = texture.get_size() if not rect.has_area() else rect.size
	var at: Vector2 = Vector2(-size.x / 2.0, -size.y) if not rect.has_area() else rect.position - prop.position
	prop.set(&"art", texture)
	prop.set(&"art_rect", Rect2(at, size))


func _zone(zone_name: String, rect: Rect2) -> void:
	var zone := Area2D.new()
	zone.set_script(load(STORY_ZONE))
	zone.name = zone_name
	zone.position = rect.get_center()
	Parts.own(_root, _root, zone)
	zone.unique_name_in_owner = true
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	Parts.own(_root, zone, shape)


## An NPC the director talks for (no dialogue file of its own). An empty
## [param cast] keeps the frames the director gives it at run time.
func _npc(npc_name: String, at: Vector2, cast: String, facing: int) -> void:
	var npc: Node2D = Parts.add_npc(_root, _world, npc_name, at, "", _box)
	npc.unique_name_in_owner = true
	npc.set(&"start_facing", facing)
	if not cast.is_empty():
		npc.set(&"frames", load(CAST + cast + "_frames.tres"))


func _cart(at: Vector2, cargo: int) -> void:
	var cart := Node2D.new()
	cart.set_script(load(HAND_TRUCK))
	cart.name = "HandTruck"
	cart.position = at
	cart.set(&"cargo", cargo)
	Parts.own(_root, _world, cart)
	cart.unique_name_in_owner = true


func _spawn(id: StringName, at: Vector2, facing: Vector2) -> void:
	Parts.add_spawn(_root, _world, id, at, facing)


func _save(scene_name: String) -> bool:
	var path: String = DIR + scene_name + ".tscn"
	var packed := PackedScene.new()
	var err: Error = packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	print("Saved %s: %s" % [path, error_string(err)])
	_root.free()
	return err == OK
