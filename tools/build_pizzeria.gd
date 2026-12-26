extends SceneTree
## Builds the placeholder pizzeria interior.
##
##   godot --headless --path . -s res://tools/build_pizzeria.gd
##
## Writes src/levels/pizzeria/pizzeria.tscn: one room with a counter, two
## tables and a doorway at the bottom that leads back to 150th Street. Layout
## and colours are placeholders, not a design. Overwrites the scene, so stop
## using it once the room is edited by hand.

const Parts := preload("res://tools/level_parts.gd")

const OUTPUT: String = "res://src/levels/pizzeria/pizzeria.tscn"
const STREET_LEVEL: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const TILE: int = 32
const SOURCE: int = 0
const SIZE: Vector2i = Vector2i(20, 12)
## Doorway columns in the bottom wall.
const DOOR_COLUMNS: Array[int] = [9, 10]

const FLOOR: Vector2i = Vector2i(0, 8)
const WALL_TOP: Vector2i = Vector2i(0, 6)
const WALL: Vector2i = Vector2i(1, 6)
const WALL_WINDOW: Vector2i = Vector2i(2, 6)
## Rows of back wall at the top.
const BACK_WALL_ROWS: int = 3

## Placeholder lines until James writes the real ones.
const COUNTER_DIALOGUE: String = "res://data/dialogue/pizzeria_counter.txt"

const SHOP: String = "res://data/shops/pizzeria.tres"

const COUNTER_COLOR: Color = Color(0.55, 0.35, 0.2)
const TABLE_COLOR: Color = Color(0.75, 0.7, 0.6)

## The counter's foot: 12 px nearer than its old one, for a 47 px ledge
## (Playtest 06 scale standard, docs/production/scale.md). The clerk stays put.
const COUNTER_BASE: Vector2 = Vector2(SIZE.x * TILE / 2.0, 160.0)
const CLERK_Y: float = 122.0
const TABLES: Array[Vector2] = [Vector2(128, 280), Vector2(512, 280)]
const CHAIR_BEHIND: Vector2 = Vector2(0, -26)
const CHAIR_BEFORE: Vector2 = Vector2(0, 22)


func _initialize() -> void:
	var tile_set: TileSet = load("res://assets/placeholder/tiles/street_tiles.tres")
	var root := Node2D.new()
	root.set_script(load("res://src/levels/level.gd"))
	root.name = "Pizzeria"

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
			InteriorShell.Floor.TILE_CHECK, Color(0.86, 0.82, 0.74), Color(0.72, 0.36, 0.3))

	var block_scene: PackedScene = load("res://src/world/props/placeholder_block.tscn")
	# Every block's base and footprint is the one in docs/art05/manifest.json.
	_add_block(root, world, block_scene, "Counter", COUNTER_BASE, Vector2(12 * TILE, 52), 44.0, COUNTER_COLOR, &"pizza_counter")
	Parts.add_counter_apron(root, world, COUNTER_BASE, 12 * TILE)
	var blocks: PackedStringArray = ["Counter"]
	for n: int in TABLES.size():
		var at: Vector2 = TABLES[n]
		var table: String = "Table%d" % (n + 1)
		_add_block(root, world, block_scene, table, at, Vector2(72, 38), 30.0, TABLE_COLOR, &"cafe_table")
		_add_block(root, world, block_scene, table + "BackChair", at + CHAIR_BEHIND, Vector2(30, 46), 10.0, TABLE_COLOR)
		_add_block(root, world, block_scene, table + "FrontChair", at + CHAIR_BEFORE, Vector2(30, 46), 10.0, TABLE_COLOR)
		blocks.append_array([table, table + "BackChair", table + "FrontChair"])

	# Exit: a strip at the bottom of the doorway; the arrival spawn sits above it.
	var door_left: float = DOOR_COLUMNS[0] * TILE
	var door_width: float = DOOR_COLUMNS.size() * TILE
	var bottom: float = SIZE.y * TILE
	Parts.add_door(root, world, "ExitDoor", Rect2(door_left, bottom - 12.0, door_width, 12.0), STREET_LEVEL, &"pizzeria_front")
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
	var counter_guy: Node2D = Parts.add_npc(root, world, "CounterGuy", Vector2(COUNTER_BASE.x, CLERK_Y), COUNTER_DIALOGUE, box, 44.0)
	counter_guy.set(&"frames", load("res://assets/characters/townsfolk/pizza_counter_guy_frames.tres"))
	counter_guy.set(&"shop", load(SHOP))
	counter_guy.set(&"shop_menu", shop_menu)

	Parts.add_room_art(root, world, "pizzeria", blocks)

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
