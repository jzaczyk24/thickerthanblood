extends SceneTree
## Builds the placeholder bodega interior (the 7-Eleven's spot on 150th
## Street, James 2026-12-17).
##
##   godot --headless --path . -s res://tools/build_bodega.gd
##
## Writes src/levels/bodega/bodega.tscn: one room with the counter beside the
## door, three aisles of shelves, a drinks cooler on the back wall and a
## doorway at the bottom that leads back out to the parking lot. Layout and
## colours are placeholders, not a design. Overwrites the scene, so stop using
## it once the room is edited by hand.

const Parts := preload("res://tools/level_parts.gd")

const OUTPUT: String = "res://src/levels/bodega/bodega.tscn"
const STREET_LEVEL: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const TILE: int = 32
const SOURCE: int = 0
const SIZE: Vector2i = Vector2i(16, 12)
## Doorway columns in the bottom wall.
const DOOR_COLUMNS: Array[int] = [7, 8]

const FLOOR: Vector2i = Vector2i(0, 8)
const WALL_TOP: Vector2i = Vector2i(0, 6)
const WALL: Vector2i = Vector2i(1, 6)
const WALL_WINDOW: Vector2i = Vector2i(2, 6)
## Rows of back wall at the top.
const BACK_WALL_ROWS: int = 3

## Placeholder lines until James writes the real ones.
const COUNTER_DIALOGUE: String = "res://data/dialogue/bodega_counter.txt"

const SHOP: String = "res://data/shops/bodega.tres"

const COUNTER_COLOR: Color = Color(0.55, 0.35, 0.2)
const SHELF_COLOR: Color = Color(0.7, 0.66, 0.55)
const COOLER_COLOR: Color = Color(0.55, 0.7, 0.8)


func _initialize() -> void:
	var tile_set: TileSet = load("res://assets/placeholder/tiles/street_tiles.tres")
	var root := Node2D.new()
	root.set_script(load("res://src/levels/level.gd"))
	root.name = "Bodega"

	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = tile_set
	ground.z_index = -10
	Parts.own(root, root, ground)
	Parts.add_bounds(root, Vector2(SIZE * TILE))

	var world := Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	Parts.own(root, root, world)
	var walls := TileMapLayer.new()
	walls.name = "Buildings"
	walls.tile_set = tile_set
	walls.y_sort_enabled = true
	Parts.own(root, world, walls)

	for y: int in SIZE.y:
		for x: int in SIZE.x:
			var cell := Vector2i(x, y)
			ground.set_cell(cell, SOURCE, FLOOR)
			if y < BACK_WALL_ROWS:
				var window: bool = y == BACK_WALL_ROWS - 1 and x % 4 == 2
				walls.set_cell(cell, SOURCE, WALL_WINDOW if window else WALL)
			elif x == 0 or x == SIZE.x - 1:
				walls.set_cell(cell, SOURCE, WALL_TOP)
			elif y == SIZE.y - 1 and x not in DOOR_COLUMNS:
				walls.set_cell(cell, SOURCE, WALL_TOP)

	Parts.add_interior_shell(root, walls, Vector2(SIZE * TILE), DOOR_COLUMNS[0] * TILE,
			InteriorShell.Floor.LINOLEUM, Color(0.66, 0.66, 0.6), Color(0.75, 0.68, 0.45))

	var block_scene: PackedScene = load("res://src/world/props/placeholder_block.tscn")
	# Counter on the left, the clerk behind it, customers in front.
	_add_block(root, world, block_scene, "Counter", Vector2(3.5 * TILE, 7 * TILE - Parts.COUNTER_APRON), Vector2(5 * TILE, 40), 24.0, COUNTER_COLOR, &"counter")
	Parts.add_counter_apron(root, world, Vector2(3.5 * TILE, 7 * TILE - Parts.COUNTER_APRON), 5 * TILE)
	_add_block(root, world, block_scene, "Cooler", Vector2(11 * TILE, BACK_WALL_ROWS * TILE + 24), Vector2(8 * TILE, 24), 24.0, COOLER_COLOR, &"cooler")
	for i: int in 3:
		_add_block(root, world, block_scene, "Shelf%d" % (i + 1), Vector2((9.5 + i * 2.0) * TILE, 8 * TILE), Vector2(24, 3 * TILE), 3 * TILE, SHELF_COLOR, &"shelf")

	# Exit: a strip at the bottom of the doorway; the arrival spawn sits above it.
	var door_left: float = DOOR_COLUMNS[0] * TILE
	var door_width: float = DOOR_COLUMNS.size() * TILE
	var bottom: float = SIZE.y * TILE
	Parts.add_door(root, world, "ExitDoor", Rect2(door_left, bottom - 12.0, door_width, 12.0), STREET_LEVEL, &"bodega_front")
	var spawn_at := Vector2(door_left + door_width / 2.0, bottom - 32.0)
	Parts.add_spawn(root, world, &"entrance", spawn_at, Vector2.UP)

	var player: Player = (load("res://src/actors/player/player.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	player.name = "Player"
	player.position = spawn_at
	Parts.own(root, world, player)
	player.unique_name_in_owner = true
	Parts.add_follower(root, world, player)

	var camera: GameCamera = (load("res://src/camera/game_camera.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	Parts.own(root, root, camera)
	camera.unique_name_in_owner = true
	camera.target = player
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = SIZE.x * TILE
	camera.limit_bottom = SIZE.y * TILE

	var overlay: CanvasLayer = (load("res://src/debug/debug_overlay.tscn") as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	Parts.own(root, root, overlay)
	overlay.set(&"player", player)
	var box: CanvasLayer = Parts.add_dialogue_box(root, player)
	var shop_menu: CanvasLayer = Parts.add_menus(root, player)
	# Behind the counter; the talk area reaches over it to the customer side.
	var counter_guy: Node2D = Parts.add_npc(root, world, "Clerk", Vector2(3.5 * TILE, 7 * TILE - Parts.COUNTER_APRON - Parts.CLERK_BEHIND), COUNTER_DIALOGUE, box, 32.0)
	counter_guy.set(&"frames", load("res://assets/characters/townsfolk/bodega_clerk_frames.tres"))
	counter_guy.set(&"shop", load(SHOP))
	counter_guy.set(&"shop_menu", shop_menu)
	# Substory #01, Pinche Gato (Scene 5): the clerk has the tuna.
	var marker := Node2D.new()
	marker.set_script(load("res://src/world/neighborhood/quest_marker.gd"))
	marker.name = "QuestMarker"
	marker.set(&"quest_id", &"substory_01_pinche_gato")
	marker.set(&"stages", [4] as Array[int])
	Parts.own(root, counter_guy, marker)

	Parts.add_scaled_shop(root, world, "bodega", {"prop_0": "Counter", "prop_1": "Cooler", "prop_2": "Shelf1", "prop_3": "Shelf2", "prop_4": "Shelf3"})

	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUTPUT)
	print("Saved %s: %s" % [OUTPUT, error_string(err)])
	root.free()
	quit(0 if err == OK else 1)


func _add_block(root: Node, parent: Node, scene: PackedScene, block_name: String, at: Vector2, size: Vector2, footprint: float, color: Color, style: StringName = &"") -> void:
	var block: PlaceholderBlock = scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	block.name = block_name
	block.position = at
	block.size = size
	block.footprint_height = footprint
	block.color = color
	block.style = style
	Parts.own(root, parent, block)
