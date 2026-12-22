class_name CarArrival
extends Node2D
## The brothers pull up where the level starts them: their car comes up the
## road, stops at the curb, they're on the sidewalk, and it pulls on (it
## ends up parked on 14th Avenue). No words, nothing to press. Not the
## first-drive hockey callback, which is [CarCallback]'s.

signal finished

## Set by the trip from Malba; the next neighborhood level plays this once.
const PENDING: StringName = &"arrive_by_car"
## Alex's Adler B32 (assets/vehicles/2002/README.md).
const CAR_ART: String = "res://assets/vehicles/2002/alex_coupe_map.png"
## The road's lane, east of the sidewalk the brothers start on.
const LANE_OFFSET: float = 96.0
const APPROACH: float = 320.0

## True while the car is on screen.
var playing: bool = false


func play(level: Level) -> void:
	playing = true
	var player: Player = level.player
	var follower: Node2D = level.get_node_or_null(^"World/Alex") as Node2D
	player.lock_controls(&"arrival")
	player.visible = false
	if follower != null:
		follower.visible = false
	var car := Sprite2D.new()
	car.name = "Car"
	car.texture = load(CAR_ART)
	car.scale = Vector2.ONE * MapScale.VEHICLE
	add_child(car)
	var stop: Vector2 = player.global_position + Vector2(LANE_OFFSET, -24.0)
	# Southbound in the near lane; the art's nose already points south.
	car.global_position = stop + Vector2(0.0, -APPROACH)
	PlaceholderSfx.play(self, &"engine", -10.0)
	await _drive(car, stop, 0.9, Tween.EASE_OUT)
	PlaceholderSfx.play(self, &"bump", -12.0)
	await get_tree().create_timer(0.3, false, true).timeout
	player.visible = true
	if follower != null:
		follower.visible = true
	await get_tree().create_timer(0.3, false, true).timeout
	PlaceholderSfx.play(self, &"engine", -14.0)
	await _drive(car, stop + Vector2(0.0, APPROACH + 80.0), 0.9, Tween.EASE_IN)
	car.queue_free()
	playing = false
	player.unlock_controls(&"arrival")
	finished.emit()


func _drive(car: Node2D, to: Vector2, seconds: float, ease_type: Tween.EaseType) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(car, ^"global_position", to, seconds).set_trans(Tween.TRANS_QUAD).set_ease(ease_type)
	await tween.finished
