class_name FlushingFrontage
extends Node2D
## Temporary commercial frontage for Flushing (FL01): south-facing fronts with
## stacked signs, awnings along the north-south streets, and the rail bridges.
## Placeholder shapes only, no lettering: the signs' words and art are James's
## (docs/flushing/FL01_ART_REQUEST.md). Drawn in chunks so only what's on
## screen costs anything.

const TILE: float = 32.0
const CHUNK: float = 1600.0
const WALLS: Array[Color] = [Color("8e4a40"), Color("a58c62"), Color("66707a"), Color("7c5a54"), Color("556b5e"), Color("9a6a48")]
const AWNINGS: Array[Color] = [Color("b3312f"), Color("2e7a52"), Color("2c5a9e"), Color("d19a2a"), Color("7a3a7a")]
const SIGNS: Array[Color] = [Color("d6342a"), Color("f0c43a"), Color("1f6fb0"), Color("f2ead8"), Color("2b8a5a")]
const GLASS := Color(0.15, 0.19, 0.28)
const INK := Color(0.08, 0.07, 0.09)

## South-facing fronts: each the foot's left corner and width, in pixels.
@export var fronts: Array[Rect2] = []
## Side frontage beside a north-south street: the strip inside the block,
## and which side the street is on (1 east, -1 west).
@export var sides: Array[Dictionary] = []
## Rail bridges over the streets, drawn above everyone, see-through.
@export var bridges: Array[Rect2] = []


func _ready() -> void:
	var chunks: Dictionary[Vector2i, Array] = {}
	for rect: Rect2 in fronts:
		_chunk(chunks, rect.position).append({"front": rect})
	for side: Dictionary in sides:
		_chunk(chunks, (side["rect"] as Rect2).position).append({"side": side})
	for key: Vector2i in chunks:
		var node := Node2D.new()
		node.draw.connect(_draw_chunk.bind(node, chunks[key]))
		add_child(node)
	for bridge: Rect2 in bridges:
		var deck := Node2D.new()
		deck.z_as_relative = false
		deck.z_index = 20
		deck.modulate.a = 0.75
		deck.draw.connect(_draw_bridge.bind(deck, bridge))
		add_child(deck)


static func _chunk(chunks: Dictionary[Vector2i, Array], at: Vector2) -> Array:
	var key := Vector2i((at / CHUNK).floor())
	if not chunks.has(key):
		chunks[key] = []
	return chunks[key]


func _draw_chunk(node: Node2D, items: Array) -> void:
	for item: Dictionary in items:
		if item.has("front"):
			_draw_front(node, item["front"])
		else:
			_draw_side(node, item["side"])


## A three-storey walk-up: shop below, two floors of signs above.
func _draw_front(node: Node2D, rect: Rect2) -> void:
	var seed_: int = int(rect.position.x * 7 + rect.position.y * 13) / 32
	var wall: Color = WALLS[posmod(seed_, WALLS.size())]
	node.draw_rect(rect, wall)
	node.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 8)), wall.darkened(0.45))
	var x: float = rect.position.x + 8
	while x + 20 <= rect.end.x - 6:
		node.draw_rect(Rect2(x, rect.position.y + 14, 20, 24), GLASS)
		node.draw_rect(Rect2(x, rect.position.y + 46, 20, 24), GLASS)
		x += 34
	# Stacked blank sign boards with stroke marks standing in for lettering.
	for floor_: int in 3:
		var k: int = seed_ + floor_ * 3
		var color: Color = SIGNS[posmod(k, SIGNS.size())]
		var w: float = minf(rect.size.x - 16, 56.0 + posmod(k * 17, 5) * 16.0)
		var at := Vector2(rect.position.x + 8 + posmod(k * 29, int(maxf(1.0, rect.size.x - w - 16))), rect.position.y + 39 + floor_ * 31)
		node.draw_rect(Rect2(at, Vector2(w, 11)), color)
		var mark: Color = INK if color.get_luminance() > 0.5 else Color(1, 0.95, 0.85)
		var m: float = at.x + 4
		var n: int = k
		while m + 6 < at.x + w:
			node.draw_rect(Rect2(m, at.y + 2 + posmod(n, 3), 4, 7 - posmod(n, 3)), mark)
			m += 8
			n += 5
	var base: float = rect.end.y
	node.draw_rect(Rect2(rect.position.x + 6, base - 46, rect.size.x - 12, 46), GLASS.lightened(0.12))
	var awning: Color = AWNINGS[posmod(seed_ * 5 + 1, AWNINGS.size())]
	node.draw_rect(Rect2(rect.position.x + 2, base - 58, rect.size.x - 4, 12), awning)
	var s: float = rect.position.x + 2
	while s < rect.end.x - 8:
		node.draw_rect(Rect2(s, base - 46, 8, 6), awning.darkened(0.2))
		s += 16
	node.draw_rect(Rect2(rect.position.x + rect.size.x / 2.0 - 14, base - 40, 28, 40), INK)
	node.draw_rect(rect, Color(0, 0, 0, 0.45), false, 2.0)


## Seen from above beside a north-south street: awnings, doorways, goods out
## front and a projecting sign.
func _draw_side(node: Node2D, side: Dictionary) -> void:
	var rect: Rect2 = side["rect"]
	var east: int = side["street_side"]
	var seed_: int = int(rect.position.y / 32.0) * 11 + int(rect.position.x / 32.0)
	var edge: float = rect.end.x if east > 0 else rect.position.x
	var out: float = -1.0 if east > 0 else 1.0
	node.draw_rect(rect, WALLS[posmod(seed_, WALLS.size())].darkened(0.15))
	node.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 6)), Color(0, 0, 0, 0.35))
	var awning: Color = AWNINGS[posmod(seed_, AWNINGS.size())]
	node.draw_rect(Rect2(minf(edge, edge + out * 16), rect.position.y + 10, 16, rect.size.y - 20), awning)
	var y: float = rect.position.y + 14
	while y < rect.end.y - 18:
		node.draw_rect(Rect2(minf(edge, edge + out * 16), y, 16, 8), awning.lightened(0.18))
		y += 18
	node.draw_rect(Rect2(minf(edge, edge + out * 6), rect.get_center().y - 14, 6, 28), INK)
	# The blade sign hangs out over the sidewalk.
	var sign_: Color = SIGNS[posmod(seed_ * 3, SIGNS.size())]
	var blade := Rect2(minf(edge, edge - out * 30), rect.position.y + 20 + posmod(seed_, 4) * 8, 30, 12)
	node.draw_rect(blade, sign_)
	node.draw_rect(blade, INK, false, 1.0)
	node.draw_rect(Rect2(blade.position + Vector2(4, 3), Vector2(8, 6)), INK)
	node.draw_rect(Rect2(blade.position + Vector2(17, 3), Vector2(8, 6)), INK)
	# Crates and racks against the wall.
	for i: int in 2:
		var k: int = seed_ + i * 7
		if posmod(k, 3) == 0:
			var at := Vector2(edge - out * (4 + posmod(k, 5)), rect.position.y + 24 + i * 70)
			node.draw_rect(Rect2(at + Vector2(-9, 0), Vector2(18, 14)), Color("6b4a2c"))
			node.draw_rect(Rect2(at + Vector2(-7, -4), Vector2(14, 6)), AWNINGS[posmod(k, AWNINGS.size())])


func _draw_bridge(node: Node2D, rect: Rect2) -> void:
	node.draw_rect(rect, Color("4a4038"))
	node.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 10)), Color("6a5c50"))
	node.draw_rect(Rect2(rect.position.x, rect.end.y - 10, rect.size.x, 10), Color("2f2823"))
	var x: float = rect.position.x
	while x < rect.end.x:
		node.draw_rect(Rect2(x, rect.position.y + 24, 6, rect.size.y - 48), Color("7a6a58"))
		x += 24
	node.draw_rect(Rect2(rect.position.x, rect.position.y + 34, rect.size.x, 3), Color("b8b4ac"))
	node.draw_rect(Rect2(rect.position.x, rect.end.y - 37, rect.size.x, 3), Color("b8b4ac"))
