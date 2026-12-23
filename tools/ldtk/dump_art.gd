extends SceneTree
## Writes what each Whitestone street scene draws (art tiles and sprites) to
## JSON, for tools/ldtk/add_art.py. Run through `tools/ttb.sh ldtk art`.
##
##   godot --headless --path . -s res://tools/ldtk/dump_art.gd -- <out dir>
##
## Scenes are instanced but never added to the tree, so nothing runs. Art a
## script paints in _draw (signs, placeholder blocks) and characters are left
## out. Rotated sprites are saved as turned copies in the out dir, because
## LDtk can't rotate.

const TABLE: String = "res://tools/data/whitestone_streets.json"

var _out: String
var _tiles: Array[Dictionary] = []
var _sprites: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	for map_id: String in table["maps"]:
		var path: String = table["maps"][map_id]["scene"]
		var scene: Node = (load(path) as PackedScene).instantiate()
		_tiles = []
		_sprites = []
		_walk(scene, Transform2D.IDENTITY, 0)
		var file := FileAccess.open(_out.path_join(map_id + ".json"), FileAccess.WRITE)
		file.store_string(JSON.stringify({"tiles": _tiles, "sprites": _sprites}))
		file.close()
		print("%s: %d tile layers, %d sprites" % [map_id, _tiles.size(), _sprites.size()])
		scene.free()
	quit(0)


func _walk(node: Node, parent: Transform2D, parent_z: int) -> void:
	var at: Transform2D = parent
	var z: int = parent_z
	if node is CanvasItem:
		var item := node as CanvasItem
		if not item.visible:
			return
		z = parent_z + item.z_index if item.z_as_relative else item.z_index
		if node is Node2D:
			at = parent * (node as Node2D).transform
	if node is TileMapLayer:
		# The level's own Ground and Buildings are the placeholder blockout
		# that the art covers.
		if not (node.name in [&"Ground", &"Buildings"] and node.get_parent().name != &"StreetArt"):
			_layer(node as TileMapLayer, at, z)
	elif node is Sprite2D:
		_sprite(node as Sprite2D, at, z)
	elif node is StreetProp:
		var prop := node as StreetProp
		if prop.texture != null:
			_add(prop.texture, at * -Vector2(prop.base), Rect2(Vector2.ZERO, prop.texture.get_size()), 0.0, Vector2.ONE, z, at.origin.y)
	for child: Node in node.get_children():
		if not (node is StreetProp and child.name == &"Sprite"):
			_walk(child, at, z)


func _layer(layer: TileMapLayer, at: Transform2D, z: int) -> void:
	var by_source: Dictionary[int, Array] = {}
	for cell: Vector2i in layer.get_used_cells():
		var source: int = layer.get_cell_source_id(cell)
		var region: Rect2i = (layer.tile_set.get_source(source) as TileSetAtlasSource) \
				.get_tile_texture_region(layer.get_cell_atlas_coords(cell))
		var where: Vector2 = at * Vector2(cell * layer.tile_set.tile_size)
		by_source.get_or_add(source, []).append([int(where.x), int(where.y), region.position.x, region.position.y])
	for source: int in by_source:
		var texture: Texture2D = (layer.tile_set.get_source(source) as TileSetAtlasSource).texture
		var cells: Array = by_source[source]
		cells.sort()
		_tiles.append({"name": String(layer.name), "z": z, "texture": texture.resource_path, "cells": cells})


func _sprite(sprite: Sprite2D, at: Transform2D, z: int) -> void:
	if sprite.texture == null:
		return
	var region := Rect2(Vector2.ZERO, sprite.texture.get_size())
	if sprite.region_enabled:
		region = sprite.region_rect
	var corner: Vector2 = sprite.offset - (region.size / 2.0 if sprite.centered else Vector2.ZERO)
	# The on-screen box of the sprite, after rotation and scale.
	var box := Rect2(at * corner, Vector2.ZERO)
	for point: Vector2 in [Vector2(region.size.x, 0), Vector2(0, region.size.y), region.size]:
		box = box.expand(at * (corner + point))
	_add(sprite.texture, box.position, region, at.get_rotation(), at.get_scale().abs(), z, at.origin.y)


func _add(texture: Texture2D, corner: Vector2, region: Rect2, rotation: float, scale: Vector2, z: int, ground_y: float) -> void:
	var path: String = texture.resource_path
	var quarter: int = posmod(roundi(rotation / (PI / 2.0)), 4)
	if quarter != 0:
		var image: Image = texture.get_image().get_region(Rect2i(region))
		image.decompress()
		for i: int in quarter:
			image.rotate_90(CLOCKWISE)
		path = "turned/%s_%d_%d_%d.png" % [path.get_file().get_basename(), quarter, int(region.size.x), int(region.size.y)]
		DirAccess.make_dir_recursive_absolute(_out.path_join("turned"))
		image.save_png(_out.path_join(path))
		region = Rect2(Vector2.ZERO, image.get_size())
	var size: Vector2 = region.size * (Vector2(scale.y, scale.x) if quarter % 2 == 1 else scale)
	_sprites.append({"texture": path, "x": roundi(corner.x), "y": roundi(corner.y), "w": roundi(size.x),
		"h": roundi(size.y), "region": [int(region.position.x), int(region.position.y), int(region.size.x), int(region.size.y)],
		"z": z, "ground": roundi(ground_y)})
