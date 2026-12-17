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
const CAST: String = "res://assets/placeholder/characters/prologue/"
const STORY_PROP: String = "res://src/world/props/story_prop.gd"
const STORY_ZONE: String = "res://src/world/story_zone.gd"
const HAND_TRUCK: String = "res://src/world/props/hand_truck.gd"

const WALL: Color = Color(0.36, 0.33, 0.32)
const GLASS: Color = Color(0.6, 0.8, 0.9, 0.35)
const WOOD: Color = Color(0.5, 0.36, 0.24)
const APPLIANCE: Color = Color(0.85, 0.85, 0.82)
const ROOM: Vector2 = Vector2(640, 360)
const ENV: String = "res://assets/environment/prologue/"
## James's sheets are vertical pairs of 1182 x 665 rooms.
const SHEET_ROOM: Vector2 = Vector2(1182, 665)

var _root: Node2D
var _world: Node2D
var _ground: Node2D
var _player: Node2D
var _box: Node
var _block_scene: PackedScene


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
	quit(0 if ok else 1)


# Interiors use James's fixed-camera backgrounds (assets/environment/prologue,
# README there): each is 640 x 360 room space. The painted room is drawn as
# it is; invisible blocks keep feet on the floor and off the furniture, and
# invisible spots mark what can be used. Placeholder blocks with labels are
# only for objects that move or change and have no overlay art yet.

# --- 1 / The garage: the Morales kitchen -------------------------------------------

func _morales_house() -> bool:
	_begin("MoralesHouse", "morales_house", ROOM, "prologue_1_garage", false, Vector2(290, 315))
	_backdrop("kitchens", 0)
	_solid(Rect2(0, 0, 640, 234))                 # back wall, counters, garage door
	_solid(Rect2(468, 196, 172, 164))             # table and red chairs
	_prop("Board", Rect2(112, 246, 150, 8), Color(0.82, 0.68, 0.44), "BOARD", true, true, Vector2(170, 44))
	_prop("Chair1", Rect2(150, 300, 22, 16), WOOD, "CHAIR", true)
	_prop("Chair2", Rect2(262, 300, 22, 16), WOOD, "CHAIR", true)
	_spot("Shoes", Vector2(567, 250), Vector2(260, 100))
	_npc("Dad", Vector2(89, 240), "dad", Direction8.EAST)
	_npc("Mom", Vector2(443, 296), "mom", Direction8.EAST)
	_zone("YardZone", Rect2(30, 234, 250, 50))
	_zone("GarageZone", Rect2(40, 234, 100, 16))
	_zone("MomZone", Rect2(150, 234, 130, 126))
	_zone("FrontDoorZone", Rect2(180, 350, 260, 10))
	_spawn(&"kitchen", Vector2(290, 315), Vector2.LEFT)
	return _save("morales_house")


# --- 2 and 3 / 150th Street, 1990 (no art yet: blocked out) -------------------------------

func _street() -> bool:
	_begin("Street1990", "street_1990", Vector2(1600, 480), "prologue_2_one_flight", true, Vector2(168, 252))
	_floor(Rect2(0, 0, 1600, 224), Color(0.42, 0.4, 0.38))
	_floor(Rect2(0, 224, 1600, 80), Color(0.72, 0.72, 0.7))          # sidewalk
	_floor(Rect2(0, 302, 1600, 4), Color(0.55, 0.55, 0.55))          # curb
	_floor(Rect2(0, 306, 1600, 174), Color(0.3, 0.3, 0.33))          # 150th Street
	_prop("MoralesHouse", Rect2(40, 40, 248, 184), Color(0.66, 0.5, 0.42), "MORALES HOUSE", true)
	_prop("MoralesDoor", Rect2(148, 212, 40, 12), Color(0.45, 0.25, 0.15), "", false)
	_prop("LouBuilding", Rect2(336, 40, 304, 184), Color(0.6, 0.55, 0.5), "LOU'S BUILDING", true)
	_prop("LouDoor", Rect2(456, 208, 48, 16), Color(0.45, 0.3, 0.2), "", false)
	_floor(Rect2(448, 224, 64, 14), Color(0.62, 0.6, 0.58))          # stoop
	_zone("LouDoorZone", Rect2(452, 224, 56, 30))
	_prop("BakeryBuilding", Rect2(696, 40, 272, 176), Color(0.7, 0.56, 0.42), "BAKERY", true)
	_prop("GlassWest", Rect2(704, 208, 96, 16), GLASS, "", true)
	_prop("GlassEast", Rect2(864, 208, 96, 16), GLASS, "", true)
	_prop("BakeryDoor", Rect2(808, 208, 48, 16), Color(0.2, 0.35, 0.25), "", true)
	_prop("Awning", Rect2(700, 226, 264, 8), Color(0.2, 0.45, 0.3), "", false)
	_prop("CartInWindow", Rect2(744, 196, 20, 12), Color(0.35, 0.35, 0.38), "HAND TRUCK (THROUGH THE GLASS)", false)
	_zone("BakeryDoorZone", Rect2(808, 224, 48, 30))
	_prop("SellerBuilding", Rect2(1200, 40, 240, 184), Color(0.55, 0.58, 0.62), "SELLER'S BUILDING", true)
	_floor(Rect2(1280, 200, 64, 24), Color(0.62, 0.6, 0.58))
	_prop("Clock", Rect2(1384, 150, 32, 20), Color(0.95, 0.93, 0.85), "3:58", false)
	_prop("Stereo", Rect2(1356, 236, 36, 22), Color(0.18, 0.17, 0.16), "STEREO", true, true, Vector2(56, 56))
	_prop("SellerSpot", Rect2(1240, 240, 56, 36), Color(0.66, 0.66, 0.64), "SELLER'S STOOP", false, true, Vector2(72, 72))
	_npc("Seller", Vector2(1312, 222), "seller", Direction8.SOUTH)
	_prop("Car", Rect2(760, 320, 140, 40), Color(0.2, 0.22, 0.3), "ETTORE'S CAR", true)
	_prop("Trunk", Rect2(734, 320, 26, 40), Color(0.16, 0.18, 0.26), "TRUNK", true, true, Vector2(60, 100))
	_prop("CarDoor", Rect2(800, 306, 48, 12), Color(0.24, 0.26, 0.36), "PASSENGER DOOR", false, true, Vector2(56, 40))
	_npc("Ettore", Vector2(922, 344), "ettore", Direction8.WEST)
	_zone("CarZone", Rect2(744, 262, 170, 42))
	_npc("Lou", Vector2(480, 238), "lou", Direction8.SOUTH)
	_cart(Vector2(480, 268), 1)
	_spawn(&"morales_front", Vector2(168, 252), Vector2.DOWN)
	_spawn(&"lou_stoop", Vector2(476, 302), Vector2.UP)
	_spawn(&"bakery_front", Vector2(832, 282), Vector2.DOWN)
	return _save("street_1990")


# --- 2 / Lou's landing ----------------------------------------------------------------------

func _lou_landing() -> bool:
	_begin("LouLanding", "lou_landing", ROOM, "prologue_2_one_flight", true, Vector2(450, 340))
	_backdrop("whitestone", 1)
	_solid(Rect2(0, 0, 640, 184))                 # wall, apartment door, window
	_solid(Rect2(0, 184, 40, 176))                # left wall
	_solid(Rect2(150, 100, 44, 96))               # banister of the next flight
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
	_solid(Rect2(312, 120, 328, 134))             # the display case and counter
	_spot("CounterSpot", Vector2(245, 202), Vector2(80, 60))
	_npc("Baker", Vector2(558, 140), "baker", Direction8.SOUTH)
	_npc("Ettore", Vector2(166, 196), "ettore", Direction8.SOUTH)
	_cart(Vector2(245, 202), 0)
	_zone("DoorZone", Rect2(136, 184, 60, 40))
	_spawn(&"entry", Vector2(166, 266), Vector2.DOWN)
	return _save("bakery")


# --- 4, 6 and 7 / The DiStefano kitchen in Malba -------------------------------------------------

func _malba_house() -> bool:
	_begin("MalbaHouse", "malba_house", ROOM, "prologue_4_kitchen_phone", false, Vector2(200, 309))
	_backdrop("kitchens", 1)
	_solid(Rect2(0, 0, 572, 248))                 # garden door, phone, counters, mirror
	_solid(Rect2(572, 0, 68, 228))                # the stairs
	_solid(Rect2(0, 276, 126, 84))                # breakfast table and chairs
	_overlay("WindowDim", Rect2(240, 52, 156, 70), Color(0.03, 0.04, 0.16, 0.7))
	_overlay("WornPaint", Rect2(126, 58, 38, 36), Color(1, 0.97, 0.9, 0.3))
	_prop("Keys", Rect2(140, 76, 10, 9), Color(0.9, 0.78, 0.3), "", false)
	_prop("Cord", Rect2(150, 252, 4, 46), Color(0.96, 0.92, 0.8), "", false).z_index = -1
	_spot("KeyHook", Vector2(145, 220), Vector2(40, 80))
	_spot("WallPhone", Vector2(145, 220), Vector2(40, 80))
	_spot("BySink", Vector2(319, 230), Vector2(80, 60))
	_spot("Cabinet", Vector2(422, 230), Vector2(80, 60))
	_prop("Groceries", Rect2(196, 238, 26, 14), Color(0.75, 0.6, 0.4), "GROCERIES", false)
	_prop("Plates", Rect2(300, 238, 22, 8), Color(0.95, 0.95, 0.95), "", false)
	_prop("Towel", Rect2(286, 252, 16, 8), Color(0.85, 0.3, 0.3), "TOWEL", false, true, Vector2(40, 48))
	_zone("StairsZone", Rect2(588, 228, 52, 30))
	_zone("MirrorZone", Rect2(490, 248, 70, 40))
	_zone("NextRoomZone", Rect2(622, 268, 18, 92))
	_zone("BackDoorZone", Rect2(96, 248, 44, 10))   # foot of the garden door, right edge
	_npc("Ettore", Vector2(118, 262), "ettore", Direction8.EAST)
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
	_solid(Rect2(10, 212, 60, 50))                # milk crate
	_solid(Rect2(506, 108, 134, 198))             # bed
	_solid(Rect2(572, 280, 68, 46))               # folded laundry
	_overlay("WindowDim", Rect2(256, 14, 96, 124), Color(0.02, 0.03, 0.12, 0.0))
	_spot("Wire", Vector2(50, 240), Vector2(90, 60))
	_spot("Stereo", Vector2(130, 215), Vector2(70, 60))
	_spot("Crate", Vector2(40, 236), Vector2(80, 80))
	_spot("CassetteCase", Vector2(200, 215), Vector2(60, 60))
	_spot("Dresser", Vector2(447, 215), Vector2(90, 60))
	_spot("Bed", Vector2(500, 262), Vector2(60, 60))
	_prop("Laundry", Rect2(540, 226, 40, 14), Color(0.95, 0.95, 0.9), "LAUNDRY", false)
	_prop("TopDrawer", Rect2(420, 132, 58, 16), Color(0.3, 0.2, 0.12), "TOP DRAWER (EMPTY)", false)
	_npc("Alex", Vector2(300, 262), "alex_1990", Direction8.SOUTH)
	_npc("Ettore", Vector2(300, 372), "ettore", Direction8.NORTH)
	_zone("DresserZone", Rect2(380, 214, 140, 80))
	_spawn(&"door", Vector2(299, 311), Vector2.UP)
	return _save("alex_room")


# --- 6 / Sergio's room ---------------------------------------------------------------------------------

func _sergio_room() -> bool:
	_begin("SergioRoom", "sergio_room", ROOM, "prologue_6_the_ride", false, Vector2(395, 336))
	_backdrop("bedrooms", 1)
	_solid(Rect2(0, 0, 640, 262))                 # wall, closet, dresser, desk
	_solid(Rect2(496, 120, 144, 214))             # bed
	_spot("Closet", Vector2(85, 200), Vector2(110, 220))
	_spot("Drawer", Vector2(209, 200), Vector2(100, 220))
	_spot("Tape", Vector2(389, 200), Vector2(60, 220))
	_overlay("ShelfPatch", Rect2(54, 32, 76, 26), Color(0.33, 0.24, 0.16, 0.0))
	_overlay("DeskPatch", Rect2(378, 160, 24, 10), Color(0.62, 0.42, 0.24, 0.0))
	_prop("Bag", Rect2(452, 318, 36, 18), Color(0.3, 0.36, 0.25), "BAG", false, true, Vector2(56, 56))
	_prop("EttoreInCar", Rect2(366, 98, 14, 12), Color(0.26, 0.27, 0.3), "ETTORE (BEHIND THE WHEEL)", false)
	_npc("Ettore", Vector2(395, 372), "ettore", Direction8.NORTH)
	_spawn(&"door", Vector2(395, 336), Vector2.UP)
	return _save("sergio_room")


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
