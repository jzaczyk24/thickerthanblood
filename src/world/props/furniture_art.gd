class_name FurnitureArt
extends RefCounted
## Placeholder furniture drawn from flat shapes, so a counter reads as a
## counter and stock as stock until James's interiors exist. Everything stays
## inside the block's rectangle.

const GOODS: Array[Color] = [Color(0.78, 0.24, 0.2), Color(0.9, 0.72, 0.25), Color(0.24, 0.5, 0.3),
	Color(0.22, 0.36, 0.66), Color(0.9, 0.88, 0.8), Color(0.55, 0.3, 0.55)]


static func draw(on: CanvasItem, style: StringName, rect: Rect2, color: Color) -> void:
	match style:
		&"counter":
			_counter(on, rect, color)
		&"pizza_counter":
			_counter(on, rect, color)
			for i: int in int((rect.size.x - 96) / 56.0):
				var at: Vector2 = rect.position + Vector2(40 + i * 56, 7)
				on.draw_circle(at, 7, Color(0.85, 0.6, 0.3))
				on.draw_circle(at, 5, Color(0.93, 0.78, 0.35))
				for dot: Vector2 in [Vector2(-2, -1), Vector2(2, 1), Vector2(0, 3)]:
					on.draw_rect(Rect2(at + dot, Vector2(2, 2)), GOODS[0])
		&"deli_case":
			_box(on, rect, Color(0.82, 0.84, 0.86))
			var glass: Rect2 = rect.grow(-3)
			on.draw_rect(glass, Color(0.55, 0.75, 0.82))
			for i: int in int(glass.size.x / 20.0):
				on.draw_rect(Rect2(glass.position + Vector2(i * 20 + 3, 6), Vector2(14, glass.size.y - 9)),
						[Color(0.82, 0.45, 0.42), Color(0.95, 0.8, 0.35), Color(0.9, 0.62, 0.55)][i % 3])
			on.draw_rect(Rect2(glass.position, Vector2(glass.size.x, 2)), Color.WHITE)
		&"cooler":
			_box(on, rect, Color(0.3, 0.34, 0.4))
			for door: int in int(rect.size.x / 32.0):
				var pane := Rect2(rect.position + Vector2(door * 32 + 3, 3), Vector2(26, rect.size.y - 5))
				on.draw_rect(pane, Color(0.5, 0.68, 0.8))
				for row: int in 2:
					for i: int in 4:
						on.draw_rect(Rect2(pane.position + Vector2(3 + i * 6, 3 + row * 9), Vector2(4, 7)),
								GOODS[(door + row + i) % GOODS.size()])
				on.draw_rect(Rect2(pane.position + Vector2(22, 6), Vector2(2, 8)), Color.WHITE)
		&"shelf":
			_box(on, rect, color.darkened(0.25))
			for row: int in int((rect.size.y - 4) / 12.0):
				for i: int in 2:
					on.draw_rect(Rect2(rect.position + Vector2(3 + i * 10, 3 + row * 12), Vector2(8, 8)),
							GOODS[(row * 2 + i + int(absf(rect.position.y))) % GOODS.size()])
		&"tv_shelf":
			_box(on, rect, Color(0.36, 0.27, 0.2))
			for i: int in int(rect.size.x / 32.0):
				var tv := Rect2(rect.position + Vector2(i * 32 + 4, 2), Vector2(24, rect.size.y - 5))
				_box(on, tv, Color(0.2, 0.2, 0.23))
				on.draw_rect(tv.grow(-3), Color(0.34, 0.5, 0.56))
				on.draw_line(tv.position + Vector2(5, tv.size.y - 6), tv.position + Vector2(11, 5), Color(0.75, 0.88, 0.9), 1.0)
		&"barber_chair":
			var mid: float = rect.position.x + rect.size.x / 2.0
			on.draw_rect(Rect2(mid - 9, rect.end.y - 4, 18, 4), Color(0.72, 0.74, 0.78))
			on.draw_rect(Rect2(mid - 2, rect.end.y - 12, 4, 8), Color(0.55, 0.57, 0.62))
			_box(on, Rect2(mid - 11, rect.position.y, 22, 15), color)
			_box(on, Rect2(mid - 14, rect.end.y - 15, 28, 7), color.lightened(0.15))
		&"mirror":
			_box(on, rect, Color(0.42, 0.3, 0.18))
			var glass: Rect2 = rect.grow(-2)
			on.draw_rect(glass, color)
			for i: int in int(glass.size.x / 48.0):
				var at: Vector2 = glass.position + Vector2(i * 48 + 8, glass.size.y)
				on.draw_line(at, at + Vector2(glass.size.y, -glass.size.y), Color.WHITE, 1.0)
		&"clothes_rack":
			on.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)), Color(0.75, 0.77, 0.8))
			for x: float in [rect.position.x, rect.end.x - 2]:
				on.draw_rect(Rect2(x, rect.position.y, 2, rect.size.y), Color(0.55, 0.57, 0.62))
			for i: int in int((rect.size.x - 8) / 11.0):
				_box(on, Rect2(rect.position + Vector2(5 + i * 11, 2), Vector2(9, rect.size.y - 4)),
						GOODS[(i + int(absf(rect.position.y))) % GOODS.size()])
		&"cafe_table":
			for x: float in [rect.position.x, rect.end.x - 9]:
				_box(on, Rect2(x, rect.position.y, 9, rect.size.y), Color(0.45, 0.28, 0.16))
			_box(on, Rect2(rect.position + Vector2(6, 6), rect.size - Vector2(12, 14)), Color(0.93, 0.9, 0.84))
			for i: int in int((rect.size.x - 12) / 8.0):
				on.draw_rect(Rect2(rect.position + Vector2(6 + i * 8, 6 + (i % 2) * 8), Vector2(8, 8)), GOODS[0])
			on.draw_rect(Rect2(rect.position + Vector2(rect.size.x / 2.0 - 2, rect.size.y - 8), Vector2(4, 8)), Color(0.3, 0.3, 0.32))
		&"cabinets":
			_box(on, rect, color)
			on.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6)), color.lightened(0.3))
			for i: int in int(rect.size.x / 32.0):
				var door := Rect2(rect.position + Vector2(i * 32 + 3, 9), Vector2(26, rect.size.y - 12))
				on.draw_rect(door, color.darkened(0.12))
				on.draw_rect(Rect2(door.position + Vector2(20, 3), Vector2(2, 4)), Color(0.25, 0.25, 0.28))
			on.draw_rect(Rect2(rect.position + Vector2(40, 0), Vector2(28, 5)), Color(0.55, 0.62, 0.68))
		&"table":
			for x: float in [rect.position.x + 4, rect.end.x - 8]:
				on.draw_rect(Rect2(x, rect.position.y + 8, 4, rect.size.y - 8), color.darkened(0.45))
			_box(on, Rect2(rect.position, Vector2(rect.size.x, rect.size.y - 12)), color)
		&"urn":
			_box(on, Rect2(rect.position + Vector2(2, 6), rect.size - Vector2(4, 6)), Color(0.75, 0.77, 0.8))
			_box(on, Rect2(rect.position + Vector2(4, 0), Vector2(rect.size.x - 8, 7)), Color(0.55, 0.57, 0.62))
			on.draw_rect(Rect2(rect.position + Vector2(rect.size.x / 2.0 - 2, rect.size.y - 10), Vector2(4, 4)), Color(0.15, 0.1, 0.08))
		&"closet":
			_box(on, rect, Color(0.5, 0.33, 0.2))
			on.draw_rect(rect.grow(-4), Color(0.56, 0.38, 0.23))
			on.draw_circle(Vector2(rect.end.x - 7, rect.position.y + rect.size.y / 2.0), 2.0, Color(0.85, 0.72, 0.35))
		&"crucifix":
			var mid: float = rect.position.x + rect.size.x / 2.0
			on.draw_rect(Rect2(mid - 2, rect.position.y, 4, rect.size.y), Color(0.3, 0.18, 0.1))
			on.draw_rect(Rect2(mid - 8, rect.position.y + 6, 16, 4), Color(0.3, 0.18, 0.1))
			on.draw_line(Vector2(mid - 9, rect.end.y - 6), Vector2(mid + 9, rect.position.y + 10), Color(0.62, 0.66, 0.3), 2.0)
		&"lawn_chair":
			# Aluminium frame, webbed seat and back.
			on.draw_rect(Rect2(rect.position + Vector2(5, -10), Vector2(rect.size.x - 10, 11)), color.darkened(0.2))
			on.draw_rect(Rect2(rect.position + Vector2(7, -8), Vector2(rect.size.x - 14, 3)), Color(0.9, 0.9, 0.86))
			on.draw_rect(Rect2(rect.position + Vector2(2, 0), Vector2(rect.size.x - 4, 5)), color)
			for x: float in [rect.position.x + 3, rect.end.x - 5]:
				on.draw_rect(Rect2(x, rect.position.y + 5, 2, rect.size.y - 5), Color(0.75, 0.77, 0.8))
		&"couch":
			_box(on, Rect2(rect.position + Vector2(0, -8), Vector2(rect.size.x, 16)), color.darkened(0.15))
			_box(on, Rect2(rect.position + Vector2(0, 6), Vector2(rect.size.x, rect.size.y - 8)), color)
			for x: float in [rect.position.x, rect.end.x - 8]:
				_box(on, Rect2(x, rect.position.y, 8, rect.size.y - 2), color.lightened(0.12))
			on.draw_rect(Rect2(rect.position + Vector2(rect.size.x / 2.0, 7), Vector2(1, rect.size.y - 10)), color.darkened(0.4))
		&"bike_rack":
			for i: int in 3:
				var x: float = rect.position.x + 3 + i * 7
				on.draw_rect(Rect2(x, rect.position.y, 2, rect.size.y), color)
				on.draw_rect(Rect2(x + 3, rect.position.y, 2, rect.size.y), color.darkened(0.3))
				on.draw_rect(Rect2(x, rect.position.y, 5, 2), color)
			on.draw_rect(Rect2(rect.position.x, rect.end.y - 2, rect.size.x, 2), color.darkened(0.45))
		&"partition":
			_box(on, rect, color)
			on.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6)), color.lightened(0.25))
		_:
			on.draw_rect(rect, color)


## A shape with a one-pixel dark edge.
static func _box(on: CanvasItem, rect: Rect2, color: Color) -> void:
	on.draw_rect(rect, color.darkened(0.55))
	on.draw_rect(rect.grow(-1), color)


static func _counter(on: CanvasItem, rect: Rect2, color: Color) -> void:
	_box(on, rect, color)
	# The top he'd lay money on, then the panelled front.
	on.draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2(rect.size.x - 2, 13)), color.lightened(0.35))
	for i: int in int(rect.size.x / 24.0):
		on.draw_rect(Rect2(rect.position + Vector2(i * 24 + 6, 18), Vector2(14, rect.size.y - 22)), color.darkened(0.18))
	var till: Vector2 = rect.position + Vector2(rect.size.x - 34, 1)
	_box(on, Rect2(till, Vector2(22, 12)), Color(0.62, 0.63, 0.66))
	on.draw_rect(Rect2(till + Vector2(4, 2), Vector2(10, 4)), Color(0.35, 0.75, 0.45))
