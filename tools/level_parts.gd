extends RefCounted
## Shared pieces for the level generator scripts in tools/. Static helpers
## only; preload it: `const Parts := preload("res://tools/level_parts.gd")`.
##
## Door and SpawnPoint are loaded at run time, not named as types: a `-s`
## tool script is compiled before autoloads exist, and Door uses GameState.

const DOOR_SCRIPT: String = "res://src/world/door.gd"
const SPAWN_SCRIPT: String = "res://src/world/spawn_point.gd"
const SEAM_SCRIPT: String = "res://src/world/street_seam.gd"
const LAMP_SIGN_SCRIPT: String = "res://src/world/props/lamp_sign.gd"
const NEIGHBORHOOD: String = "res://data/neighborhoods/whitestone.tres"
const TILE: int = 32
## A seam's trigger strip along the map edge, and how far in from each edge
## people come out of one: clear of the trigger there (feet are a circle of
## radius 10 centred 8 above the origin), and far enough in that the camera,
## held at the map's edge, still shows both brothers: sprites stand about 80 px
## above their feet, and the companion starts 50 px further back.
const SEAM_DEPTH: float = 12.0
const SEAM_INSET: Dictionary[String, float] = {"left": 72.0, "right": 72.0, "top": 96.0, "bottom": 56.0}
const COUNTER_APRON: float = 12.0
## A clerk stands this far above the counter's bottom edge: behind it, with
## the counter drawn across their legs.
const CLERK_BEHIND: float = 26.0
const ENCOUNTER_SCRIPT: String = "res://src/world/encounter_trigger.gd"


static func own(root: Node, parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = root


## A walk-in [Door] covering [param rect] (level pixels).
static func add_door(root: Node, parent: Node, door_name: String, rect: Rect2, target_level: String, target_spawn: StringName, script_path: String = DOOR_SCRIPT) -> Area2D:
	var door := Area2D.new()
	door.set_script(load(script_path))
	door.name = door_name
	door.position = rect.get_center()
	door.set(&"target_level", target_level)
	door.set(&"target_spawn", target_spawn)
	own(root, parent, door)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	own(root, door, shape)
	return door


## Every way out of map [param map_id] onto the next one, and where people
## coming the other way step in. All from the street table (ADR 0027).
static func add_seams(root: Node, parent: Node, map_id: String) -> void:
	var hood: Neighborhood = load(NEIGHBORHOOD)
	var size: Vector2 = Vector2(hood.maps[map_id]["size"] as Vector2i) * TILE
	for seam: Dictionary in hood.seams:
		if seam["map"] != map_id:
			continue
		var to: String = seam["to"]
		var edge: String = seam["edge"]
		var east_west: bool = edge == "left" or edge == "right"
		var span: Vector2i = seam["span"]
		var here: Vector2 = hood.map_origin(map_id)
		var there: Vector2 = hood.map_origin(to)
		var low: float = (span.x - (here.y if east_west else here.x)) * TILE
		var length: float = (span.y - span.x + 1) * TILE
		var rect := Rect2(0.0, low, SEAM_DEPTH, length) if east_west else Rect2(low, 0.0, length, SEAM_DEPTH)
		var inward := Vector2.RIGHT if east_west else Vector2.DOWN
		if edge == "right":
			rect.position.x = size.x - SEAM_DEPTH
			inward = Vector2.LEFT
		elif edge == "bottom":
			rect.position.y = size.y - SEAM_DEPTH
			inward = Vector2.UP
		var door: Area2D = add_door(root, parent, "To_%s_by_%s" % [to, seam["street"]], rect,
				hood.maps[to]["scene"] as String, seam_spawn_id(hood, map_id, to, seam["street"] as String), SEAM_SCRIPT)
		door.set(&"map_offset", (here - there) * TILE)
		door.set(&"runs_east_west", east_west)
		var arrive: Vector2 = Vector2(_open_span(hood, to, edge, span)) * TILE
		door.set(&"open_range", arrive + (Vector2(20.0, -4.0) if east_west else Vector2(12.0, -12.0)))
		var at: Vector2 = rect.get_center()
		if east_west:
			at.x = SEAM_INSET[edge] if edge == "left" else size.x - SEAM_INSET[edge]
			at.y = low + 2.5 * TILE - 16.0
		else:
			at.y = SEAM_INSET[edge] if edge == "top" else size.y - SEAM_INSET[edge]
			at.x = low + 16.0
		add_spawn(root, parent, seam_spawn_id(hood, to, map_id, seam["street"] as String), at, inward)


## The cells people leaving by [param edge] can arrive on in map [param to],
## start and end (exclusive) in its own tiles. A sidewalk can be narrower on
## the far side, so cells built on there are left out.
static func _open_span(hood: Neighborhood, to: String, edge: String, span: Vector2i) -> Vector2i:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/data/%s_blockout.json" % hood.maps[to]["blockout"]))
	var solid: Dictionary[Vector2i, bool] = {}
	for entry: Array in data["solids"]:
		solid[Vector2i(int(entry[0]), int(entry[1]))] = true
	var origin := Vector2i(hood.map_origin(to))
	var size: Vector2i = hood.maps[to]["size"]
	var east_west: bool = edge == "left" or edge == "right"
	var offset: int = origin.y if east_west else origin.x
	var built_on: Callable = func(along: int) -> bool:
		for depth: int in 3:
			var cell := Vector2i(depth, along) if east_west else Vector2i(along, depth)
			if edge == "left":
				cell.x = size.x - 1 - depth
			elif edge == "top":
				cell.y = size.y - 1 - depth
			if solid.has(cell):
				return true
		return false
	var first: int = span.x - offset
	var last: int = span.y - offset
	while first < last and built_on.call(first):
		first += 1
	while last > first and built_on.call(last):
		last -= 1
	return Vector2i(first, last + 1)


## The spawn in [param to] for people arriving from [param from]:
## "from_150th", with the street added when two streets join the same maps.
static func seam_spawn_id(hood: Neighborhood, from: String, to: String, street: String) -> StringName:
	var joins: int = 0
	for seam: Dictionary in hood.seams:
		if seam["map"] == from and seam["to"] == to:
			joins += 1
	return StringName("from_" + from + ("_" + street if joins > 1 else ""))


## Puts the names of the streets meeting at shared tile [param at] on
## [param lamp].
static func add_lamp_sign(root: Node, lamp: Node2D, hood: Neighborhood, at: Vector2) -> void:
	var up: String = ""
	var across: String = ""
	for street: Dictionary in hood.streets_at(at):
		if Neighborhood.runs_north_south(street):
			up = street["sign"] if up == "" else up
		else:
			across = street["sign"] if across == "" else across
	if up == "":
		up = across
		across = ""
	var blades := Node2D.new()
	blades.set_script(load(LAMP_SIGN_SCRIPT))
	blades.name = "Sign"
	blades.set(&"left_text", up)
	blades.set(&"right_text", across)
	own(root, lamp, blades)


## A walk-in EncounterTrigger at [param at] with a [param size] touch area.
static func add_encounter(root: Node, parent: Node, trigger_name: String, at: Vector2, encounter_path: String, size: Vector2 = Vector2(28, 28), field_frames: String = "") -> Area2D:
	var trigger := Area2D.new()
	trigger.set_script(load(ENCOUNTER_SCRIPT))
	trigger.name = trigger_name
	trigger.position = at
	trigger.set(&"encounter", load(encounter_path))
	if not field_frames.is_empty():
		trigger.set(&"field_frames", load(field_frames))
	own(root, parent, trigger)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector2(0, -8)
	own(root, trigger, shape)
	return trigger


## Alex, walking behind [param leader] (James, 2026-12-17).
static func add_follower(root: Node, parent: Node, leader: Node2D) -> Node2D:
	var follower: Node2D = (load("res://src/actors/follower/follower.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	follower.name = "Alex"
	follower.position = leader.position + Vector2(0, -40)
	own(root, parent, follower)
	follower.set(&"leader", leader)
	return follower


static func add_spawn(root: Node, parent: Node, id: StringName, at: Vector2, facing: Vector2) -> Marker2D:
	var spawn := Marker2D.new()
	spawn.set_script(load(SPAWN_SCRIPT))
	spawn.name = "Spawn_" + String(id)
	spawn.set(&"id", id)
	spawn.position = at
	spawn.set(&"facing", facing)
	own(root, parent, spawn)
	return spawn


## Four world-boundary edges around a level of [param size_px].
static func add_bounds(root: Node, size_px: Vector2) -> void:
	var bounds := StaticBody2D.new()
	bounds.name = "Bounds"
	bounds.collision_mask = 0
	own(root, root, bounds)
	var edges: Array[Array] = [
		[Vector2.DOWN, 0.0], [Vector2.UP, -size_px.y],
		[Vector2.RIGHT, 0.0], [Vector2.LEFT, -size_px.x],
	]
	for i: int in edges.size():
		var shape := WorldBoundaryShape2D.new()
		shape.normal = edges[i][0]
		shape.distance = edges[i][1]
		var collision := CollisionShape2D.new()
		collision.name = "Edge%d" % i
		collision.shape = shape
		own(root, bounds, collision)


## The level's [DialogueBox], wired to lock [param player]. Loaded, not typed,
## for the same reason as doors (it reads GameState).
static func add_dialogue_box(root: Node, player: Node) -> CanvasLayer:
	var box: CanvasLayer = (load("res://src/ui/dialogue_box.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	own(root, root, box)
	box.unique_name_in_owner = true
	box.set(&"player", player)
	return box


## The shop menu and the item menu, wired to lock [param player]. Returns the
## shop menu for NPCs that sell things.
static func add_menus(root: Node, player: Node) -> CanvasLayer:
	var shop_menu := CanvasLayer.new()
	shop_menu.set_script(load("res://src/ui/shop_menu.gd"))
	shop_menu.name = "ShopMenu"
	own(root, root, shop_menu)
	shop_menu.unique_name_in_owner = true
	shop_menu.set(&"player", player)
	var item_menu := CanvasLayer.new()
	item_menu.set_script(load("res://src/ui/item_menu.gd"))
	item_menu.name = "ItemMenu"
	own(root, root, item_menu)
	item_menu.unique_name_in_owner = true
	item_menu.set(&"player", player)
	return shop_menu


## Keeps feet a step back from the front of a counter, so whoever stands at it
## reads as in front of it rather than in it: an invisible strip under the
## counter drawn at [param bottom_centre]. Draw the counter [constant
## COUNTER_APRON] higher than where people should stop. Talking across it still
## reaches (Npc.talk_reach).
static func add_counter_apron(root: Node, parent: Node, bottom_centre: Vector2, width: float) -> void:
	var apron := StaticBody2D.new()
	apron.name = "CounterApron"
	apron.position = bottom_centre + Vector2(0.0, COUNTER_APRON / 2.0)
	apron.collision_mask = 0
	own(root, parent, apron)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = Vector2(width, COUNTER_APRON)
	shape.shape = box
	own(root, apron, shape)


## James's painted room (art 05) over a placeholder interior: back.png at the
## origin, and each prop at its base (docs/art05/manifest.json "rooms") so it
## y-sorts like the block it replaces. [param blocks] names those blocks in
## prop order; they keep their collision and are only hidden, as is the
## drawn shell.
static func add_room_art(root: Node, world: Node, room: String, blocks: PackedStringArray) -> void:
	var folder: String = "res://assets/environment/whitestone/interiors/%s/" % room
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/art05/manifest.json"))
	var props: Array = manifest["rooms"][room]["props"]
	assert(props.size() == blocks.size(), "%s: one block for each prop" % room)
	var back := Sprite2D.new()
	back.name = "RoomArt"
	back.texture = load("res://assets/pt08/clothing_shop.png" if room == "clothing_shop" else folder + "back.png")
	back.centered = false
	back.z_index = -9
	own(root, root, back)
	(root.get_node(^"Shell") as CanvasItem).visible = false
	add_room_surround(root, room, back.texture.get_size())
	var scene: PackedScene = load("res://src/world/props/street_prop.tscn")
	for i: int in blocks.size():
		(world.get_node(NodePath(blocks[i])) as CanvasItem).visible = false
		var prop: Node2D = scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		prop.name = blocks[i] + "Art"
		prop.position = Vector2(props[i]["base"][0], props[i]["base"][1])
		prop.set(&"texture", load(folder + "%s.png" % props[i]["id"]))
		prop.set(&"base", Vector2i(props[i]["pivot"][0], props[i]["pivot"][1]))
		# Playtest 07 (docs/pt07): the taller counter and the fictional jersey.
		if room == "clothing_shop" and i == 0:
			prop.set(&"texture", load("res://assets/pt07/counter.png"))
			prop.set(&"base", Vector2i(80, 100))
		elif room == "clothing_shop" and blocks[i] == "Rack1":
			prop.set(&"texture", load("res://assets/pt07/queens.png"))
		own(root, world, prop)


## The Playtest 06 rooms (docs/pt06): furniture at people size (ADR 0028,
## docs/production/scale.md), each painted piece with its base, footprint and
## sort line in rooms.json.
const SCALED_ART: String = "res://assets/environment/pt06/%s/%s.png"
const SCALED_ROOMS: String = "res://docs/pt06/rooms.json"
## Pieces redrawn after Playtest 07 (docs/pt07), in place of the pictures
## above. Their bases and feet are in rooms.json like any other.
const REPLACED_ART: Dictionary[String, String] = {
	"bodega/prop_1": "res://assets/pt07/cooler.png",
	"bodega/prop_2": "res://assets/pt07/chips.png",
	"bodega/prop_3": "res://assets/pt07/chips.png",
	"bodega/prop_4": "res://assets/pt07/chips.png",
	"deli/prop_1": "res://assets/pt07/case.png",
	"barber_shop/prop_0": "res://assets/pt08/stations.png",
}


static func scaled_room(room: String) -> Dictionary:
	return (JSON.parse_string(FileAccess.get_file_as_string(SCALED_ROOMS)) as Dictionary)[room]


## One painted piece of [param room], by its id in rooms.json.
static func scaled_piece(room: String, id: String) -> Dictionary:
	for piece: Dictionary in scaled_room(room)["objects"]:
		if piece["id"] == id:
			return piece
	assert(false, "%s has no %s" % [room, id])
	return {}


## The room's painting, pixel for pixel.
static func add_scaled_back(root: Node, parent: Node, room: String, back_name: String) -> Sprite2D:
	var back := Sprite2D.new()
	back.name = back_name
	back.texture = load("res://assets/pt08/%s.png" % room)
	back.centered = false
	own(root, parent, back)
	return back


## A people-size shop over a placeholder interior, like [method add_room_art].
## [param blocks] names the block each piece replaces: the block is hidden and
## takes the piece's footprint, so the two can't drift apart. A piece with no
## block gets a footprint of its own ("<Piece>Feet").
static func add_scaled_shop(root: Node, world: Node, room: String, blocks: Dictionary[String, String], skip: Array[String] = []) -> void:
	var back: Sprite2D = add_scaled_back(root, root, room, "RoomArt")
	back.z_index = -9
	(root.get_node(^"Shell") as CanvasItem).visible = false
	add_room_surround(root, "deli" if room == "juniper_valley" else room, back.texture.get_size())
	for piece: Dictionary in scaled_room(room)["objects"]:
		var id: String = piece["id"]
		if skip.has(id):
			continue
		var piece_name: String = blocks.get(id, id.to_pascal_case())
		var feet: Array = piece["footprint"]
		if blocks.has(id):
			var block: PlaceholderBlock = world.get_node(NodePath(piece_name))
			block.visible = false
			block.position = Vector2(feet[0] + feet[2] / 2.0, feet[1] + feet[3])
			block.size = Vector2(feet[2], maxf(block.size.y, feet[3]))
			block.footprint_height = feet[3]
		elif not feet.is_empty():
			add_feet(root, world, piece_name + "Feet", Rect2(feet[0], feet[1], feet[2], feet[3]))
		add_scaled_piece(root, world, room, piece, piece_name + "Art")


## The piece's picture, sorted at its sort line.
static func add_scaled_piece(root: Node, world: Node, room: String, piece: Dictionary, prop_name: String) -> Node2D:
	var prop: Node2D = (load("res://src/world/props/street_prop.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	prop.name = prop_name
	prop.position = Vector2(piece["base"][0], piece["sort_y"])
	prop.set(&"texture", load(REPLACED_ART.get("%s/%s" % [room, piece["id"]], SCALED_ART % [room, piece["id"]])))
	prop.set(&"base", Vector2i(int(piece["pivot"][0]), int(piece["pivot"][1] + piece["sort_y"] - piece["base"][1])))
	prop.visible = piece["visible"]
	own(root, world, prop)
	return prop


## An invisible solid footprint.
static func add_feet(root: Node, parent: Node, feet_name: String, rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = feet_name
	body.position = rect.get_center()
	body.collision_mask = 0
	own(root, parent, body)
	var shape := CollisionShape2D.new()
	shape.name = "Shape"
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	own(root, body, shape)
	return body


const SURROUND_SIZE := Vector2(640, 384)
const SURROUND: String = "res://assets/environment/whitestone/interiors/surrounds/surround_%s.png"


## The backdrop around a room smaller than the screen, centred on it and
## drawn under it (docs/ART_REQUEST_ROOMS.md). A room without one (the
## pizzeria fills the screen) gets nothing.
static func add_room_surround(root: Node, room: String, size: Vector2) -> void:
	if not ResourceLoader.exists(SURROUND % room):
		return
	var around := Sprite2D.new()
	around.name = "Surround"
	around.texture = load(SURROUND % room)
	around.centered = false
	around.position = -((SURROUND_SIZE - size) / 2.0)
	around.z_index = -10
	own(root, root, around)


## A prop painted on its own canvas, placed by the canvas's bottom centre at
## [param at], in place of the block [param blocks_name] (which keeps its
## collision and is only hidden).
static func add_painted_block(root: Node, world: Node, block_name: String, texture: Texture2D, at: Vector2) -> void:
	(world.get_node(NodePath(block_name)) as CanvasItem).visible = false
	var prop: Node2D = (load("res://src/world/props/street_prop.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	prop.name = block_name + "Art"
	prop.position = at
	prop.set(&"texture", texture)
	prop.set(&"base", Vector2i(int(texture.get_width() / 2.0), texture.get_height()))
	own(root, world, prop)


## An NPC that talks through [param box]. [param talk_reach] grows its
## Interactable downward, for talking across a counter.
static func add_npc(root: Node, parent: Node, npc_name: String, at: Vector2, dialogue_path: String, box: Node, talk_reach: float = 0.0) -> Node2D:
	var npc: Node2D = (load("res://src/actors/npc/npc.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	npc.name = npc_name
	npc.position = at
	npc.set(&"dialogue_path", dialogue_path)
	own(root, parent, npc)
	npc.set(&"dialogue_box", box)
	npc.set(&"talk_reach", talk_reach)
	return npc


## The drawn floor, walls and door of a placeholder interior, over the tile
## walls (which go transparent and keep the collision).
static func add_interior_shell(root: Node, walls: TileMapLayer, size: Vector2, door_left: float,
		floor_style: int, floor_color: Color, wall_color: Color) -> void:
	walls.self_modulate = Color(1, 1, 1, 0)
	var shell := Node2D.new()
	shell.set_script(load("res://src/world/props/interior_shell.gd"))
	shell.name = "Shell"
	shell.z_index = -9
	shell.set(&"size", size)
	shell.set(&"door_left", door_left)
	shell.set(&"floor_style", floor_style)
	shell.set(&"floor_color", floor_color)
	shell.set(&"wall_color", wall_color)
	own(root, root, shell)
