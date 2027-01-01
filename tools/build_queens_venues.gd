extends "res://tools/build_whitestone.gd"
## Writes the stand-in interiors for the optional fights, the teachers and
## the personal weapon stories (ADR 0020, docs/CHALLENGES.md). A venue in a
## built neighborhood is entered from its street and lets out there (ADR 0038);
## the rest come back to 14th Avenue west. PLACEHOLDER rooms and figures.
##
## Runs after tools/build_whitestone.gd (it reuses its room helpers):
##   godot --headless --path . -s res://tools/build_queens_venues.gd

const VENUES: String = "res://src/levels/queens/"
const STOREFRONT_SCRIPT: String = "res://src/levels/queens/jamaica_storefront.gd"
const CAST: String = "res://assets/characters/queens/%s_frames.tres"
const LOOK_SCRIPT: String = "res://src/world/neighborhood/flag_look.gd"
const SOUND_SCRIPT: String = "res://src/audio/local_sound.gd"
const HAUL_SCRIPT: String = "res://src/world/neighborhood/box_haul.gd"
const RING: Color = Color(0.7, 0.2, 0.2)
const LODGE_SCRIPT: String = "res://src/levels/queens/stag_lodge.gd"
const EMS_EXIT_SCRIPT: String = "res://src/levels/queens/ems_exit.gd"
const VIEW_SPOT_SCRIPT: String = "res://src/world/neighborhood/view_spot.gd"
const LODGE_ART: String = "res://assets/environment/stag_lodge/%s.png"
const EMS_ART: String = "res://assets/environment/ems_station/%s.png"
const BOX: Color = Color(0.62, 0.48, 0.3)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(VENUES))
	if "--lic-only" in OS.get_cmdline_user_args():
		_lic_warehouse()
		quit(0 if _ok else 1)
		return
	if "--jamaica-only" in OS.get_cmdline_user_args():
		_jamaica_storefront()
		quit(0 if _ok else 1)
		return
	if "--jackson-only" in OS.get_cmdline_user_args():
		_jackson_heights_restaurant()
		quit(0 if _ok else 1)
		return
	var only: Dictionary[String, Callable] = {"--lodge-only": _underground_venue,
			"--club-only": _flushing_club, "--ems-only": _ems_station}
	for flag: String in only:
		if flag in OS.get_cmdline_user_args():
			only[flag].call()
			quit(0 if _ok else 1)
			return
	_astoria_gym()
	if "--astoria-only" in OS.get_cmdline_user_args():
		quit(0 if _ok else 1)
		return
	_underground_venue()
	_flushing_club()
	_jackson_heights_restaurant()
	_jamaica_storefront()
	_lic_warehouse()
	_ems_station()
	quit(0 if _ok else 1)


func _venue(root_name: String, size: Vector2i, music: StringName, script_path: String = ROOM_SCRIPT,
		venue: StringName = &"") -> void:
	# Loaded here: the script uses autoloads, which -s scripts compile before.
	var car: GDScript = load("res://src/levels/whitestone/whitestone_street.gd")
	var hood: String = car.HOODS.get(venue, "")
	_room(root_name, size, WEST if hood == "" else String(car.HOOD_DIR) + hood + ".tscn",
			&"car_west" if hood == "" else venue, script_path)
	_root.set(&"music_cue", music)


func _sound(id: StringName, mode: String, at: Vector2, every: Vector2, volume_db: float) -> void:
	var sound := Node2D.new()
	sound.set_script(load(SOUND_SCRIPT))
	sound.name = String(id).to_pascal_case()
	sound.set(&"id", id)
	sound.set(&"mode", mode)
	sound.set(&"from", at)
	sound.set(&"to", at)
	sound.set(&"every_min", every.x)
	sound.set(&"every_max", every.y)
	sound.set(&"volume_db", volume_db)
	sound.set(&"reach", 420.0)
	Parts.own(_root, _world, sound)


## Painted venues: the tile walls drop under the art, which would otherwise be
## hidden behind them. They keep their collision.
func _art_over_walls() -> void:
	var walls := _world.get_node(^"Buildings") as TileMapLayer
	walls.z_index = -9
	# The plain wall face left beside the art reads as the side walls do.
	var width: int = walls.get_used_rect().size.x
	for y: int in 3:
		walls.set_cell(Vector2i(0, y), SOURCE, WALL_TOP)
		walls.set_cell(Vector2i(width - 1, y), SOURCE, WALL_TOP)


## Preserve the venue's NPCs, challenge hooks and collision footprints.
func _gym_art(label: String, region: Rect2, dest: Rect2, layer: int) -> void:
	var sprite := Sprite2D.new()
	sprite.name = label
	sprite.texture = load("res://assets/environment/astoria/gym.png")
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.position = dest.position
	sprite.scale = dest.size / region.size
	sprite.z_index = layer
	if layer != -8:
		var key := ShaderMaterial.new()
		key.shader = load("res://assets/environment/astoria/equipment.gdshader")
		sprite.material = key
	Parts.own(_root, _root, sprite)


## Astoria: the retired boxer, his sparring partner (the mastery bout) and
## the exhibition (COMBAT_DESIGN.md, "The Golden Gloves").
func _astoria_gym() -> void:
	var size := Vector2i(16, 12)
	_venue("AstoriaGym", size, &"last_stop_on_the_n", ROOM_SCRIPT, &"astoria_gym")
	_gym_art("Back", Rect2(631, 4, 619, 619), Rect2(32, 0, 448, 352), -8)
	_gym_art("RingArt", Rect2(7, 778, 613, 362), Rect2(208, 80, 224, 128), -6)
	_gym_art("HeavyBagArt", Rect2(710, 640, 148, 558), Rect2(83, 62, 26, 98), -6)
	_gym_art("SpeedBagArt", Rect2(956, 768, 280, 298), Rect2(137, 79, 46, 49), -6)
	Parts.add_feet(_root, _world, "Ring", Rect2(208, 196, 224, 12))
	Parts.add_feet(_root, _world, "HeavyBag", Rect2(87, 142, 18, 18))
	Parts.add_feet(_root, _world, "SpeedBag", Rect2(153, 114, 14, 14))
	var boxer := _npc("Boxer", Vector2(6 * TILE, 7 * TILE), D + "queens_boxer.txt", 0, "PLACEHOLDER retired Astoria boxer")
	boxer.set(&"frames", load(CAST % "astoria_coach"))
	var partner := _npc("SparringPartner", Vector2(10 * TILE, 6 * TILE), "", 0, "PLACEHOLDER sparring partner")
	partner.set(&"frames", load(CAST % "boxer_blue"))
	_sound(&"gym_bag", "repeat", Vector2(96, 140), Vector2(8, 20), -12.0)
	_art_over_walls()
	_save(VENUES + "astoria_gym.tscn")


## A backdrop painting under everything in the room.
func _backdrop(art_name: String, texture: String, at: Vector2) -> void:
	var back := Sprite2D.new()
	back.name = art_name
	back.texture = load(texture)
	back.centered = false
	back.position = at
	back.z_index = -8
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Parts.own(_root, _root, back)


## A prop standing on [param base] (its bottom centre), sorted with the people.
func _standee(prop_name: String, texture: String, base: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.name = prop_name
	sprite.texture = load(texture)
	sprite.offset.y = -sprite.texture.get_height() / 2.0
	sprite.position = base
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Parts.own(_root, _world, sprite)


## Painted rooms wider than their tiles: drop the tile walls and move the
## world edges to [param walk] (the walls the painting shows).
func _open_room(walk: Rect2) -> void:
	(_world.get_node(^"Buildings") as TileMapLayer).clear()
	var edges: Array[Array] = [[Vector2(0, 1), walk.position.y], [Vector2(0, -1), -walk.end.y],
			[Vector2(1, 0), walk.position.x], [Vector2(-1, 0), -walk.end.x]]
	var bounds: Node = _root.get_node(^"Bounds")
	for i: int in edges.size():
		var shape := bounds.get_node("Edge%d" % i) as CollisionShape2D
		var line := WorldBoundaryShape2D.new()
		line.normal = edges[i][0]
		line.distance = edges[i][1]
		shape.shape = line


func _camera_to(limits: Rect2i) -> void:
	var camera := _root.get_node(^"GameCamera") as Camera2D
	camera.limit_left = limits.position.x
	camera.limit_top = limits.position.y
	camera.limit_right = limits.end.x
	camera.limit_bottom = limits.end.y


## Somewhere in Queens: the Stag Lodge house show (Fold the World).
## Layout from source/art/stag_lodge (docs/STAG_LODGE.md).
func _underground_venue() -> void:
	var size := Vector2i(16, 12)
	_venue("UndergroundVenue", size, &"", LODGE_SCRIPT)
	_open_room(Rect2(0, 108, 512, 272))
	_camera_to(Rect2i(-64, -80, 640, 480))
	_backdrop("Lodge", LODGE_ART % "staffed", Vector2(-64, -80))
	_standee("Ring", LODGE_ART % "ring", Vector2(256, 204))
	# A full barrier from the back wall down to the apron.
	Parts.add_feet(_root, _world, "RingBarrier", Rect2(128, 78, 256, 126))
	var chairs: Array[String] = ["chairs2", "chairs0", "chairs3", "pair"]
	for i: int in 4:
		var x: float = [96.0, 202.0, 307.0, 413.0][i]
		_standee("ChairArt%d" % (i + 1), LODGE_ART % chairs[i], Vector2(x, 288))
		Parts.add_feet(_root, _world, "FoldingChairs%d" % (i + 1), Rect2((3 + i * 3.3) * TILE - TILE, 9 * TILE - 16, 2 * TILE, 16))
	for i: int in 2:
		var x: float = [25.0, 487.0][i]
		_standee("PA%d" % (i + 1), LODGE_ART % "pa", Vector2(x, 154))
		Parts.add_feet(_root, _world, "PASpeaker%d" % (i + 1), Rect2(x - 17, 142, 34, 12))
	var promoter: Node2D = _npc("Promoter", Vector2(3 * TILE, 7.5 * TILE), D + "queens_promoter.txt", 0, "PLACEHOLDER promoter")
	promoter.set(&"frames", load(CAST % "promoter"))
	var champion: Node2D = _npc("Champion", Vector2(424, 148), "", 0, "PLACEHOLDER underground champion")
	champion.set(&"frames", load(CAST % "tank"))
	_save(VENUES + "underground_venue.tscn")


## Flushing: the bouncer (crowd control). The plate is a 640x360 view over
## the 448x320 room (source/art/transit02).
func _flushing_club() -> void:
	var size := Vector2i(14, 10)
	_venue("FlushingClub", size, &"cash_only", ROOM_SCRIPT, &"flushing_club")
	_backdrop("Club", "res://assets/environment/flushing/club_interior.png", Vector2(-96, -40))
	_camera_to(Rect2i(-96, -40, 640, 360))
	# The painted bar and its stools; the DJ stage. The dance floor is open.
	Parts.add_feet(_root, _world, "Bar", Rect2(32, 96, 134, 80))
	Parts.add_feet(_root, _world, "Stage", Rect2(200, 96, 248, 26))
	_npc("Bouncer", Vector2(3 * TILE, 7 * TILE), D + "queens_bouncer.txt", 0, "PLACEHOLDER Flushing bouncer")
	_art_over_walls()
	_save(VENUES + "flushing_club.tscn")


## Jackson Heights: the restaurant owner (better use of food).
func _jackson_heights_restaurant() -> void:
	var size := Vector2i(14, 10)
	_venue("JacksonHeightsRestaurant", size, &"roosevelt_after_five", ROOM_SCRIPT, &"jackson_heights_restaurant")
	# Fit the painted wall to the existing training counter and keep the exit exposed.
	var back := Sprite2D.new()
	back.name = "CoffeeCounter"
	back.texture = load("res://assets/environment/jackson_heights/corner.png")
	back.region_enabled = true
	back.region_rect = Rect2(4, 631, 619, 619)
	back.centered = false
	back.position = Vector2(32, 0)
	back.scale = Vector2(384, 288) / back.region_rect.size
	back.z_index = -8
	Parts.own(_root, _root, back)
	for i: int in 3:
		var at := Vector2((3 + i * 4) * TILE, 6 * TILE)
		var table := Sprite2D.new()
		table.name = "DiningSet%d" % (i + 1)
		table.texture = load("res://assets/environment/jackson_heights/table.png")
		table.offset.y = -table.texture.get_height() / 2.0
		table.position = at
		table.scale = Vector2(78, 44) / table.texture.get_size()
		Parts.own(_root, _world, table)
		Parts.add_feet(_root, _world, "Table%d" % (i + 1), Rect2(at - Vector2(32, 28), Vector2(64, 28)))
	Parts.add_feet(_root, _world, "Counter", Rect2(240, 102, 160, 26))
	var owner := _npc("Owner", Vector2(320, 120), D + "queens_restaurant_owner.txt", 0, "Restaurant owner", 32.0)
	owner.set(&"frames", load(CAST % "jackson_owner"))
	_art_over_walls()
	_save(VENUES + "jackson_heights_restaurant.tscn")


func _store_art() -> void:
	# Align the lower counter edge with the original walkable floor at y=120.
	for wall: bool in [true, false]:
		var art := Sprite2D.new()
		art.name = "Shelves" if wall else "Floor"
		art.texture = load("res://assets/environment/jamaica/corner.png")
		art.region_enabled = true
		art.region_rect = Rect2(4, 631, 619, 346) if wall else Rect2(4, 977, 619, 273)
		art.centered = false
		art.position = Vector2(32, 0 if wall else 120)
		art.scale = Vector2(448, 120 if wall else 232) / art.region_rect.size
		art.z_index = -8
		Parts.own(_root, _root, art)
	Parts.add_feet(_root, _world, "EmptyShelves", Rect2(144, 96, 336, 24))
	var gloves := Sprite2D.new()
	gloves.name = "ShelfGloves"
	gloves.texture = load("res://assets/environment/jamaica/gloves.png")
	gloves.position = Vector2(210, 60)
	gloves.scale = Vector2(42, 21) / gloves.texture.get_size()
	gloves.z_index = -7
	gloves.visible = false
	Parts.own(_root, _world, gloves)
	var gate := Node.new()
	gate.name = "FlagGate"
	gate.set_script(load(GATE_SCRIPT))
	gate.set(&"show_if", &"darius_storefront_open")
	gate.set(&"or_show_if", &"quest_paid_in_full_done")
	Parts.own(_root, gloves, gate)


func _haul_art(prop: Node2D, truck: bool) -> void:
	var art := AtlasTexture.new()
	art.atlas = load("res://assets/environment/jamaica/haul.png")
	art.region = Rect2(60, 44, 1256, 648) if truck else Rect2(1698, 204, 394, 358)
	prop.set(&"art", art)
	prop.set(&"art_rect", Rect2(-72, -74, 144, 74) if truck else Rect2(-13, -24, 26, 24))


## Jamaica: Darius's storefront (Paid in Full) and the Jamaica teacher.
func _jamaica_storefront() -> void:
	var size := Vector2i(16, 12)
	_venue("JamaicaStorefront", size, &"market_price", STOREFRONT_SCRIPT, &"jamaica_storefront")
	_store_art()
	var darius: Node2D = _npc("Darius", Vector2(192, 160), D + "queens_darius_storefront.txt", 0, "Darius")
	darius.set(&"frames", load("res://assets/characters/darius/darius_frames.tres"))
	_marker(darius, &"paid_in_full", [0, 5])
	var tenant: Node2D = _npc("NextTenant", Vector2(8 * TILE, 5 * TILE), "", 0, "PLACEHOLDER next tenant")
	tenant.set(&"frames", load(CAST % "next_tenant"))
	var gate := Node.new()
	gate.set_script(load(GATE_SCRIPT))
	gate.name = "FlagGate"
	gate.set(&"show_if", &"quest_paid_in_full")
	gate.set(&"show_if_value", "5")
	Parts.own(_root, tenant, gate)
	var teacher := _npc("Teacher", Vector2(13 * TILE, 5 * TILE), D + "queens_jamaica_teacher.txt", 0, "PLACEHOLDER Jamaica teacher")
	teacher.set(&"frames", load(CAST % "jamaica_teacher"))
	# The morning after: four boxes on the floor and Darius's truck out front.
	var haul := Node2D.new()
	haul.set_script(load(HAUL_SCRIPT))
	haul.name = "BoxHaul"
	haul.y_sort_enabled = true
	Parts.own(_root, _world, haul)
	var world: Node2D = _world
	_world = haul
	for i: int in 4:
		var carton := _prop("Box%d" % (i + 1), Rect2(Vector2((2 + i * 1.5) * TILE, 8 * TILE), Vector2(24, 20)), BOX, "box", true, true)
		_haul_art(carton, false)
	var truck := _prop("Truck", Rect2(Vector2(11 * TILE, 8 * TILE), Vector2(3 * TILE, 40)), Color(0.85, 0.85, 0.85), "Darius's truck", true, true)
	_haul_art(truck, true)
	_world = world
	_art_over_walls()
	_save(VENUES + "jamaica_storefront.tscn")


## Long Island City: the warehouse tenants (The Walking Stick), Darius's stock
## (Paid in Full) and the LIC teacher.
func _lic_warehouse() -> void:
	var size := Vector2i(18, 12)
	_venue("LicWarehouse", size, &"eminent_domain", ROOM_SCRIPT, &"lic_warehouse")
	var sheet: Texture2D = load("res://assets/environment/long_island_city/storage.png")
	# Keep the original aisle and stage-two pickup clear of the back wall.
	for wall: bool in [true, false]:
		var art := Sprite2D.new()
		art.name = "Racks" if wall else "Concrete"
		art.texture = sheet
		art.region_enabled = true
		art.region_rect = Rect2(631, 4, 619, 252) if wall else Rect2(631, 256, 619, 367)
		art.centered = false
		art.position = Vector2(32, 0 if wall else 96)
		art.scale = Vector2(512, 96 if wall else 256) / art.region_rect.size
		art.z_index = -8
		Parts.own(_root, _root, art)
	var board := AtlasTexture.new()
	board.atlas = sheet
	board.region = Rect2(4, 631, 619, 619)
	var plan := _prop("RelocationPlan", Rect2(256, 72, 96, 20), Color.WHITE, "relocation plan", false)
	plan.set(&"art", board)
	plan.set(&"art_rect", Rect2(-48, -74, 96, 74))
	var tenant: Node2D = _npc("OlderTenant", Vector2(9 * TILE, 5 * TILE), D + "queens_lic_tenant.txt", 0, "PLACEHOLDER older tenant")
	tenant.set(&"frames", load(CAST % "older_tenant"))
	var empty := Node.new()
	empty.name = "CaneLook"
	empty.set_script(load(LOOK_SCRIPT))
	empty.set(&"flag", &"quest_the_walking_stick")
	empty.set(&"value", "2")
	empty.set(&"look", load(CAST % "older_tenant_empty"))
	Parts.own(_root, tenant, empty)
	_marker(tenant, &"the_walking_stick", [0, 3])
	for n: int in range(1, 4):
		var mover := _npc("TenantMove%d" % n, Vector2((2 + n * 3) * TILE, 8 * TILE), D + "queens_lic_tenant_move_%d.txt" % n, 0,
				"PLACEHOLDER tenant moving out %d" % n)
		mover.set(&"frames", load(CAST % ("move%d" % n)))
	_loot("DariusStock", Vector2(15 * TILE, 4 * TILE), &"darius_stock_pickup", "Darius's stock",
			["res://data/items/quest/darius_stock.tres"])
	var stock: Node = _world.get_node(^"DariusStock")
	var carton := AtlasTexture.new()
	carton.atlas = sheet
	carton.region = Rect2(631, 631, 619, 619)
	stock.set(&"art", carton)
	stock.set(&"art_rect", Rect2(-17, -32, 34, 32))
	var gate := Node.new()
	gate.set_script(load(GATE_SCRIPT))
	gate.name = "FlagGate"
	gate.set(&"show_if", &"quest_paid_in_full")
	gate.set(&"show_if_value", "2")
	Parts.own(_root, stock, gate)
	var teacher := _npc("Teacher", Vector2(15 * TILE, 8 * TILE), D + "queens_lic_teacher.txt", 0, "PLACEHOLDER LIC teacher")
	teacher.set(&"frames", load(CAST % "lic_teacher"))
	_sound(&"warehouse_fan", "loop", Vector2(17 * TILE, 3 * TILE), Vector2.ZERO, -14.0)
	_art_over_walls()
	_save(VENUES + "lic_warehouse.tscn")


## Tina's EMS station (Night Shift). The 640x360 bay sits at (-128,-40)
## around the old room (source/art/ems_station, docs/EMS_STATION.md).
func _ems_station() -> void:
	var size := Vector2i(12, 10)
	_venue("EmsStation", size, &"")
	_open_room(Rect2(-126, 88, 637, 231))
	_camera_to(Rect2i(-128, -40, 640, 360))
	_backdrop("Bay", EMS_ART % "bay", Vector2(-128, -40))
	_standee("LockerArt", EMS_ART % "lockers", Vector2(80, 120))
	Parts.add_feet(_root, _world, "Lockers", Rect2(32, 90, 96, 30))
	_standee("AmbulanceArt", EMS_ART % "ambulance", Vector2(256, 162))
	Parts.add_feet(_root, _world, "Ambulance", Rect2(186, 82, 140, 80))
	_standee("JumpBagArt", EMS_ART % "jump_bag", Vector2(375, 158))
	Parts.add_feet(_root, _world, "JumpBag", Rect2(355, 140, 40, 18))
	_standee("StretcherArt", EMS_ART % "stretcher", Vector2(-44, 245))
	Parts.add_feet(_root, _world, "Stretcher", Rect2(-100, 202, 112, 43))
	# Background crew, no lines.
	var dispatcher := AtlasTexture.new()
	dispatcher.atlas = load("res://assets/characters/queens/ems_dispatcher.png")
	dispatcher.region = Rect2(0, 0, 48, 62)
	var crew := Sprite2D.new()
	crew.name = "Dispatcher"
	crew.texture = dispatcher
	crew.offset.y = -31.0
	crew.position = Vector2(-58, 146)
	crew.scale = Vector2.ONE * MapScale.CHARACTER
	crew.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	Parts.own(_root, _world, crew)
	Parts.add_feet(_root, _world, "DispatcherFeet", Rect2(-70, 130, 24, 16))
	_view_spot("DispatchDesk", Vector2(-58, 146), EMS_ART % "dispatch")
	_view_spot("CoffeeCounter", Vector2(457, 100), EMS_ART % "coffee")
	var partner: Node2D = _npc("Partner", Vector2(4 * TILE, 6 * TILE), D + "queens_ems_partner.txt", 0, "PLACEHOLDER Tina's partner")
	partner.set(&"frames", load(CAST % "ems_partner"))
	_marker(partner, &"tina_personal_story", [0])
	# The flashlight changes hands on the way out, once the story is done.
	_world.get_node(^"ExitDoor").set_script(load(EMS_EXIT_SCRIPT))
	_world.get_node(^"ExitDoor").set(&"target_level", WEST)
	_world.get_node(^"ExitDoor").set(&"target_spawn", &"car_west")
	_save(VENUES + "ems_station.tscn")


func _view_spot(spot_name: String, at: Vector2, texture: String) -> void:
	var spot := Node2D.new()
	spot.set_script(load(VIEW_SPOT_SCRIPT))
	spot.name = spot_name
	spot.position = at
	spot.set(&"art", load(texture))
	Parts.own(_root, _world, spot)
