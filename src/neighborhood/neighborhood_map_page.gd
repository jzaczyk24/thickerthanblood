class_name NeighborhoodMapPage
extends Control
## Draws the [NeighborhoodMap]: streets, names, places and marks on the
## left, the legend on the right. Names and marks come from the [Neighborhood]
## table and the map's questions about progress; nothing is stored here.
## Where the neighborhood has a ground picture drawn from its LDtk project
## (tools/ldtk/map_image.py), it replaces the plain street lines. Under it,
## [member Neighborhood.context] shows what lies where no map is built.

const GROUND_IMAGE: String = "res://data/neighborhoods/%s_map.png"
const PAPER: Color = Color(0.05, 0.065, 0.16)
const LAND: Color = Color(0.36, 0.45, 0.33)
## Blocks between the streets that nobody walks.
const BLOCKS: Color = Color(0.27, 0.34, 0.3)
## Surroundings nobody can reach, kept close to BLOCKS so they never read as
## a way through.
const FAR_ROAD: Color = Color(0.4, 0.43, 0.42)
const FAR_GREEN: Color = Color(0.25, 0.36, 0.27)
const FAR_WOODS: Color = Color(0.22, 0.31, 0.26)
const ROAD: Color = Color(0.9, 0.87, 0.78)
const INK: Color = Color(0.12, 0.12, 0.2)
const TEXT: Color = Color(0.95, 0.95, 0.97)
const TITLE: Color = Color(1.0, 0.88, 0.45)
const SHOP: Color = Color(0.78, 0.2, 0.2)
const LANDMARK: Color = Color(0.45, 0.3, 0.62)
const CLOSED: Color = Color(0.4, 0.4, 0.42)
const BUS: Color = Color(0.13, 0.36, 0.72)
const NEW_STORY: Color = Color(1.0, 0.85, 0.2)
const ACTIVE: Color = Color(1.0, 0.45, 0.15)
const ENDS: Color = Color(0.85, 0.25, 0.15)

const AREA: Rect2 = Rect2(10, 30, 444, 300)
const SIDE_X: float = 466.0
const SIDE_WIDTH: float = 164.0
## Legend rows, and the closer spacing used when everything found and every
## active objective would not fit above the footer at the usual one.
const ROW: float = 15.0
const TIGHT_ROW: float = 13.0
## The marks above the places: you, story, objective, bus, crosswalk, closed.
const KEY_ROWS: int = 6
const SUBWAY: Color = Color(0.17, 0.55, 0.31)
## The footer rule, this far above the bottom edge; nothing is drawn past it.
const FOOTER: float = 26.0
const MORE: String = "+%d more in Side stories"
## Centre-to-centre room two marks need, and a mark needs beside the arrow.
const MARK_GAP: float = 13.0
const ARROW_GAP: float = 16.0
const SMALL: int = 8
const NORMAL: int = 10

var map: NeighborhoodMap
## The LDtk ground picture, null for a neighborhood without one.
var ground: Texture2D

## Which screenful of places the legend shows.
var legend_page: int = 0

var _font: Font
var _scale: float = 1.0
var _corner: Vector2


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	var picture: String = GROUND_IMAGE % map.hood.id
	if ResourceLoader.exists(picture):
		ground = load(picture)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var bounds: Rect2 = map.hood.bounds()
	_scale = minf(AREA.size.x / bounds.size.x, AREA.size.y / bounds.size.y)
	_corner = AREA.position + (AREA.size - bounds.size * _scale) / 2.0 - bounds.position * _scale


## A shared-tile position on the page.
func to_page(tiles: Vector2) -> Vector2:
	return _corner + tiles * _scale


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	draw_rect(Rect2(6, 5, 449, 21), Color("662332"))
	draw_rect(Rect2(6, 26, 449, 1), TITLE)
	draw_rect(Rect2(460, 5, 176, size.y - 10), Color("192151"))
	draw_line(Vector2(460, 5), Vector2(460, size.y - 5), Color("7c87b2"))
	draw_line(Vector2(466, 26), Vector2(630, 26), Color("7c87b2"))
	draw_line(Vector2(466, size.y - 26), Vector2(630, size.y - 26), Color("7c87b2"))
	_text(Vector2(12, 20), map.hood.display_name, 14, TITLE)
	draw_rect(Rect2(to_page(map.hood.bounds().position), map.hood.bounds().size * _scale), BLOCKS)
	_draw_context()
	if ground != null:
		draw_texture_rect(ground, Rect2(to_page(map.hood.bounds().position), map.hood.bounds().size * _scale), false)
	else:
		for map_id: String in map.hood.maps:
			draw_rect(Rect2(to_page(map.hood.map_origin(map_id)), Vector2(map.hood.maps[map_id]["size"] as Vector2i) * _scale), LAND)
	_draw_streets()
	_draw_marks()
	_draw_side()


func _draw_context() -> void:
	for item: Dictionary in map.hood.context:
		var points := PackedVector2Array()
		for point: Vector2 in item["points"]:
			points.append(to_page(point))
		if item["kind"] == "green":
			draw_colored_polygon(points, FAR_WOODS if item["wooded"] else FAR_GREEN)
	# Roads over every green.
	for item: Dictionary in map.hood.context:
		if item["kind"] != "road":
			continue
		var width: float = float(item["width"]) * _scale
		var points := PackedVector2Array()
		for point: Vector2 in item["points"]:
			points.append(to_page(point))
		draw_polyline(points, FAR_ROAD, width)
		for i: int in range(1, points.size() - 1):
			draw_circle(points[i], width / 2.0, FAR_ROAD)


func _draw_streets() -> void:
	var lines: Array[Dictionary] = []
	if ground == null:
		lines = map.hood.streets
	for street: Dictionary in lines:
		var width: float = float(street["width"]) * _scale
		var points := PackedVector2Array()
		for point: Vector2 in street["points"]:
			points.append(to_page(point))
		draw_polyline(points, ROAD, width)
		for i: int in range(1, points.size() - 1):
			draw_circle(points[i], width / 2.0, ROAD)
	for at: Vector2 in map.hood.crossings():
		_crossing(to_page(at))
	for end: Vector2 in map.hood.boundary_ends():
		_road_end(end)
	for street: Dictionary in map.hood.streets:
		_street_name(street)


## Crosswalk bars round an intersection.
func _crossing(at: Vector2) -> void:
	for i: int in 4:
		var way: Vector2 = Vector2.RIGHT.rotated(i * PI / 2.0)
		for bar: int in [-1, 0, 1]:
			var from: Vector2 = at + way * 7.0 + way.orthogonal() * bar * 3.0
			draw_line(from, from + way * 3.0, Color(INK, 0.55), 1.0)


## A place's kind as drawn: "closed" while its story access is not granted.
func _kind(place: Dictionary) -> String:
	return place["kind"] if Neighborhood.is_open(place, GameState.get_flag) else "closed"


## A bar across a street that stops at the edge of what's built.
func _road_end(end: Vector2) -> void:
	var street: Dictionary = map.hood.streets_at(end, 0.0)[0]
	var points: PackedVector2Array = street["points"]
	var along: Vector2 = (points[1] - points[0]) if points[0] == end else (points[-1] - points[-2])
	var across: Vector2 = along.normalized().orthogonal() * (float(street["width"]) * _scale / 2.0)
	draw_line(to_page(end) - across, to_page(end) + across, ENDS, 3.0)


## The name along the street's longest stretch, at the spot on it farthest
## from crossings.
func _street_name(street: Dictionary) -> void:
	var points: PackedVector2Array = street["points"]
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	for i: int in points.size() - 1:
		if points[i].distance_to(points[i + 1]) > a.distance_to(b):
			a = points[i]
			b = points[i + 1]
	var text: String = street["name"]
	var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, NORMAL).x
	var half: float = width / 2.0 / _scale / maxf(a.distance_to(b), 0.01)
	var best: Vector2 = (a + b) / 2.0
	var room: float = -1.0
	for step: int in range(0, 41):
		var t: float = step / 40.0
		if t < half or t > 1.0 - half:
			continue
		var at: Vector2 = a.lerp(b, t)
		var gap: float = INF
		for crossing: Vector2 in map.hood.crossings():
			gap = minf(gap, at.distance_to(crossing))
		if gap > room + 0.5:
			room = gap
			best = at
	var angle: float = (b - a).angle()
	if angle > PI / 2.0 - 0.01:
		angle -= PI
	draw_set_transform(to_page(best), angle)
	if half > 0.5:
		# Longer than its street: beside it, on the south side, back from
		# the crossing at its far end.
		var below: float = float(street["width"]) * _scale / 2.0 + 14.0
		draw_string(_font, Vector2(-width / 2.0 - 46.0, below), text, HORIZONTAL_ALIGNMENT_LEFT, -1, NORMAL, TEXT)
	else:
		draw_string(_font, Vector2(-width / 2.0, 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, NORMAL, INK)
	draw_set_transform(Vector2.ZERO)


func _draw_marks() -> void:
	for stop: Dictionary in map.hood.bus_stops:
		_bus(to_page(map.hood.shared_cell(stop)))
	var player_at: Vector2 = to_page(map.player_spot())
	var number: int = 0
	var places: Array[Array] = []
	var stories: Array[Dictionary] = []
	var wanted: Array[Vector2] = []
	for place: Dictionary in map.hood.places:
		number += 1
		if map.is_found(place):
			places.append([number, _kind(place)])
			wanted.append(to_page(map.hood.shared_cell(place)))
	for mark: Dictionary in map.story_marks():
		var at: Vector2 = to_page(mark["at"])
		if float(mark["area"]) > 0.0:
			draw_circle(at, float(mark["area"]) * _scale, Color(ACTIVE, 0.3))
			draw_arc(at, float(mark["area"]) * _scale, 0.0, TAU, 32, ACTIVE, 1.0)
		else:
			stories.append(mark)
			wanted.append(at + Vector2(0, -9))
	var subways: Array[Vector2] = entrances()
	var all: Array[Vector2] = subways.duplicate()
	all.append_array(wanted)
	var spots: Array[Vector2] = spread(player_at, all)
	for i: int in subways.size():
		_subway(spots[i])
	spots = spots.slice(subways.size())
	for i: int in places.size():
		_place(spots[i], places[i][0] as int, places[i][1] as String)
	for i: int in stories.size():
		var at: Vector2 = spots[places.size() + i]
		if stories[i]["kind"] == "active":
			_objective(at)
		else:
			_new_story(at)
	_player(player_at, map.level.player.facing)


## Subway entrances on the page, one mark for those that would pile up.
func entrances() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for mark: Dictionary in map.hood.marks:
		if mark["kind"] != "subway":
			continue
		var at: Vector2 = to_page(map.hood.shared_cell(mark))
		if not out.any(func(other: Vector2) -> bool: return other.distance_to(at) < MARK_GAP):
			out.append(at)
	return out


## [param wanted] mark positions, moved just enough that no mark covers
## another or the arrow at [param arrow]. The arrow never moves.
static func spread(arrow: Vector2, wanted: Array[Vector2]) -> Array[Vector2]:
	var placed: Array[Vector2] = []
	for spot: Vector2 in wanted:
		var at: Vector2 = spot
		for attempt: int in 8:
			var moved: bool = false
			for i: int in placed.size() + 1:
				var other: Vector2 = arrow if i == placed.size() else placed[i]
				var gap: float = ARROW_GAP if i == placed.size() else MARK_GAP
				if at.distance_to(other) < gap - 0.01:
					var away: Vector2 = Vector2.RIGHT if at.is_equal_approx(other) else other.direction_to(at)
					at = other + away * gap
					moved = true
			if not moved:
				break
		placed.append(at)
	return placed


func _draw_side() -> void:
	var layout: Dictionary = side_layout()
	var pitch: float = layout["row"]
	var y: float = 20.0
	var street: String = map.current_street()
	if not map.inside.is_empty():
		street = "%s (inside)" % map.inside["name"]
	_text(Vector2(SIDE_X, y), street, NORMAL, TITLE)
	y += 18.0
	_player(Vector2(SIDE_X + 6, y - 3), Vector2.UP)
	y = _row(y, "You", pitch)
	_new_story(Vector2(SIDE_X + 6, y - 3))
	y = _row(y, "Side story", pitch)
	_objective(Vector2(SIDE_X + 6, y - 3))
	y = _row(y, "Objective", pitch)
	_bus(Vector2(SIDE_X + 6, y - 3))
	y = _row(y, "Bus stop", pitch)
	if not map.hood.marks.is_empty():
		_subway(Vector2(SIDE_X + 6, y - 3))
		y = _row(y, "Subway (7)", pitch)
	_crossing_key(Vector2(SIDE_X + 1, y - 6))
	y = _row(y, "Crosswalk", pitch)
	draw_line(Vector2(SIDE_X + 6, y - 8), Vector2(SIDE_X + 6, y + 1), ENDS, 3.0)
	y = _row(y, "Street closed", pitch)
	draw_line(Vector2(SIDE_X, y - 6), Vector2(630, y - 6), Color("6573a3"))
	y += 4.0
	var number: int = 0
	var listed: Array[Array] = []
	for place: Dictionary in map.hood.places:
		number += 1
		if map.is_found(place):
			listed.append([number, place])
	var per_page: int = layout["per_page"]
	var pages: int = page_count(listed.size(), per_page)
	legend_page = posmod(legend_page, pages)
	for entry: Array in listed.slice(legend_page * per_page, (legend_page + 1) * per_page):
		var place: Dictionary = entry[1]
		_place(Vector2(SIDE_X + 6, y - 3), entry[0] as int, _kind(place))
		y = _row(y, place["name"] + (" (closed)" if _kind(place) == "closed" else ""), pitch)
	if pages > 1:
		_text(Vector2(SIDE_X, y), "< Left / Right >   %d of %d" % [legend_page + 1, pages], NORMAL, NEW_STORY)
	var lines: PackedStringArray = map.objectives()
	if not lines.is_empty():
		y += 6.0
		for i: int in layout["shown"] as int:
			draw_multiline_string(_font, Vector2(SIDE_X, y), lines[i], HORIZONTAL_ALIGNMENT_LEFT, SIDE_WIDTH, NORMAL, -1, NEW_STORY)
			y += _tall(lines[i]) + 2.0
		if (layout["shown"] as int) < lines.size():
			_text(Vector2(SIDE_X, y), MORE % (lines.size() - (layout["shown"] as int)), NORMAL, NEW_STORY)
	_text(Vector2(SIDE_X, size.y - 12.0), "%s / %s  Close" % [map.button_name(), map.close_button_name()], NORMAL, TEXT)
	_text(Vector2(AREA.end.x - 18.0, 20), "N", NORMAL, TEXT)
	draw_colored_polygon(PackedVector2Array([Vector2(AREA.end.x - 5, 10), Vector2(AREA.end.x - 1, 20), Vector2(AREA.end.x - 9, 20)]), TEXT)


## How the legend fits this page: the row spacing, how many objectives are
## written out (whole ones, in story order) and the lowest pixel they reach.
func side_layout() -> Dictionary:
	var places: int = 0
	for place: Dictionary in map.hood.places:
		if map.is_found(place):
			places += 1
	var heights: Array[float] = []
	for line: String in map.objectives():
		heights.append(_tall(line) + 2.0)
	var total: float = 0.0
	for height: float in heights:
		total += height
	var limit: float = size.y - FOOTER
	var key_rows: int = KEY_ROWS + (0 if map.hood.marks.is_empty() else 1)
	# A long list is read a screenful at a time, leaving a row for the turner
	# and room for an objective or two.
	var most: int = maxi(int((limit - 38.0 - 14.0 - key_rows * TIGHT_ROW) / TIGHT_ROW) - (2 if heights.is_empty() else 5), 1)
	var per_page: int = places if places <= most else most
	var rows: int = key_rows + per_page + (1 if places > per_page else 0)
	var ascent: float = _font.get_ascent(NORMAL)
	var row: float = ROW
	# Baseline of the first objective: title, rows, the rule and the gap.
	var top: float = 38.0 + rows * row + 10.0
	if not heights.is_empty() and top - ascent + total > limit:
		row = TIGHT_ROW
		top = 38.0 + rows * row + 10.0
	var shown: int = heights.size()
	var bottom: float = top - ascent + total
	if not heights.is_empty() and bottom > limit:
		var more: float = _font.get_height(NORMAL)
		shown = 0
		bottom = top - ascent + more
		while shown < heights.size() - 1 and bottom + heights[shown] <= limit:
			bottom += heights[shown]
			shown += 1
	return {"row": row, "shown": shown, "bottom": bottom, "per_page": maxi(per_page, 1)}


static func page_count(places: int, per_page: int) -> int:
	return maxi(ceili(places / float(maxi(per_page, 1))), 1)


func _tall(line: String) -> float:
	return _font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, SIDE_WIDTH, NORMAL).y


func _row(y: float, text: String, pitch: float) -> float:
	_text(Vector2(SIDE_X + 18, y), text, NORMAL, TEXT)
	return y + pitch


func _crossing_key(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(0, -1), Vector2(11, 8)), ROAD)
	for i: int in 3:
		draw_line(at + Vector2(2 + i * 3.5, 0), at + Vector2(2 + i * 3.5, 6), INK, 1.0)


func _place(at: Vector2, number: int, kind: String) -> void:
	draw_rect(Rect2(at - Vector2(6, 6), Vector2(12, 12)), INK)
	var fill: Color = SHOP if kind == "shop" else LANDMARK
	draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), CLOSED if kind == "closed" else fill)
	_centred(at, str(number), TEXT)


func _bus(at: Vector2) -> void:
	draw_circle(at, 5.0, TEXT)
	draw_circle(at, 4.5, BUS)
	_centred(at, "B", TEXT)


func _new_story(at: Vector2) -> void:
	draw_circle(at, 6.0, INK)
	draw_circle(at, 5.0, NEW_STORY)
	_centred(at, "!", INK)


func _objective(at: Vector2) -> void:
	for ring: Array in [[7.0, INK], [5.5, ACTIVE]]:
		var r: float = ring[0]
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), ring[1] as Color)


func _subway(at: Vector2) -> void:
	draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), TEXT)
	draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), SUBWAY)
	_centred(at, "7", TEXT)


## An arrowhead pointing the way Sergio faces.
func _player(at: Vector2, facing: Vector2) -> void:
	var angle: float = facing.angle()
	for ring: Array in [[1.35, INK], [1.0, Color.WHITE]]:
		var s: float = ring[0]
		var tip := PackedVector2Array()
		for corner: Vector2 in [Vector2(7, 0), Vector2(-5, 5), Vector2(-2, 0), Vector2(-5, -5)]:
			tip.append(at + (corner * s).rotated(angle))
		draw_colored_polygon(tip, ring[1] as Color)


func _centred(at: Vector2, text: String, color: Color) -> void:
	var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x
	draw_string(_font, at + Vector2(-width / 2.0, 3.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, color)


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
