extends Node2D
## Draws every collision shape and solid tile under [member root], on top of
## the level. Development only (SceneTree.debug_collisions_hint only takes
## effect when a scene loads, so this draws its own).

const BODY_COLOR := Color(1.0, 0.2, 0.2, 0.45)
const AREA_COLOR := Color(0.2, 0.7, 1.0, 0.35)

var root: Node
## Solid shapes and tiles; interaction and trigger areas.
var bodies: bool = true
var areas: bool = true


func _init() -> void:
	name = "DevCollisionView"
	z_index = RenderingServer.CANVAS_ITEM_Z_MAX
	z_as_relative = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if root != null:
		var screen: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
		_draw_node(root, screen.grow(64.0))


func _draw_node(node: Node, screen: Rect2) -> void:
	var shape := node as CollisionShape2D
	var polygon := node as CollisionPolygon2D
	if shape != null and shape.shape != null and not shape.disabled and _wanted(shape):
		draw_set_transform_matrix(global_transform.affine_inverse() * shape.global_transform)
		shape.shape.draw(get_canvas_item(), _color(shape))
	elif polygon != null and polygon.polygon.size() > 2 and not polygon.disabled and _wanted(polygon):
		draw_set_transform_matrix(global_transform.affine_inverse() * polygon.global_transform)
		draw_colored_polygon(polygon.polygon, _color(polygon))
	var layer := node as TileMapLayer
	if bodies and layer != null and layer.collision_enabled and layer.tile_set != null:
		_draw_tiles(layer, screen)
	for child: Node in node.get_children():
		_draw_node(child, screen)


func _draw_tiles(layer: TileMapLayer, screen: Rect2) -> void:
	var to_local_space: Transform2D = global_transform.affine_inverse() * layer.global_transform
	for cell: Vector2i in layer.get_used_cells():
		var at: Vector2 = layer.map_to_local(cell)
		if not screen.has_point(layer.global_transform * at):
			continue
		var data: TileData = layer.get_cell_tile_data(cell)
		if data == null:
			continue
		for physics: int in layer.tile_set.get_physics_layers_count():
			for i: int in data.get_collision_polygons_count(physics):
				draw_set_transform_matrix(to_local_space.translated_local(at))
				draw_colored_polygon(data.get_collision_polygon_points(physics, i), BODY_COLOR)


func _wanted(node: Node) -> bool:
	return areas if node.get_parent() is Area2D else bodies


static func _color(node: Node) -> Color:
	return AREA_COLOR if node.get_parent() is Area2D else BODY_COLOR
