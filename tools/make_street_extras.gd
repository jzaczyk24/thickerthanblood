extends SceneTree
## Draws the placeholder street pieces the art pack doesn't have yet:
##
##   godot --headless --path . -s res://tools/make_street_extras.gd
##   godot --headless --path . --import
##
## assets/placeholder/props/bus_stop.png   24x84, a 2002 NYC bus stop: blue
##   round-topped sign with a bus on it, a blank route panel (the route is
##   text from the street table) and the schedule box on the pole.
## assets/placeholder/props/barricade.png  32x30, a striped street barricade;
##   tiles side by side.
## assets/placeholder/tiles/roof_edges.png 256x32, parapets round a roof's
##   open sides. Column = north 1 + east 2 + west 4. roof_edges.tres is the
##   TileSet over it.
## Stand-ins until James draws them; see "Missing production art" in
## docs/levels/WHITESTONE.md for sizes.

const PROPS: String = "res://assets/placeholder/props/"
const TILES: String = "res://assets/placeholder/tiles/"

const INK := Color("1c1a26")
const STEEL := Color("9b9aa8")
const STEEL_DARK := Color("5f5e6e")
const SIGN_BLUE := Color("1f4f9c")
const SIGN_LIGHT := Color("eef0f4")
const PARAPET := Color("c39a8b")
const PARAPET_LIGHT := Color("e2bfa9")
const PARAPET_DARK := Color("4a3346")


func _initialize() -> void:
	_bus_stop().save_png(PROPS + "bus_stop.png")
	_barricade().save_png(PROPS + "barricade.png")
	_roof_edges().save_png(TILES + "roof_edges.png")
	var lines := PackedStringArray(["[gd_resource type=\"TileSet\" format=3]", "",
		"[ext_resource type=\"Texture2D\" path=\"%sroof_edges.png\" id=\"1_edges\"]" % TILES, "",
		"[sub_resource type=\"TileSetAtlasSource\" id=\"TileSetAtlasSource_edges\"]",
		"texture = ExtResource(\"1_edges\")", "texture_region_size = Vector2i(32, 32)"])
	for mask: int in range(1, 8):
		lines.append("%d:0/0 = 0" % mask)
	lines.append_array(["", "[resource]", "tile_size = Vector2i(32, 32)", "sources/0 = SubResource(\"TileSetAtlasSource_edges\")", ""])
	var file: FileAccess = FileAccess.open(TILES + "roof_edges.tres", FileAccess.WRITE)
	file.store_string("\n".join(lines))
	file.close()
	print("wrote bus_stop.png, barricade.png, roof_edges.png, roof_edges.tres")
	quit()


func _image(width: int, height: int) -> Image:
	return Image.create_empty(width, height, false, Image.FORMAT_RGBA8)


func _bus_stop() -> Image:
	var image: Image = _image(24, 84)
	# Pole and foot.
	image.fill_rect(Rect2i(10, 30, 4, 54), INK)
	image.fill_rect(Rect2i(11, 30, 2, 53), STEEL)
	image.fill_rect(Rect2i(12, 30, 1, 53), STEEL_DARK)
	image.fill_rect(Rect2i(8, 81, 8, 3), INK)
	image.fill_rect(Rect2i(9, 81, 6, 2), STEEL_DARK)
	# Round-topped blue sign.
	for y: int in 26:
		for x: int in 24:
			var d: float = Vector2(x - 11.5, y - 11.5).length() if y < 12 else absf(x - 11.5)
			if d <= 11.6:
				image.set_pixel(x, y, INK if d > 10.6 or y == 25 else SIGN_LIGHT if d > 9.6 or y == 24 else SIGN_BLUE)
	# The bus on it.
	image.fill_rect(Rect2i(6, 7, 12, 11), SIGN_LIGHT)
	image.fill_rect(Rect2i(7, 9, 10, 4), SIGN_BLUE)
	image.fill_rect(Rect2i(7, 15, 2, 1), SIGN_BLUE)
	image.fill_rect(Rect2i(15, 15, 2, 1), SIGN_BLUE)
	image.fill_rect(Rect2i(7, 18, 2, 2), SIGN_LIGHT)
	image.fill_rect(Rect2i(15, 18, 2, 2), SIGN_LIGHT)
	# Route panel, blank.
	image.fill_rect(Rect2i(0, 26, 24, 13), INK)
	image.fill_rect(Rect2i(1, 27, 22, 11), SIGN_LIGHT)
	# Schedule box.
	image.fill_rect(Rect2i(7, 46, 10, 17), INK)
	image.fill_rect(Rect2i(8, 47, 8, 15), SIGN_LIGHT)
	image.fill_rect(Rect2i(8, 47, 8, 3), SIGN_BLUE)
	for y: int in [52, 54, 56, 58]:
		image.fill_rect(Rect2i(9, y, 6, 1), STEEL)
	return image


func _barricade() -> Image:
	var image: Image = _image(32, 30)
	for leg: int in [5, 25]:
		image.fill_rect(Rect2i(leg - 1, 2, 4, 28), INK)
		image.fill_rect(Rect2i(leg, 3, 2, 26), STEEL)
	for top: int in [4, 15]:
		image.fill_rect(Rect2i(0, top, 32, 9), INK)
		for y: int in 7:
			for x: int in 32:
				# Period 16, so neighbouring pieces run on.
				image.set_pixel(x, top + 1 + y, Color("e8762c") if posmod(x + y, 16) < 8 else SIGN_LIGHT)
	return image


func _roof_edges() -> Image:
	var image: Image = _image(256, 32)
	for mask: int in range(1, 8):
		var left: int = mask * 32
		if mask & 2:
			image.fill_rect(Rect2i(left + 26, 0, 6, 32), PARAPET)
			image.fill_rect(Rect2i(left + 31, 0, 1, 32), PARAPET_DARK)
			image.fill_rect(Rect2i(left + 25, 0, 1, 32), PARAPET_DARK)
		if mask & 4:
			image.fill_rect(Rect2i(left, 0, 6, 32), PARAPET)
			image.fill_rect(Rect2i(left, 0, 1, 32), PARAPET_DARK)
			image.fill_rect(Rect2i(left + 6, 0, 1, 32), PARAPET_DARK)
		if mask & 1:
			image.fill_rect(Rect2i(left, 0, 32, 7), PARAPET_LIGHT)
			image.fill_rect(Rect2i(left, 0, 32, 1), PARAPET_DARK)
			image.fill_rect(Rect2i(left, 6, 32, 2), PARAPET_DARK)
			image.fill_rect(Rect2i(left, 4, 32, 2), PARAPET)
	return image
