class_name PizzaWalkOff
extends Node
## The joke outside Jimmy's (Substory #01, playtest 04), played instead of
## being described: the man points up the street, and Sergio is already
## walking off while he's still talking about his sister's cat.
##
## A child of the man's [Npc]. His script raises [code]~ do pg_man_points[/code]
## and [code]~ do pg_sergio_walks_off[/code]. The walk runs under the open
## dialogue box; closing the box early puts Sergio where the walk ends. The
## script only reaches these lines once, so talking again never replays it.

const POINTS: StringName = &"pg_man_points"
const WALKS_OFF: StringName = &"pg_sergio_walks_off"
## Where Sergio ends up, from the man: clear of him, north along the
## sidewalk towards 12th Road, well short of the door, the street encounter
## and the seam.
const END_OFFSET: Vector2 = Vector2(34, -76)
## The column he walks up, so he goes past the man and not through him.
const LANE_OFFSET: float = 34.0
const SPEED: float = 38.0
const POINT_SECONDS: float = 1.5

var dialogue_box: DialogueBox
## The walk now playing, or null.
var _tween: Tween
var _player: Player
var _end: Vector2


func _ready() -> void:
	var level: Node = get_tree().current_scene
	if dialogue_box == null and level != null:
		dialogue_box = level.get_node_or_null(^"%DialogueBox") as DialogueBox
	if dialogue_box != null:
		dialogue_box.event_raised.connect(_on_event)
		dialogue_box.closed.connect(_finish)


func is_walking() -> bool:
	return _player != null


## Where the walk ends, in the man's level.
func end_point() -> Vector2:
	return (get_parent() as Node2D).global_position + END_OFFSET


func _on_event(event_name: StringName) -> void:
	if event_name == POINTS:
		_point()
	elif event_name == WALKS_OFF:
		_walk_off()


## Turns up the street and points (his pointing frame; frames without one get
## a quick arrow off his hand).
func _point() -> void:
	var man: Npc = get_parent() as Npc
	man.face(Direction8.NORTH)
	var sprite: DirectionalSprite = man.get_node(^"%Sprite") as DirectionalSprite
	if sprite.set_pose(&"point"):
		var held: Tween = sprite.create_tween()
		held.tween_interval(POINT_SECONDS)
		held.tween_callback(sprite.clear_pose)
		return
	var arrow := Polygon2D.new()
	arrow.name = "Point"
	arrow.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(0, -8), Vector2(5, 0), Vector2(2, 0), Vector2(2, 8), Vector2(-2, 8), Vector2(-2, 0)])
	arrow.color = Color("#ffebcc")
	arrow.position = Vector2(16, -44)
	man.add_child(arrow)
	var tween: Tween = arrow.create_tween()
	for i: int in 3:
		tween.tween_property(arrow, ^"position:y", -54.0, 0.25)
		tween.tween_property(arrow, ^"position:y", -44.0, 0.25)
	tween.tween_callback(arrow.queue_free)


func _walk_off() -> void:
	var level: Level = get_tree().current_scene as Level
	if level == null or _player != null:
		return
	_player = level.player
	_player.lock_controls(&"walk_off")
	# It is Sergio who walks off, whoever was in front.
	GameState.travel.stage(&"walk_off", TravelingParty.SERGIO)
	_end = end_point()
	var lane: float = (get_parent() as Node2D).global_position.x + LANE_OFFSET
	var path: Array[Vector2] = []
	if absf(_player.global_position.x - lane) > 1.0:
		path.append(Vector2(lane, _player.global_position.y))
	path.append(_end)
	_player.scripted_moving = true
	_tween = create_tween()
	var from: Vector2 = _player.global_position
	for point: Vector2 in path:
		var step: Vector2 = point - from
		if step.length() < 0.5:
			continue
		_tween.tween_callback(_player.set.bind(&"facing", Direction8.snap(step)))
		_tween.tween_property(_player, ^"global_position", point, step.length() / SPEED)
		from = point
	_tween.tween_callback(_arrive)


func _arrive() -> void:
	if _player != null:
		_player.scripted_moving = false


## The box has closed: he's at the end of the walk, and free.
func _finish() -> void:
	if _player == null:
		return
	if _tween != null:
		_tween.kill()
		_tween = null
	_player.global_position = _end
	_player.facing = Vector2.UP
	_player.scripted_moving = false
	_player.reset_physics_interpolation()
	_player.unlock_controls(&"walk_off")
	GameState.travel.release(&"walk_off")
	_player = null


## A scene change mid-walk hands the lead back too.
func _exit_tree() -> void:
	GameState.travel.release(&"walk_off")
