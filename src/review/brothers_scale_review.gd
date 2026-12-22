class_name BrothersScaleReview
extends Node2D
## Art review, not gameplay: Sergio and Alex on the real 150th Street, to
## decide whether both read at native 32x48 or need 48x64 (James's sprite
## brief, 2026-12-17). Run this scene on its own (F6).
##
## Keys: 1 the existing player placeholder at Sergio's mark (baseline),
## 2 both native 32x48 poses, 3 both native 48x64 poses, L shows or hides the
## corner label. Same feet, camera, scenery and zoom in every view.
##
## Art is loaded at run time, never preloaded, so the scene runs before the
## PNGs exist. A missing or wrong-sized file shows a labelled frame outline
## and foot marker in its slot instead, and the corner label names it.

enum View { BASELINE = 1, NATIVE_32X48 = 2, NATIVE_48X64 = 3 }

const STREET: PackedScene = preload("res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn")
const PLAYER_FRAMES: SpriteFrames = preload("res://assets/placeholder/characters/player_frames.tres")
const SPRITE_SCRIPT: GDScript = preload("res://src/actors/directional_sprite.gd")

## The storefront OSM tags 12-23 150th Street, across 12th Road from Jumbo 99
## Cent Discount: front wall on row 3, sidewalk row 4, curb row 5.
## Feet sit near the bottom of the sidewalk row, both on the pavement.
const SERGIO_FEET := Vector2(1312, 152)
const ALEX_FEET := Vector2(1376, 152)
## A doorway in that storefront, left of Sergio, for scale (this scene only).
const DOOR_CELL := Vector2i(39, 3)
## Retail palette row, column 3 is "wall with door" (tools/make_placeholder_tiles.gd).
const RETAIL_DOOR_ATLAS := Vector2i(3, 2)
## Fixed camera centre: the pair, the storefront and the curb in view.
const CAMERA_CENTRE := Vector2(1344, 180)

## Every art slot: who, which view, file, expected size.
const SLOTS: Array[Dictionary] = [
	{"who": "Sergio", "view": View.NATIVE_32X48, "path": "res://assets/characters/sergio/idle_se_32x48.png", "size": Vector2i(32, 48)},
	{"who": "Alex", "view": View.NATIVE_32X48, "path": "res://assets/characters/alex/idle_sw_32x48.png", "size": Vector2i(32, 48)},
	{"who": "Sergio", "view": View.NATIVE_48X64, "path": "res://assets/characters/sergio/idle_se_48x64.png", "size": Vector2i(48, 64)},
	{"who": "Alex", "view": View.NATIVE_48X64, "path": "res://assets/characters/alex/idle_sw_48x64.png", "size": Vector2i(48, 64)},
]

var view: View = View.NATIVE_32X48
var street: Level
var camera: Camera2D

var _baseline: AnimatedSprite2D
## One node per entry of SLOTS, in the same order: a Sprite2D when the art
## is usable, otherwise a SlotOutline.
var _slot_nodes: Array[Node2D] = []
## Per slot: "" when the art is usable, otherwise what's wrong with it.
var _slot_problems: PackedStringArray = []
var _label: Label
var _label_layer: CanvasLayer


func _ready() -> void:
	street = STREET.instantiate() as Level
	add_child(street)
	_quiet_gameplay()
	(street.get_node("World/Buildings") as TileMapLayer).set_cell(DOOR_CELL, 0, RETAIL_DOOR_ATLAS)

	camera = Camera2D.new()
	camera.name = "ReviewCamera"
	camera.position = CAMERA_CENTRE
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	camera.make_current()

	var world: Node2D = street.get_node("World")
	_baseline = AnimatedSprite2D.new()
	_baseline.name = "BaselinePlaceholder"
	_baseline.sprite_frames = PLAYER_FRAMES
	_baseline.set_script(SPRITE_SCRIPT)
	_baseline.set(&"map_scaled", false)
	_baseline.offset = Vector2(0, -24)
	_baseline.position = SERGIO_FEET
	world.add_child(_baseline)
	_baseline.call(&"show_state", Direction8.SOUTH_EAST, false)

	for slot: Dictionary in SLOTS:
		var problem: String = ""
		var texture: Texture2D = load_art(slot["path"], slot["size"])
		if texture == null:
			problem = describe_problem(slot["path"], slot["size"])
		_slot_problems.append(problem)
		var node: Node2D = _make_slot_node(slot, texture)
		world.add_child(node)
		_slot_nodes.append(node)

	_build_label()
	show_view(view)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1:
			show_view(View.BASELINE)
		KEY_2:
			show_view(View.NATIVE_32X48)
		KEY_3:
			show_view(View.NATIVE_48X64)
		KEY_L:
			_label_layer.visible = not _label_layer.visible
		_:
			return
	get_viewport().set_input_as_handled()


func show_view(which: View) -> void:
	view = which
	_baseline.visible = which == View.BASELINE
	for i: int in SLOTS.size():
		_slot_nodes[i].visible = SLOTS[i]["view"] == which
	_label.text = describe_view()


## The corner label's text: the view, and any art missing from it.
func describe_view() -> String:
	var lines := PackedStringArray()
	match view:
		View.BASELINE:
			lines.append("1  Baseline: existing player placeholder at Sergio's mark")
		View.NATIVE_32X48:
			lines.append("2  Native 32x48: Sergio (SE), Alex (SW)")
		View.NATIVE_48X64:
			lines.append("3  Native 48x64: Sergio (SE), Alex (SW)")
	for i: int in SLOTS.size():
		if SLOTS[i]["view"] == view and not _slot_problems[i].is_empty():
			lines.append(_slot_problems[i])
	lines.append("[1] [2] [3] views   [L] label")
	return "\n".join(lines)


## What's wrong with each slot ("" if fine), in SLOTS order.
func get_slot_problems() -> PackedStringArray:
	return _slot_problems


func get_slot_node(index: int) -> Node2D:
	return _slot_nodes[index]


func get_baseline() -> AnimatedSprite2D:
	return _baseline


func is_label_visible() -> bool:
	return _label_layer.visible


## The texture at [param path] if it exists and is exactly [param size];
## null otherwise. Never preloaded, so absent files are fine.
static func load_art(path: String, size: Vector2i) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var texture: Texture2D = load(path) as Texture2D
	if texture == null or Vector2i(texture.get_size()) != size:
		return null
	return texture


## Why [param path] can't be used, for the label: missing or wrong size.
static func describe_problem(path: String, size: Vector2i) -> String:
	var file: String = path.trim_prefix("res://")
	if not ResourceLoader.exists(path):
		return "MISSING %s" % file
	var texture: Texture2D = load(path) as Texture2D
	if texture == null:
		return "UNREADABLE %s" % file
	var actual := Vector2i(texture.get_size())
	return "WRONG SIZE %s: %dx%d, want %dx%d" % [file, actual.x, actual.y, size.x, size.y]


## Bottom-centre anchor: soles on the last row sit on the actor's origin.
static func foot_offset(size: Vector2i) -> Vector2:
	return Vector2(0, -size.y / 2.0)


func _make_slot_node(slot: Dictionary, texture: Texture2D) -> Node2D:
	var size: Vector2i = slot["size"]
	var feet: Vector2 = SERGIO_FEET if slot["who"] == "Sergio" else ALEX_FEET
	var node: Node2D
	if texture != null:
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.centered = true
		sprite.offset = foot_offset(size)
		node = sprite
	else:
		var outline := SlotOutline.new()
		outline.frame_size = size
		outline.caption = "%s %dx%d" % [slot["who"], size.x, size.y]
		node = outline
	node.name = "%s_%dx%d" % [slot["who"], size.x, size.y]
	node.position = feet
	return node


## Keeps the level as scenery only: no live player, overlay, menus or labels.
func _quiet_gameplay() -> void:
	var player: Player = street.player
	player.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	street.camera.enabled = false
	street.camera.process_mode = Node.PROCESS_MODE_DISABLED
	for node: Node in street.get_children():
		if node is CanvasLayer:
			(node as CanvasLayer).visible = false
			node.process_mode = Node.PROCESS_MODE_DISABLED
	_hide_debug_nodes.call_deferred()


func _hide_debug_nodes() -> void:
	# After the overlay's own deferred sync, which may have shown them.
	await get_tree().process_frame
	get_tree().call_group(&"debug_only", &"set_visible", false)


func _build_label() -> void:
	_label_layer = CanvasLayer.new()
	_label_layer.name = "ReviewLabel"
	_label_layer.layer = 90
	add_child(_label_layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(4, 4)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.6)
	style.set_content_margin_all(4)
	panel.add_theme_stylebox_override(&"panel", style)
	_label_layer.add_child(panel)
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 8)
	panel.add_child(_label)


## Placement guide for a slot without usable art: the frame's outline,
## a foot marker on the origin and a caption. Verifies placement only.
class SlotOutline:
	extends Node2D

	var frame_size: Vector2i = Vector2i(32, 48)
	var caption: String = ""

	func _draw() -> void:
		var rect := Rect2(Vector2(-frame_size.x / 2.0, -frame_size.y), Vector2(frame_size))
		draw_rect(rect, Color(1, 0.85, 0.2, 0.9), false, 1.0)
		draw_line(Vector2(-6, 0), Vector2(6, 0), Color(1, 0.3, 0.3), 1.0)
		draw_line(Vector2(0, -3), Vector2(0, 3), Color(1, 0.3, 0.3), 1.0)
		var font: Font = ThemeDB.fallback_font
		draw_string(font, rect.position + Vector2(0, -3), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.85, 0.2))
