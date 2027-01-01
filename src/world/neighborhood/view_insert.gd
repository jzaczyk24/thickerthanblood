class_name ViewInsert
extends CanvasLayer
## A full-screen painted close-up over the room (the EMS coffee counter,
## dispatch desk and flashlight handoff). The player is held while it is up;
## interact, accept or cancel puts it away. Presentation only: nothing is
## granted or saved here.

signal closed

const LOCK: StringName = &"view_insert"

var texture: Texture2D
var player: Player

var _age: int = 0


static func open(level: Level, art: Texture2D) -> ViewInsert:
	var view := ViewInsert.new()
	view.name = "ViewInsert"
	view.texture = art
	view.player = level.player
	level.add_child(view)
	return view


func _ready() -> void:
	layer = 55
	var rect := TextureRect.new()
	rect.name = "Art"
	rect.texture = texture
	rect.size = Vector2(640, 360)
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(rect)
	if player != null:
		player.lock_controls(LOCK)


func _process(_delta: float) -> void:
	_age += 1


func _input(event: InputEvent) -> void:
	# The press that opened it must not close it again.
	if _age < 2 or event.is_echo() or not event.is_pressed():
		return
	if event.is_action(&"interact") or event.is_action(&"ui_accept") or event.is_action(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	if player != null:
		player.unlock_controls(LOCK)
	closed.emit()
	queue_free()
