class_name FlushingFrontage
extends Node2D
## Chunked storefronts, awnings and LIRR decks for downtown Flushing.

const TILE: float = 32.0
const CHUNK: float = 1600.0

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


const SHOPS: Array[Texture2D] = [
	preload("res://assets/environment/flushing/photo.png"),
	preload("res://assets/environment/flushing/travel.png"),
	preload("res://assets/environment/flushing/pharmacy.png"),
	preload("res://assets/environment/flushing/laundry.png"),
	preload("res://assets/environment/flushing/produce.png"),
	preload("res://assets/environment/flushing/discount.png"),
]
const SIDES := preload("res://assets/environment/flushing/awnings.png")


func _draw_front(node: Node2D, rect: Rect2) -> void:
	var slot := int(rect.position.x / rect.size.x)
	var row := int(rect.position.y / TILE)
	var shop := posmod(slot * 5 + row, SHOPS.size())
	node.draw_texture_rect(SHOPS[shop], rect, false, Color("e1dbea"))
	node.draw_rect(Rect2(rect.position.x, rect.end.y, rect.size.x, 5), Color("23173744"))


func _draw_side(node: Node2D, side: Dictionary) -> void:
	var rect: Rect2 = side["rect"]
	var pick := posmod(hash(rect.position), 8)
	var source := Rect2((pick%4)*96, (pick/4)*192, 96, 192)
	if side["street_side"] < 0:
		rect.size.x *= -1
	node.draw_texture_rect_region(SIDES, rect, source)


func _draw_bridge(node: Node2D, rect: Rect2) -> void:
	node.draw_rect(rect, Color("282031"))
	node.draw_rect(rect.grow(-4), Color("514353"))
	for x: int in range(int(rect.position.x)+4, int(rect.end.x)-10, 16):
		node.draw_rect(Rect2(x, rect.position.y+16, 10, rect.size.y-32), Color("876151"))
		node.draw_rect(Rect2(x, rect.position.y+16, 2, rect.size.y-32), Color("b98d60"))
	for y: float in [rect.position.y+32, rect.end.y-36]:
		node.draw_rect(Rect2(rect.position.x, y, rect.size.x, 7), Color("272032"))
		node.draw_rect(Rect2(rect.position.x, y, rect.size.x, 3), Color("e3ccad"))
	for y: float in [rect.position.y, rect.end.y-14]:
		node.draw_rect(Rect2(rect.position.x, y, rect.size.x, 14), Color("344c50"))
		node.draw_rect(Rect2(rect.position.x, y, rect.size.x, 2), Color("94a79a"))
		for x: int in range(int(rect.position.x)+3, int(rect.end.x)-3, 12):
			node.draw_rect(Rect2(x, y+5, 3, 3), Color("192332"))
			node.draw_rect(Rect2(x, y+5, 2, 1), Color("c0b699"))
