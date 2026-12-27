extends SceneTree
## Builds the placeholder clothing and gear shop interior (the Jumbo 99 Cent
## spot on 150th Street at 12th Road, James 2026-12-17).
##
##   godot --headless --path . -s res://tools/build_clothing_shop.gd
##
## Writes src/levels/clothing_shop/clothing_shop.tscn: one room with a
## counter, clothing racks and a doorway at the bottom that leads back out to
## 150th Street. Layout and
## colours are placeholders, not a design. Overwrites the scene, so stop using
## it once the room is edited by hand.

const Parts := preload("res://tools/level_parts.gd")

const OUTPUT: String = "res://src/levels/clothing_shop/clothing_shop.tscn"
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
const COUNTER_DIALOGUE: String = "res://data/dialogue/clothing_shop_counter.txt"

const SHOP: String = "res://data/shops/clothing_shop.tres"

const COUNTER_COLOR: Color = Color(0.55, 0.35, 0.2)
const RACK_COLOR: Color = Color(0.45, 0.5, 0.6)
const MIRROR_COLOR: Color = Color(0.75, 0.85, 0.9)


func _initialize() -> void:
	var tile_set: TileSet = load("res://assets/placeholder/tiles/street_tiles.tres")
	var root := Node2D.new()
	root.set_script(load("res://src/levels/level.gd"))
	root.name = "ClothingShop"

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
			InteriorShell.Floor.WOOD, Color(0.62, 0.46, 0.3), Color(0.55, 0.58, 0.68))

	var block_scene: PackedScene = load("res://src/world/props/placeholder_block.tscn")
	# Counter on the left, the clerk behind it, customers in front.
	_add_block(root, world, block_scene, "Counter", Vector2(3.5 * TILE, 7 * TILE - Parts.COUNTER_APRON), Vector2(5 * TILE, 40), 24.0, COUNTER_COLOR, &"counter")
	Parts.add_counter_apron(root, world, Vector2(3.5 * TILE, 7 * TILE - Parts.COUNTER_APRON), 5 * TILE)
	_add_block(root, world, block_scene, "Mirror", Vector2(13 * TILE, BACK_WALL_ROWS * TILE + 24), Vector2(2 * TILE, 24), 24.0, MIRROR_COLOR, &"mirror")
	for i: int in 2:
		_add_block(root, world, block_scene, "Rack%d" % (i + 1), Vector2(11.5 * TILE, (6 + i * 2.5) * TILE), Vector2(4 * TILE, 16), 16.0, RACK_COLOR, &"clothes_rack")

	# Exit: a strip at the bottom of the doorway; the arrival spawn sits above it.
	var door_left: float = DOOR_COLUMNS[0] * TILE
	var door_width: float = DOOR_COLUMNS.size() * TILE
	var bottom: float = SIZE.y * TILE
	Parts.add_door(root, world, "ExitDoor", Rect2(door_left, bottom - 12.0, door_width, 12.0), STREET_LEVEL, &"clothing_shop_front")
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
	var counter_guy: Node2D = Parts.add_npc(root, world, "Clerk", Vector2(3.5 * TILE, 7 * TILE - Parts.COUNTER_APRON - Parts.CLERK_BEHIND - 9), COUNTER_DIALOGUE, box, 41.0)
	counter_guy.set(&"frames", load("res://assets/characters/townsfolk/clothing_clerk_frames.tres"))
	counter_guy.set(&"shop", load(SHOP))
	counter_guy.set(&"shop_menu", shop_menu)

	Parts.add_room_art(root, world, "clothing_shop", ["Counter", "Mirror", "Rack1", "Rack2"])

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
