class_name QueensGround
extends Node2D
## Placeholder exploration art for the neighborhoods outside Whitestone
## (ADR 0038): sidewalks, roads, crosswalks, flat buildings and water, drawn
## from the data the builder saves. Drawn in small pieces so only what's on
## screen costs anything.

const TILE: float = 32.0
const CHUNK: float = 1024.0
const SIDEWALK := Color(0.62, 0.61, 0.58)
const ASPHALT := Color(0.22, 0.22, 0.24)
const PAINT := Color(0.86, 0.84, 0.70)
const PAVING := Color(0.55, 0.50, 0.45)
const LAWN := Color(0.28, 0.42, 0.24)
const WATER := Color(0.20, 0.31, 0.44)
## Height of the upper storey strips.
const UPPER: float = 96.0
const GLASS := Color(0.16, 0.20, 0.28)
## Per style: roof colours, then wall colours.
const STYLES: Dictionary = {
	"astoria": [[Color("6e5a50"), Color("7d6a5c"), Color("5f5f66")], [Color("a5654a"), Color("b98a62"), Color("8d5a48")]],
	"flushing": [[Color("5e5a5e"), Color("6a5f58"), Color("54575f")], [Color("a04a40"), Color("b59a6a"), Color("6f7f86")]],
	"jackson_heights": [[Color("665850"), Color("77685a"), Color("5c6058")], [Color("9c5f45"), Color("c09060"), Color("85584f")]],
	"jamaica": [[Color("585a60"), Color("68625c"), Color("52504e")], [Color("96604a"), Color("a88a60"), Color("5d7268")]],
	"long_island_city": [[Color("4e5054"), Color("5b5550"), Color("474c52")], [Color("7e4a3c"), Color("6c6a66"), Color("8a6248")]],
	"malba": [[LAWN, LAWN, LAWN], [Color("7c8a6a"), Color("8a8f70"), Color("75836a")]],
}

@export var style: String = "astoria"
@export var size: Vector2 = Vector2.ZERO
@export var blocks: Array[Rect2] = []
@export var water: Array[Rect2] = []
## Whole street rectangles, sidewalks included.
@export var streets: Array[Rect2] = []
## Parts of streets and other open ground paved for people only.
@export var paved: Array[Rect2] = []
## Grass one can walk on.
@export var lawns: Array[Rect2] = []
## Train tracks painted across the ground.
@export var rails: Array[Rect2] = []
## A drive painted on the ground, as a line.
@export var drive: PackedVector2Array = PackedVector2Array()
## Each {text, at: Vector2}.
@export var notes: Array[Dictionary] = []


## Held here: a texture loaded inside a draw call is freed before it shows.
var _upper: Texture2D


func _ready() -> void:
	var upper: String = "res://assets/environment/%s/upper_wall.png" % style
	if ResourceLoader.exists(upper):
		_upper = load(upper)
	var base := _piece(Rect2(Vector2.ZERO, size), _draw_base)
	base.name = "Base"
	for rect: Rect2 in streets:
		for part: Rect2 in _cut(rect):
			_piece(part, _draw_sidewalk)
	for rect: Rect2 in streets:
		for part: Rect2 in _cut(rect):
			_piece(part, _draw_road.bind(rect))
	for rect: Rect2 in paved:
		_piece(rect, _draw_paving)
	for rect: Rect2 in blocks:
		for part: Rect2 in _cut(rect):
			_piece(part, _draw_block.bind(rect))
	_piece(Rect2(Vector2.ZERO, size), _draw_over).name = "Over"


static func _cut(rect: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var y: float = rect.position.y
	while y < rect.end.y:
		var x: float = rect.position.x
		while x < rect.end.x:
			out.append(Rect2(x, y, minf(CHUNK, rect.end.x - x), minf(CHUNK, rect.end.y - y)))
			x += CHUNK
		y += CHUNK
	return out


func _piece(rect: Rect2, painter: Callable) -> Node2D:
	var node := Node2D.new()
	node.draw.connect(painter.bind(node, rect))
	add_child(node)
	return node


func _draw_base(node: Node2D, _rect: Rect2) -> void:
	node.draw_rect(Rect2(Vector2.ZERO, size), LAWN if style == "malba" else SIDEWALK)
	for rect: Rect2 in water:
		node.draw_rect(rect, WATER)
	for rect: Rect2 in lawns:
		node.draw_rect(rect, LAWN)


func _draw_sidewalk(node: Node2D, part: Rect2) -> void:
	node.draw_rect(part, SIDEWALK)
	if style not in ["flushing", "astoria", "jackson_heights", "jamaica", "long_island_city"]:
		return
	# Expansion joints and scattered chips. Only detail the two visible strips.
	var vertical := part.size.y > part.size.x
	for x: int in range(int(part.position.x), int(part.end.x), 32):
		for y: int in range(int(part.position.y), int(part.end.y), 32):
			if vertical and x >= part.position.x + 64 and x < part.end.x - 64:
				continue
			if not vertical and y >= part.position.y + 64 and y < part.end.y - 64:
				continue
			var key: int = hash(Vector2i(x,y))
			node.draw_rect(Rect2(x,y,32,32), Color("807574"))
			node.draw_rect(Rect2(x+1,y+1,31,31), Color("d2c2a8"))
			node.draw_rect(Rect2(x+1,y+2,31,30), Color("b9aa99").darkened(posmod(key,5)*0.018))
			node.draw_rect(Rect2(x+posmod(key,25),y+posmod(key,29),3,1), Color("877a70"))


## The middle three tiles of a seven-tile street, with a dashed centre line
## that stops at crossings, where stripes are painted instead.
func _draw_road(node: Node2D, part: Rect2, whole: Rect2) -> void:
	var down: bool = whole.size.y > whole.size.x
	var road: Rect2 = whole.grow_individual(-2 * TILE, 0, -2 * TILE, 0) if down else whole.grow_individual(0, -2 * TILE, 0, -2 * TILE)
	var mine: Rect2 = road.intersection(part)
	if not mine.has_area():
		return
	node.draw_rect(mine, ASPHALT)
	var from: float = mine.position.y if down else mine.position.x
	var to: float = mine.end.y if down else mine.end.x
	if style in ["flushing", "astoria", "jackson_heights", "jamaica", "long_island_city"]:
		for t: int in range(int(from), int(to), 32):
			var point := Vector2(road.position.x,t) if down else Vector2(t,road.position.y)
			var normal := Vector2.RIGHT if down else Vector2.DOWN
			var length := Vector2.DOWN if down else Vector2.RIGHT
			var span: float = road.size.x if down else road.size.y
			var key: int = hash(point)
			for n: int in 6:
				var offset := normal * posmod(key + n*73, int(span)-5) + length * posmod(key*n,30)
				node.draw_rect(Rect2(point+offset, Vector2(3,2)),Color("494753"))
			if streets.any(func(o: Rect2) -> bool: return o != whole and o.has_point(point)):
				continue
			for edge: int in [0,1]:
				var start := point + normal * edge * span
				var inward := normal if edge == 0 else -normal
				node.draw_rect(Rect2(start,length*32+inward*8).abs(),Color("292731"))
				node.draw_rect(Rect2(start,length*31+inward*3).abs(),Color("e3d0ac"))
				if posmod(key+edge,9) == 0:
					for n: int in 7:
						node.draw_rect(Rect2(start+length*(4+n*3)+inward*4,length*2+inward*10).abs(),Color("181824"))
	var at: float = ceilf(from / (TILE * 2)) * TILE * 2
	while at < to:
		var dash: Rect2 = Rect2(road.get_center().x - 2, at, 4, TILE) if down else Rect2(at, road.get_center().y - 2, TILE, 4)
		if not streets.any(func(o: Rect2) -> bool: return o != whole and o.grow(TILE).intersects(dash)):
			node.draw_rect(dash, PAINT)
		at += TILE * 2
	for other: Rect2 in streets:
		if (other.size.y > other.size.x) == down or not other.intersects(road):
			continue
		for edge: float in ([other.position.y - TILE, other.end.y] if down else [other.position.x - TILE, other.end.x]):
			for i: int in 6:
				var stripe: Rect2 = Rect2(road.position.x + 6 + i * 16, edge + 4, 8, TILE - 8) if down \
						else Rect2(edge + 4, road.position.y + 6 + i * 16, TILE - 8, 8)
				if part.has_point(stripe.get_center()):
					node.draw_rect(stripe, PAINT)


func _draw_paving(node: Node2D, rect: Rect2) -> void:
	if style == "long_island_city" and rect.position.x == 16 * TILE:
		for plank: int in range(0, int(rect.size.y), 8):
			var timber := Color("745251").lightened(posmod(plank * 3, 7) * 0.014)
			node.draw_rect(Rect2(rect.position + Vector2(0, plank), Vector2(rect.size.x, 8)), Color("392d38"))
			node.draw_rect(Rect2(rect.position + Vector2(0, plank), Vector2(rect.size.x, 7)), timber)
			for x: int in range(4, int(rect.size.x), 48):
				node.draw_rect(Rect2(rect.position + Vector2(x, plank + 3), Vector2(2, 2)), Color("392d38"))
		return
	node.draw_rect(rect, PAVING)
	var x: float = rect.position.x + TILE
	while x < rect.end.x:
		node.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), PAVING.darkened(0.15), 1.0)
		x += TILE
	var y: float = rect.position.y + TILE
	while y < rect.end.y:
		node.draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), PAVING.darkened(0.15), 1.0)
		y += TILE


## Roofs in lots, and a windowed wall along the block's south face.
func _draw_block(node: Node2D, part: Rect2, whole: Rect2) -> void:
	var looks: Array = STYLES.get(style, STYLES["astoria"])
	var roofs: Array = looks[0]
	var walls: Array = looks[1]
	node.draw_rect(part, roofs[0])
	if style == "malba":
		node.draw_rect(part, Color(0.18, 0.30, 0.17))
		var bush: Vector2 = part.position + Vector2(TILE, TILE)
		while bush.y < part.end.y:
			while bush.x < part.end.x:
				node.draw_circle(bush, 14.0, Color(0.23, 0.38, 0.21))
				bush.x += TILE * 1.5
			bush = Vector2(part.position.x + TILE, bush.y + TILE * 1.5)
		return
	var lot := Vector2(6 * TILE, 7 * TILE)
	var y: float = part.position.y
	while y < part.end.y:
		var x: float = part.position.x
		while x < part.end.x:
			var roof: Rect2 = Rect2(x, y, lot.x, lot.y).intersection(part)
			var pick: int = absi(int(x / lot.x) * 7 + int(y / lot.y) * 13)
			node.draw_rect(roof, roofs[pick % roofs.size()])
			node.draw_rect(roof.grow(-3), Color(0, 0, 0, 0.18), false, 2.0)
			if pick % 3 == 0 and roof.size.x > 90 and roof.size.y > 90:
				node.draw_rect(Rect2(roof.position + Vector2(28, 24), Vector2(36, 28)), Color(0.35, 0.36, 0.38))
			x += lot.x
		y += lot.y
	if not is_equal_approx(part.end.y, whole.end.y):
		return
	if style in ["astoria", "jackson_heights", "jamaica", "long_island_city"]:
		# Clip the same run across chunk seams, including short end lots.
		var row: Texture2D = preload("res://assets/environment/astoria/row.png")
		if style == "jackson_heights":
			row = preload("res://assets/environment/jackson_heights/row.png")
		elif style == "jamaica":
			row = preload("res://assets/environment/jamaica/row.png")
		elif style == "long_island_city":
			row = preload("res://assets/environment/long_island_city/row.png")
		var height: float = minf(192.0, whole.size.y)
		var start: float = part.position.x
		while start < part.end.x:
			var offset: float = fposmod(start - whole.position.x, 576.0)
			var width: float = minf(576.0 - offset, part.end.x - start)
			var source := Rect2(offset / 576.0 * row.get_width(), 0, width / 576.0 * row.get_width(), row.get_height())
			node.draw_texture_rect_region(row, Rect2(start, part.end.y - height, width, height), source)
			start += width
		_draw_upper(node, part, whole, height)
		return
	var tall: float = minf(3 * TILE, whole.size.y)
	var at: float = part.position.x
	while at < part.end.x:
		var wide: float = minf(5 * TILE, part.end.x - at)
		var pick: int = absi(int(at / TILE) * 5 + int(whole.end.y / TILE))
		var face := Rect2(at, part.end.y - tall, wide, tall)
		node.draw_rect(face, walls[pick % walls.size()])
		node.draw_rect(Rect2(face.position, Vector2(wide, 6)), Color(0, 0, 0, 0.35))
		var w: float = 14.0
		while w + 18.0 < wide:
			node.draw_rect(Rect2(face.position.x + w, face.position.y + 18, 18, 24), GLASS)
			node.draw_rect(Rect2(face.position.x + w, face.end.y - 38, 18, 30), GLASS)
			w += 34.0
		node.draw_rect(face, Color(0, 0, 0, 0.35), false, 2.0)
		at += wide


## An extra upper storey on some lots above the row, so the roofline varies:
## a whole 384 px strip or one 96 px bay, fixed by where it stands.
func _draw_upper(node: Node2D, part: Rect2, whole: Rect2, below: float) -> void:
	if _upper == null or whole.size.y < below + UPPER:
		return
	var strip: Texture2D = _upper
	var at: float = whole.position.x
	while at < minf(part.end.x, whole.end.x):
		var pick: int = absi(hash(Vector2i(int(at / TILE), int(whole.end.y / TILE))))
		var wide: float = [384.0, 96.0, 96.0, 0.0][pick % 4]
		var left: float = maxf(at, part.position.x)
		var right: float = minf(at + wide, minf(part.end.x, whole.end.x))
		if wide > 0.0 and right > left:
			var bay: float = 0.0 if wide > 96.0 else float((pick / 4) % 4) * 96.0
			node.draw_texture_rect_region(strip, Rect2(left, part.end.y - below - UPPER, right - left, UPPER),
					Rect2(bay + left - at, 0.0, right - left, UPPER))
		at += maxf(wide, 96.0) + 96.0


func _draw_over(node: Node2D, _rect: Rect2) -> void:
	for rect: Rect2 in rails:
		for i: int in int(rect.size.x / 24.0):
			node.draw_rect(Rect2(rect.position.x + i * 24.0, rect.position.y, 8, rect.size.y), Color(0.28, 0.2, 0.15))
		for y: float in [rect.position.y + rect.size.y * 0.3, rect.position.y + rect.size.y * 0.7]:
			node.draw_rect(Rect2(rect.position.x, y - 2, rect.size.x, 4), Color(0.6, 0.6, 0.62))
	if drive.size() > 1:
		node.draw_polyline(drive, PAVING, 4 * TILE)
	var font: Font = ThemeDB.fallback_font
	for note: Dictionary in notes:
		var text: String = note["text"]
		var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		node.draw_string(font, (note["at"] as Vector2) - Vector2(wide / 2.0, 0.0), text,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
