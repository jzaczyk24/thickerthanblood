class_name TravelHome
extends Node2D
## Out the Malba back door: the brothers get into their car, a short cut of
## the road, then Whitestone, where [CarArrival] pulls up. No dialogue.
## The driveway and road backdrops are PLACEHOLDER until James's art.

const SCENE: String = "res://src/levels/prologue/travel_home.tscn"
## Alex's Adler B32 (assets/vehicles/2002/README.md).
const CAR_ART: String = "res://assets/vehicles/2002/alex_coupe_map.png"
const BROTHERS: Array[String] = ["res://assets/characters/sergio/sergio_frames.tres",
	"res://assets/characters/alex/alex_frames.tres"]
## Where each brother ends up (same order as [constant BROTHERS]), relative
## to the car: Alex drives, so he takes the left-hand door (north, nose
## east); Sergio goes round the tail to the passenger door.
const DOOR_PATHS: Array[Array] = [
	[Vector2(-130, 62), Vector2(2, 62)],
	[Vector2(-70, -54), Vector2(14, -54)],
]
const DRIVEWAY: Color = Color(0.24, 0.23, 0.25)
const LAWN: Color = Color(0.16, 0.22, 0.17)
const ROAD: Color = Color(0.13, 0.13, 0.15)
const LANE_PAINT: Color = Color(0.75, 0.66, 0.34)

## Which shot is up: "leaving", "road" or "done" (for tests).
var shot: StringName = &""

var _fade: ColorRect


func _ready() -> void:
	# The house cue carries into the drive; Whitestone crossfades from it.
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_play.call_deferred()


func _play() -> void:
	var stage: Node2D = _get_in()
	await _fade_to(0.0)
	var brothers: Array[Node] = stage.find_children("*", "AnimatedSprite2D", true, false)
	var car: Node2D = stage.get_node(^"Car") as Node2D
	var walks: Array[Tween] = []
	for i: int in brothers.size():
		var walk: Tween = create_tween()
		for point: Vector2 in DOOR_PATHS[i]:
			walk.tween_property(brothers[i], ^"position", car.position + point, 0.5)
		walks.append(walk)
	await walks.back().finished
	for brother: Node in brothers:
		(brother as CanvasItem).visible = false
	PlaceholderSfx.play(self, &"bump", -10.0)
	await _wait(0.35)
	PlaceholderSfx.play(self, &"engine", -8.0)
	var off: Tween = create_tween()
	off.tween_property(car, ^"position:x", 760.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await off.finished
	await _fade_to(1.0)
	stage.free()
	await _road()
	shot = &"done"
	GameState.set_flag(CarArrival.PENDING)
	var hood: Neighborhood = Neighborhood.for_level(GameState.FIRST_LEVEL)
	GameState.set_location(GameState.FIRST_LEVEL, StringName(String(hood.arrival().get("spawn", ""))))
	get_tree().change_scene_to_file.call_deferred(GameState.FIRST_LEVEL)


## Shot 1: the two of them walk down to the car and get in.
func _get_in() -> Node2D:
	shot = &"leaving"
	var stage: Node2D = _stage(LAWN, Rect2(0, 200, 640, 110), DRIVEWAY)
	var car: Sprite2D = _car(Vector2(330, 250))
	stage.add_child(car)
	for i: int in BROTHERS.size():
		var brother := AnimatedSprite2D.new()
		brother.sprite_frames = load(BROTHERS[i])
		brother.position = Vector2(130.0 + i * 34.0, 196.0 + i * 8.0)
		brother.offset = Vector2(0, -32)
		brother.scale = Vector2.ONE * MapScale.CHARACTER
		brother.play(&"walk_e")
		stage.add_child(brother)
	return stage


## Shot 2: a few seconds of road.
func _road() -> void:
	shot = &"road"
	var stage: Node2D = _stage(LAWN, Rect2(0, 130, 640, 150), ROAD)
	var dashes := Node2D.new()
	stage.add_child(dashes)
	for i: int in 12:
		var dash := Line2D.new()
		dash.points = PackedVector2Array([Vector2(i * 80.0, 196), Vector2(i * 80.0 + 36.0, 196)])
		dash.width = 3.0
		dash.default_color = LANE_PAINT
		dashes.add_child(dash)
	stage.add_child(_car(Vector2(280, 220)))
	create_tween().tween_property(dashes, ^"position:x", -240.0, 1.4)
	PlaceholderSfx.play(self, &"engine", -10.0)
	await _fade_to(0.0)
	await _wait(0.8)
	await _fade_to(1.0)


func _stage(back: Color, strip: Rect2, strip_color: Color) -> Node2D:
	var stage := Node2D.new()
	add_child(stage)
	for entry: Array in [[Rect2(0, 0, 640, 360), back], [strip, strip_color]]:
		var fill := Polygon2D.new()
		var rect: Rect2 = entry[0]
		fill.polygon = PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
				Vector2(rect.position.x, rect.end.y)])
		fill.color = entry[1]
		stage.add_child(fill)
	return stage


## Alex's Adler turned side on, nose east (the art's nose points south).
func _car(at: Vector2) -> Sprite2D:
	var car := Sprite2D.new()
	car.name = "Car"
	car.texture = load(CAR_ART)
	car.rotation = -PI / 2.0
	car.scale = Vector2.ONE * MapScale.VEHICLE
	car.position = at
	return car


func _fade_to(alpha: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_fade, ^"color:a", alpha, 0.35)
	await tween.finished


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false, true).timeout
