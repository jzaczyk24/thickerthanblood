class_name HandTruck
extends Node2D
## The Moraleses' hand truck: a cart the player pushes in front of them.
## Interact with it to take the handles; the scene's director sets it down
## where it belongs (a stoop, behind a counter). While it's pushed, a small
## collision shape rides in front of the player so it can't go through walls.

signal grabbed(by: Player)
signal released

enum Cargo { EMPTY, FRIDGE, STEREO }

## How far in front of the player's feet the cart rides.
const PUSH_DISTANCE: float = 22.0
## The player walks slower with the handles in their hands.
const PUSH_SPEED: float = 110.0

@export var cargo: Cargo = Cargo.EMPTY:
	set(value):
		cargo = value
		queue_redraw()
		_update_label()
## Off while the story doesn't want the player to take it.
@export var grabbable: bool = true:
	set(value):
		grabbable = value
		if _interactable != null:
			_set_interactable(value and pusher == null)

var pusher: Player
var _interactable: Interactable
var _cart_shape: CollisionShape2D
var _saved_speed: float = 0.0
var _label: Label


func _ready() -> void:
	_interactable = Interactable.new()
	_interactable.name = "Interactable"
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(36, 36)
	shape.shape = box
	shape.position = Vector2(0, -10)
	_interactable.add_child(shape)
	add_child(_interactable)
	_set_interactable(grabbable)
	_interactable.interacted.connect(_on_interacted)
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 8)
	_label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	_label.add_theme_constant_override(&"outline_size", 3)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(96, 12)
	_label.position = Vector2(-48, -64)
	add_child(_label)
	_update_label()


func _physics_process(_delta: float) -> void:
	if pusher == null:
		return
	global_position = pusher.global_position + pusher.facing * PUSH_DISTANCE
	_cart_shape.position = Vector2(0, -8) + pusher.facing * PUSH_DISTANCE


func is_pushed() -> bool:
	return pusher != null


## Puts the handles in [param player]'s hands.
func grab(player: Player) -> void:
	if pusher != null:
		return
	pusher = player
	_set_interactable(false)
	_cart_shape = CollisionShape2D.new()
	_cart_shape.name = "CartShape"
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	_cart_shape.shape = circle
	player.add_child(_cart_shape)
	_saved_speed = player.move_speed
	player.move_speed = PUSH_SPEED
	_physics_process(0.0)
	reset_physics_interpolation()
	grabbed.emit(player)


## Lets go of the handles and leaves the cart at [param at].
func release(at: Vector2) -> void:
	if pusher == null:
		global_position = at
		return
	pusher.move_speed = _saved_speed
	_cart_shape.queue_free()
	_cart_shape = null
	pusher = null
	global_position = at
	reset_physics_interpolation()
	_set_interactable(grabbable)
	released.emit()


func _on_interacted(by: Node2D) -> void:
	if by is Player and grabbable:
		grab(by as Player)


func _update_label() -> void:
	if _label != null:
		_label.text = "HAND TRUCK" + ["", " + FRIDGE", " + STEREO"][cargo]


func _draw() -> void:
	# Two handles, a nose plate and wheels.
	draw_rect(Rect2(-9, -30, 2, 28), Color(0.35, 0.35, 0.38))
	draw_rect(Rect2(7, -30, 2, 28), Color(0.35, 0.35, 0.38))
	draw_rect(Rect2(-10, -3, 20, 3), Color(0.25, 0.25, 0.28))
	draw_circle(Vector2(-8, -1), 3, Color(0.1, 0.1, 0.1))
	draw_circle(Vector2(8, -1), 3, Color(0.1, 0.1, 0.1))
	match cargo:
		Cargo.FRIDGE:
			draw_rect(Rect2(-11, -50, 22, 47), Color(0.93, 0.93, 0.9))
			draw_rect(Rect2(-11, -34, 22, 1), Color(0.6, 0.6, 0.6))
		Cargo.STEREO:
			draw_rect(Rect2(-10, -18, 20, 15), Color(0.2, 0.18, 0.16))
			draw_rect(Rect2(-9, -30, 18, 12), Color(0.15, 0.15, 0.17))
			draw_rect(Rect2(-7, -40, 14, 10), Color(0.25, 0.22, 0.2))


## Off also takes it off the interact layer, so a cart in Sergio's hands
## doesn't stand between him and what he's facing.
func _set_interactable(value: bool) -> void:
	_interactable.enabled = value
	_interactable.collision_layer = Interactable.LAYER_BIT if value else 0
