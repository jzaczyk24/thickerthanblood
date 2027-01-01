extends NeighborhoodLevel
## The Stag Lodge (underground wrestling). On arriving, the camera holds on
## the lodge sign over the ring, then pans down to the party; moving cuts the
## pan short. Not on the way back from a bout (docs/STAG_LODGE.md).

## Camera centre that puts the top of the view on the sign.
const SIGN_AT: Vector2 = Vector2(256, 100)
const HOLD_SECONDS: float = 0.8
const PAN_SECONDS: float = 1.5

var _eye: Node2D
var _pan: Tween


func _ready() -> void:
	var arriving: bool = not is_resuming()
	super()
	if arriving:
		_show_sign()


func is_showing_sign() -> bool:
	return _eye != null


func _show_sign() -> void:
	_eye = Node2D.new()
	_eye.name = "SignEye"
	_eye.position = SIGN_AT
	add_child(_eye)
	camera.target = _eye
	_pan = create_tween()
	_pan.tween_interval(HOLD_SECONDS)
	_pan.tween_method(_pan_to_player, 0.0, 1.0, PAN_SECONDS).set_trans(Tween.TRANS_SINE)
	_pan.tween_callback(end_sign)


func _pan_to_player(weight: float) -> void:
	_eye.global_position = SIGN_AT.lerp(player.global_position, weight)


func _physics_process(_delta: float) -> void:
	if _eye != null and player.velocity != Vector2.ZERO:
		end_sign()


func end_sign() -> void:
	if _eye == null:
		return
	_pan.kill()
	_eye.queue_free()
	_eye = null
	camera.target = player
