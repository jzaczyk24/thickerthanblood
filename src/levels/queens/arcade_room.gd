class_name ArcadeRoom
extends NeighborhoodLevel
## One floor of the Flushing arcade, drawn as flat placeholder shapes from the
## builder's list. The floors, stairs and doors are real; the art is not
## (docs/flushing/FL01_ART_REQUEST.md).

const WALL := Color("3a3040")

@export var room_size: Vector2 = Vector2.ZERO
@export var floor_color: Color = Color("8a7f6e")
## Each {kind, rect: Rect2, text?}
@export var features: Array[Dictionary] = []

const FILLS: Dictionary[String, Color] = {
	"counter": Color("7a5236"), "stall": Color("5b6a78"), "table": Color("8c6b48"), "pool": Color("1f6b45"),
	"desk": Color("6a4a3a"), "shutter": Color("85858c"), "stairs": Color("4a4650"), "window": Color("8fb8d8"),
	"door": Color("2a1c14"), "poster": Color("c65a3a"), "partition": Color("3a3040"),
}


func _ready() -> void:
	super()
	var art := Node2D.new()
	art.name = "RoomArt"
	art.z_index = -5
	art.draw.connect(_draw_room.bind(art))
	add_child(art)


func _draw_room(art: Node2D) -> void:
	art.draw_rect(Rect2(Vector2.ZERO, room_size), floor_color)
	var x: float = 0.0
	while x < room_size.x:
		art.draw_line(Vector2(x, 32), Vector2(x, room_size.y), Color(0, 0, 0, 0.08), 1.0)
		x += 32
	art.draw_rect(Rect2(0, 0, room_size.x, 32), WALL)
	for side: Rect2 in [Rect2(0, 0, 16, room_size.y), Rect2(room_size.x - 16, 0, 16, room_size.y), Rect2(0, room_size.y - 16, room_size.x, 16)]:
		art.draw_rect(side, WALL)
	var font: Font = ThemeDB.fallback_font
	for feature: Dictionary in features:
		var rect: Rect2 = feature["rect"]
		var kind: String = feature["kind"]
		var color: Color = FILLS.get(kind, Color.GRAY)
		art.draw_rect(rect, color)
		art.draw_rect(rect, color.darkened(0.5), false, 2.0)
		if kind == "stairs":
			# Treads, darker the further they go.
			for i: int in int(rect.size.y / 8.0):
				art.draw_rect(Rect2(rect.position.x + 3, rect.position.y + i * 8, rect.size.x - 6, 4), color.lightened(0.45 - i * 0.04))
		elif kind == "pool":
			art.draw_circle(rect.get_center(), 4.0, Color.WHITE)
		elif kind == "window":
			art.draw_line(Vector2(rect.get_center().x, rect.position.y), Vector2(rect.get_center().x, rect.end.y), Color.WHITE, 2.0)
		var text: String = feature.get("text", "")
		if text != "":
			var at := Vector2(rect.get_center().x, rect.position.y - 4 if rect.position.y > 24 else rect.end.y + 12)
			art.draw_string(font, at - Vector2(100, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 200, 10, Color(1, 0.94, 0.75))
