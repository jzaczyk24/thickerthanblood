class_name CarAlarm
extends Area2D
## A parked car that cycles through all six alarm sounds when someone walks
## too close (docs/QUEENS_DEEP_CUTS.md, "Around the borough": Cars). Placeholder
## tones until real sound effects exist. Sets off once per visit.

const PLAYER_LAYER_BIT: int = 1 << 1
## Six patterns: pitch of the horn tone, beeps, gap.
const PATTERNS: Array[Vector3] = [
	Vector3(1.0, 4, 0.18), Vector3(1.5, 6, 0.08), Vector3(0.7, 3, 0.3),
	Vector3(1.2, 8, 0.05), Vector3(0.9, 2, 0.45), Vector3(1.8, 5, 0.12),
]

var going_off: bool = false
var patterns_played: int = 0


func _init() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER_BIT
	monitorable = false


func _ready() -> void:
	body_entered.connect(func(body: Node2D) -> void:
		if body is Player:
			set_off())


func set_off() -> void:
	if going_off or patterns_played > 0:
		return
	going_off = true
	for pattern: Vector3 in PATTERNS:
		patterns_played += 1
		for beep: int in int(pattern.y):
			if not is_inside_tree():
				return
			var player: AudioStreamPlayer = PlaceholderSfx.play(self, &"horn", -14.0)
			if player != null:
				player.pitch_scale = pattern.x
			await get_tree().create_timer(pattern.z + 0.12, false).timeout
	going_off = false
