extends Node2D
## F6 asset inspection only. No campaign state, transitions or interaction triggers.

const STOPS := [
	["Whitestone", "whitestone_house", "whitestone_grocery"],
	["Malba", "malba_villa", "malba_gate"],
	["Flushing", "flushing_dumplings", "flushing_electronics"],
	["Jackson Heights", "jackson_saris", "jackson_bakery"],
	["Astoria", "astoria_cafe", "astoria_stoops"],
	["Jamaica", "jamaica_records", "jamaica_sneakers"],
	["LIC", "lic_loading", "lic_works"],
	["Gantry Plaza", "lic_gantry"],
	["Elevated line", "elevated_bay"],
]
const STREET := preload("res://assets/environment/whitestone/street.tres")
const PLAYER := preload("res://src/actors/player/player.tscn")
var world := Node2D.new()
var caption := Label.new()
var index := 0

func _ready() -> void:
	var ground := TileMapLayer.new()
	ground.tile_set = STREET
	add_child(ground)
	for y in range(-2, 12):
		for x in 20:
			var tile := Vector2i(posmod(x + y, 3), 0)
			if y == 10:
				tile = Vector2i(5, 0)
			elif y > 10:
				tile = Vector2i(0, 1)
			ground.set_cell(Vector2i(x, y), 0, tile)
	world.y_sort_enabled = true
	add_child(world)
	var hud := CanvasLayer.new()
	add_child(hud)
	hud.add_child(caption)
	caption.position = Vector2(8, 334)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.add_theme_constant_override("outline_size", 5)
	show_stop(0)

func show_stop(which: int) -> void:
	for child in world.get_children():
		world.remove_child(child)
		child.queue_free()
	index = posmod(which, STOPS.size())
	position.y = 0
	var stop: Array = STOPS[index]
	caption.text = "%d / %d    %s     [  ]  change block" % [index + 1, STOPS.size(), stop[0]]
	for i in range(1, stop.size()):
		var scene := load("res://src/world/queens/%s.tscn" % stop[i]) as PackedScene
		var piece := scene.instantiate() as Node2D
		piece.position = Vector2(320, 294)
		if stop.size() == 3:
			piece.position = Vector2(166 if i == 1 else 474, 270)
		world.add_child(piece)
	var actor := PLAYER.instantiate() as Player
	actor.position = Vector2(320, 316)
	world.add_child(actor)

func _physics_process(_delta: float) -> void:
	var actor := world.get_node("Player") as Player
	actor.position = actor.position.clamp(Vector2(14, 66), Vector2(626, 327))
	if STOPS[index].size() == 2:
		position.y = clampi(252 - roundi(actor.position.y), 0, 64)

func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode == KEY_BRACKETRIGHT:
		show_stop(index + 1)
	elif key.keycode == KEY_BRACKETLEFT:
		show_stop(index - 1)
