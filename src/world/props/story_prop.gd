class_name StoryProp
extends PlaceholderBlock
## A labelled placeholder object in a story scene: a board, a phone, a crate
## of tapes. Optionally solid, optionally something the player can interact
## with. It only reports [signal used]; the scene's director decides what
## that means, so the same prop works in any beat.

signal used(by: Node2D)

## What the block stands in for. Not shown in play: the player finds props
## through the [InteractPrompt]. Reviewers see it with the debug overlay (F3),
## like the street's map labels.
@export var label_text: String = ""
## False lets actors walk over it (a cord on the floor, tracks in sawdust).
@export var solid: bool = true
## Creates an [Interactable] around the block's base.
@export var interactive: bool = false
## Size of the interact area, centred on the block's base.
@export var reach: Vector2 = Vector2(40.0, 40.0)
## Real art for the prop. When set it is drawn at [member art_rect] and the
## placeholder block and its label are hidden; collision and reach stay.
@export var art: Texture2D
## Where [member art] is drawn, relative to the block's origin (its base).
@export var art_rect: Rect2 = Rect2()
## Tint for [member art] (glass in front of it, say).
@export var art_modulate: Color = Color.WHITE

var art_sprite: Sprite2D

var interactable: Interactable
var _label: Label


func _ready() -> void:
	super()
	var collision: CollisionShape2D = $Collision
	collision.disabled = not solid
	if interactive:
		interactable = Interactable.new()
		interactable.name = "Interactable"
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = reach
		shape.shape = box
		shape.position = Vector2(0.0, -minf(size.y, 16.0) / 2.0)
		interactable.add_child(shape)
		add_child(interactable)
		interactable.interacted.connect(func(by: Node2D) -> void: used.emit(by))
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 8)
	_label.add_theme_color_override(&"font_color", Color(1, 1, 1, 0.9))
	_label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override(&"outline_size", 3)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(maxf(size.x, 96.0), 12.0)
	_label.position = Vector2(-_label.size.x / 2.0, -size.y - 12.0)
	_label.name = "DebugLabel"
	_label.visible = false
	if art == null:
		_label.add_to_group(&"debug_only")
	add_child(_label)
	set_label(label_text)
	if art != null:
		($Visual as CanvasItem).visible = false
		_label.visible = false
		art_sprite = Sprite2D.new()
		art_sprite.name = "Art"
		art_sprite.texture = art
		art_sprite.centered = false
		art_sprite.position = art_rect.position
		art_sprite.scale = art_rect.size / art.get_size() if art_rect.has_area() else Vector2.ONE
		art_sprite.modulate = art_modulate
		add_child(art_sprite)
		move_child(art_sprite, 0)


func _shows_rectangle() -> bool:
	return art == null and super()


## Painted art replaces the drawn furniture too.
func _draw() -> void:
	if art == null:
		super()


func set_label(text: String) -> void:
	label_text = text
	if _label != null:
		_label.text = text


## Where the [InteractPrompt] sits: just above the drawn prop.
func get_prompt_anchor() -> Vector2:
	var top: float = art_rect.position.y if art != null else -size.y
	return global_position + Vector2(0.0, top)


## Turns the interaction on or off without removing it.
func set_interactive(value: bool) -> void:
	if interactable != null:
		_enable(value)


func is_interactive() -> bool:
	return interactable != null and interactable.enabled


## Shows or hides the prop, its collision and its interaction together.
func set_present(value: bool) -> void:
	visible = value
	var collision: CollisionShape2D = $Collision
	collision.set_deferred(&"disabled", not (value and solid))
	if interactable != null:
		_enable(value and interactive)


## Off also takes it off the interact layer, so it can't hide what's behind it.
func _enable(value: bool) -> void:
	interactable.enabled = value
	interactable.collision_layer = Interactable.LAYER_BIT if value else 0
