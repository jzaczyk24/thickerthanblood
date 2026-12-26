class_name IdleNudge
extends Node
## Notices a player who has stopped in a story room: no walking and no
## interaction for a while. Asks the director which step they may be missing
## and says so once per stop. Never while a beat is playing.

## The step the director named (a hint id), when the player has idled.
signal idled(step: StringName)

const PATIENCE: float = 9.0

var patience: float = PATIENCE
var _player: Player
## Returns the hint id for the next step, or "" when there is none.
var _next_step: Callable
var _still: float = 0.0
var _said: bool = false


func _init(player: Player = null, next_step: Callable = Callable()) -> void:
	_player = player
	_next_step = next_step


func _physics_process(delta: float) -> void:
	if not _player.controls_enabled or _player.velocity != Vector2.ZERO or Input.is_action_just_pressed(&"interact"):
		_still = 0.0
		_said = false
		return
	_still += delta
	if _said or _still < patience:
		return
	_said = true
	var step: StringName = _next_step.call()
	if not step.is_empty():
		idled.emit(step)
