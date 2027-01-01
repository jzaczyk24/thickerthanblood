class_name CallStage
extends Control
## Plays a [CallReel] over the battlefield: one draw list at a time, at the
## fighters' live positions, clipped to the rows above the party panel. The
## caller's sprite gives way to the phone frames and comes back at the end.
##
## Presentation only. It is handed time ([method advance]) and reports each
## step; the battle resolved the call before the reel started, so skipping,
## missing art or freeing this node can't change or repeat a result.

## A step went up. Skipped steps aren't reported, except the impact.
signal step_shown(step: Dictionary)
signal finished

const ART: String = "res://assets/combat/backup/"
## The battlefield above the bottom panel: rows 0 to 254.
const BOUNDS := Rect2(0, 0, 640, 255)
## "line" is this far left of the frontmost foe reached.
const LINE_BACK: float = 45.0

var caller: Node2D
## Foes the call reached, the chosen one first, and allies it helped.
var foes: Array[Node2D] = []
var allies: Array[Node2D] = []
## The foe a tow takes away; only this one ever moves. Null if nobody left.
var removed: Node2D
## The sides are swapped (a boss fight): the shots play in a mirror, so their
## art and offsets stay as authored.
var mirrored: bool = false

var _steps: Array[Dictionary] = []
var _index: int = -1
var _left: float = 0.0
var _impact_done: bool = false
var _dragged: Vector2 = Vector2.ZERO
var _phone: Sprite2D
var _art: Dictionary[StringName, Texture2D] = {}


func _init() -> void:
	position = BOUNDS.position
	size = BOUNDS.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func play(reel: CallReel) -> void:
	_steps = reel.steps
	_index = -1
	_impact_done = false
	_enter(0)


func is_playing() -> bool:
	return _index >= 0


## The step showing now, or {} when nothing plays.
func get_step() -> Dictionary:
	return _steps[_index] if is_playing() else {}


## Spends [param ms] milliseconds, however many steps that covers.
func advance(ms: float) -> void:
	if not is_playing():
		return
	_left -= ms
	while is_playing() and _left <= 0.0:
		if _index + 1 < _steps.size():
			_enter(_index + 1)
		else:
			_finish()


## Jumps to the next beat, or with [param everything] to the end. Neither
## passes an unread line. A skipped impact is still reported, once. The
## empty last step then holds [param hold_ms] for the message; skipping
## that ends the reel.
func skip(everything: bool, hold_ms: float) -> void:
	if not is_playing():
		return
	var last: int = _steps.size() - 1
	if _index == last:
		_finish()
		return
	var to: int = _index + 1
	while to < last and not _steps[to]["unread"] \
			and (everything or _steps[to]["beat"] == _steps[_index]["beat"]):
		if _steps[to]["event"] == CallShot.IMPACT:
			_report_impact(_steps[to])
		to += 1
	_left = 0.0
	_enter(to)
	if to == last:
		_left = maxf(hold_ms, 0.0)


## Where [param anchor] is now, in battle coordinates: one point, one per
## fighter for &"foes" and &"allies", or none if nobody fits.
func get_points(anchor: StringName) -> Array[Vector2]:
	var out: Array[Vector2] = []
	match anchor:
		&"alex":
			if is_instance_valid(caller):
				out.append(_seen(caller.position))
		&"target":
			if not foes.is_empty():
				out.append(_home(foes[0]))
		&"line":
			if not foes.is_empty():
				var front: float = -INF
				var ground: float = 0.0
				for foe: Node2D in foes:
					front = maxf(front, _home(foe).x)
					ground += _home(foe).y
				out.append(Vector2(front - LINE_BACK, roundf(ground / foes.size())))
		&"foes":
			for foe: Node2D in foes:
				out.append(_home(foe))
		&"allies":
			for ally: Node2D in allies:
				out.append(_seen(ally.position))
		_:
			var slot: int = String(anchor).trim_prefix("ally").to_int()
			if String(anchor).begins_with("ally") and slot < allies.size():
				out.append(_seen(allies[slot].position))
	return out


## The layers drawn now, in order: {"key", "rect"}, clipped to
## [constant BOUNDS]. The phone isn't among them: it stands in for the
## caller's sprite.
func get_layers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_playing():
		return out
	for op: Dictionary in _steps[_index]["ops"]:
		var key: StringName = op["key"]
		var art: Texture2D = _texture(key)
		if art == null or _is_phone(key):
			continue
		for at: Vector2 in get_points(op["anchor"] as StringName):
			var full := Rect2((at + (op["offset"] as Vector2) - _pivot(key, art)).round(), art.get_size())
			var seen: Rect2 = full.intersection(BOUNDS)
			if seen.has_area():
				out.append({"key": key, "rect": seen, "region": Rect2(seen.position - full.position, seen.size)})
	return out


## True while a phone frame stands in for the caller's sprite.
func is_phone_up() -> bool:
	return is_instance_valid(_phone)


func _draw() -> void:
	if mirrored:
		draw_set_transform(Vector2(BOUNDS.size.x, 0.0), 0.0, Vector2(-1, 1))
	for layer: Dictionary in get_layers():
		draw_texture_rect_region(_texture(layer["key"] as StringName), layer["rect"] as Rect2, layer["region"] as Rect2)


func _enter(index: int) -> void:
	_index = index
	var step: Dictionary = _steps[index]
	_left += step["ms"] as int
	_drag(step["target_offset"] as Vector2)
	_show_phone(step)
	queue_redraw()
	if step["event"] == CallShot.IMPACT:
		_report_impact(step)
	else:
		step_shown.emit(step)


func _report_impact(step: Dictionary) -> void:
	if not _impact_done:
		_impact_done = true
		step_shown.emit(step)


func _finish() -> void:
	_index = -1
	_left = 0.0
	_drag(Vector2.ZERO)
	_show_phone({"ops": []})
	queue_redraw()
	finished.emit()


## Moves the towed foe by [param offset] from where it stood.
func _drag(offset: Vector2) -> void:
	if is_instance_valid(removed):
		removed.position += _seen_offset(offset - _dragged)
		_dragged = offset
	else:
		_dragged = Vector2.ZERO


func _home(fighter: Node2D) -> Vector2:
	return _seen(fighter.position - (_seen_offset(_dragged) if fighter == removed else Vector2.ZERO))


## A battlefield point as the shots see it, and the reverse.
func _seen(at: Vector2) -> Vector2:
	return Vector2(BOUNDS.size.x - at.x, at.y) if mirrored else at


func _seen_offset(by: Vector2) -> Vector2:
	return Vector2(-by.x, by.y) if mirrored else by


## The phone is a child of the caller's sprite, so it keeps its place in the
## draw order and its colour flashes.
func _show_phone(step: Dictionary) -> void:
	if not is_instance_valid(caller):
		return
	for op: Dictionary in step["ops"]:
		var key: StringName = op["key"]
		var art: Texture2D = _texture(key)
		if art == null or not _is_phone(key):
			continue
		if not is_instance_valid(_phone):
			_phone = Sprite2D.new()
			_phone.centered = false
			caller.add_child(_phone)
			caller.self_modulate.a = 0.0
		_phone.texture = art
		_phone.offset = (op["offset"] as Vector2) - _pivot(key, art)
		return
	if is_instance_valid(_phone):
		_phone.queue_free()
		_phone = null
		caller.self_modulate.a = 1.0


func _is_phone(key: StringName) -> bool:
	return String(key).begins_with("phone")


func _pivot(key: StringName, art: Texture2D) -> Vector2:
	var shot: CallShot = _steps[_index]["shot"] if is_playing() else null
	if shot != null and shot.pivots.has(key):
		return shot.pivots[key]
	return Vector2(art.get_width() / 2.0, art.get_height())


## A layer whose art is missing is left out; the rest of the call plays.
func _texture(key: StringName) -> Texture2D:
	if not _art.has(key):
		var path: String = ART + key + ".png"
		_art[key] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _art[key]
