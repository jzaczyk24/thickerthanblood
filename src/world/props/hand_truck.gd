class_name HandTruck
extends Node2D
## The Moraleses' hand truck: a cart the player pushes in front of them.
## Interact with it to take the handles; the scene's director sets it down
## where it belongs (a stoop, behind a counter). While it's pushed, a small
## collision shape rides in front of the player so it can't go through walls.

signal grabbed(by: Player)
signal released
## Interacted with while it can't be taken (see [member examine_verb]).
signal examined(by: Node2D)

enum Cargo { EMPTY, FRIDGE, STEREO }

## How far in front of the player's feet the cart rides.
const PUSH_DISTANCE: float = 22.0 * MapScale.CHARACTER
## The player walks slower with the handles in their hands.
const PUSH_SPEED: float = 110.0
## James's Before Eleven turns: 48 x 80 cells, wheels at (24, 80). Columns
## east, south, west, north; rows empty, refrigerator, stereo.
const TURNS: Texture2D = preload("res://assets/environment/prologue/before_eleven/props/cart_turns.png")
const CELL: Vector2 = Vector2(48, 80)
enum View { EAST, SOUTH, WEST, NORTH }

@export var cargo: Cargo = Cargo.EMPTY:
	set(value):
		cargo = value
		_update_art()
## Which way the cart is turned while it stands; pushing turns it with the
## player.
@export var view: View = View.SOUTH:
	set(value):
		view = value
		_update_art()
## Off while the story doesn't want the player to take it.
@export var grabbable: bool = true:
	set(value):
		grabbable = value
		if _interactable != null:
			_set_interactable(value and pusher == null)
## Non-empty offers this verb while the cart can't be taken, so walking up to
## it is never met with silence.
@export var examine_verb: String = "":
	set(value):
		examine_verb = value
		if _interactable != null:
			_set_interactable(grabbable and pusher == null)

var pusher: Player
var _interactable: Interactable
var _cart_shape: CollisionShape2D
var _saved_speed: float = 0.0
var _art: Sprite2D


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
	_art = Sprite2D.new()
	_art.name = "Art"
	var atlas := AtlasTexture.new()
	atlas.atlas = TURNS
	_art.texture = atlas
	_art.centered = false
	_art.scale = Vector2.ONE * MapScale.CHARACTER
	_art.position = Vector2(-CELL.x / 2.0, -CELL.y) * MapScale.CHARACTER
	add_child(_art)
	_update_art()


## The prompt over the cart: Sergio takes the handles.
func get_prompt_verb() -> String:
	return "Grab hand truck" if grabbable else examine_verb


func get_prompt_anchor() -> Vector2:
	return global_position + Vector2(0.0, -CELL.y * MapScale.CHARACTER + 8.0)


func _physics_process(_delta: float) -> void:
	if pusher == null:
		return
	global_position = pusher.global_position + pusher.facing * PUSH_DISTANCE
	_cart_shape.position = Vector2(0, -8) + pusher.facing * PUSH_DISTANCE
	view = view_for(pusher.facing)
	# Side on, Sergio leans into the handles (James's push strides).
	var sprite: DirectionalSprite = pusher.get_node_or_null(^"%Sprite") as DirectionalSprite
	if sprite != null:
		if view == View.EAST or view == View.WEST:
			sprite.set_pose(&"push", view == View.WEST, pusher.velocity != Vector2.ZERO or pusher.scripted_moving, true)
		else:
			sprite.clear_pose()


## The turn that shows the cart going [param direction]: side on unless it
## points mostly up or down.
static func view_for(direction: Vector2) -> View:
	if absf(direction.x) >= absf(direction.y) - 0.01:
		return View.WEST if direction.x < 0.0 else View.EAST
	return View.NORTH if direction.y < 0.0 else View.SOUTH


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
	var sprite: DirectionalSprite = pusher.get_node_or_null(^"%Sprite") as DirectionalSprite
	if sprite != null:
		sprite.clear_pose()
	_cart_shape.queue_free()
	_cart_shape = null
	pusher = null
	global_position = at
	reset_physics_interpolation()
	_set_interactable(grabbable)
	released.emit()


func _on_interacted(by: Node2D) -> void:
	if not by is Player:
		return
	if grabbable:
		grab(by as Player)
	elif not examine_verb.is_empty():
		examined.emit(by)


func _update_art() -> void:
	if _art != null:
		(_art.texture as AtlasTexture).region = Rect2(Vector2(view, cargo) * CELL, CELL)


## Off also takes it off the interact layer, so a cart in Sergio's hands
## doesn't stand between him and what he's facing.
func _set_interactable(value: bool) -> void:
	var on: bool = value or (not examine_verb.is_empty() and pusher == null and visible)
	_interactable.enabled = on
	_interactable.collision_layer = Interactable.LAYER_BIT if on else 0
