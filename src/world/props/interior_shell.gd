@tool
class_name InteriorShell
extends Node2D
## Draws a placeholder room: floor, painted back wall, side walls and a way
## out that reads as a door. Stands in until James's interiors exist; the
## tile walls under it (made transparent) keep the collision.

enum Floor { TILE_CHECK, WOOD, LINOLEUM }

const TILE: float = 32.0
const BACK_ROWS: int = 3

## The room in pixels, and the left edge of its two-tile doorway.
@export var size: Vector2 = Vector2(448, 320)
@export var door_left: float = 192.0
@export var floor_style: Floor = Floor.TILE_CHECK
@export var floor_color: Color = Color(0.72, 0.68, 0.6)
@export var wall_color: Color = Color(0.55, 0.62, 0.6)


func _draw() -> void:
	_draw_floor()
	_draw_back_wall()
	var side := wall_color.darkened(0.55)
	var bottom: float = size.y - TILE
	for rect: Rect2 in [Rect2(0, BACK_ROWS * TILE, TILE, size.y - BACK_ROWS * TILE),
			Rect2(size.x - TILE, BACK_ROWS * TILE, TILE, size.y - BACK_ROWS * TILE),
			Rect2(0, bottom, door_left, TILE),
			Rect2(door_left + 2 * TILE, bottom, size.x - door_left - 2 * TILE, TILE)]:
		draw_rect(rect, side)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 4)), side.lightened(0.18))
	_draw_door(Vector2(door_left, bottom))


func _draw_floor() -> void:
	var area := Rect2(0, BACK_ROWS * TILE, size.x, size.y - BACK_ROWS * TILE)
	draw_rect(area, floor_color)
	var seam := floor_color.darkened(0.12)
	match floor_style:
		Floor.TILE_CHECK:
			for y: int in int(area.size.y / 16.0):
				for x: int in int(area.size.x / 16.0):
					if (x + y) % 2 == 0:
						draw_rect(Rect2(area.position + Vector2(x, y) * 16.0, Vector2(16, 16)), seam)
		Floor.WOOD:
			for y: int in int(area.size.y / 12.0):
				var at: float = area.position.y + y * 12.0
				draw_rect(Rect2(0, at, area.size.x, 1), seam)
				for x: int in int(area.size.x / 96.0) + 1:
					var joint: float = x * 96.0 + (y % 3) * 32.0
					if joint < area.size.x:
						draw_rect(Rect2(joint, at, 1, 12), seam)
		Floor.LINOLEUM:
			for x: int in int(area.size.x / TILE):
				draw_rect(Rect2(x * TILE, area.position.y, 1, area.size.y), seam)
			for y: int in int(area.size.y / TILE):
				draw_rect(Rect2(0, area.position.y + y * TILE, area.size.x, 1), seam)


func _draw_back_wall() -> void:
	var height: float = BACK_ROWS * TILE
	draw_rect(Rect2(0, 0, size.x, height), wall_color)
	draw_rect(Rect2(0, 0, size.x, 8), wall_color.darkened(0.35))
	# Wainscot and baseboard.
	draw_rect(Rect2(0, height - 30, size.x, 30), wall_color.darkened(0.2))
	draw_rect(Rect2(0, height - 32, size.x, 2), wall_color.lightened(0.2))
	for x: int in int(size.x / 24.0):
		draw_rect(Rect2(x * 24.0 + 12, height - 28, 1, 22), wall_color.darkened(0.32))
	draw_rect(Rect2(0, height - 6, size.x, 6), Color(0.2, 0.17, 0.16))


## A frame, a mat and daylight: the way back to the street.
func _draw_door(at: Vector2) -> void:
	var width: float = 2 * TILE
	draw_rect(Rect2(at, Vector2(width, TILE)), Color(0.86, 0.85, 0.78))
	draw_rect(Rect2(at + Vector2(0, TILE - 8), Vector2(width, 8)), Color(0.98, 0.96, 0.82))
	for x: float in [-6.0, width]:
		draw_rect(Rect2(at + Vector2(x, -8), Vector2(6, TILE + 8)), Color(0.36, 0.22, 0.12))
	draw_rect(Rect2(at + Vector2(8, -20), Vector2(width - 16, 16)), Color(0.32, 0.12, 0.12))
	draw_rect(Rect2(at + Vector2(11, -17), Vector2(width - 22, 10)), Color(0.45, 0.18, 0.16))
