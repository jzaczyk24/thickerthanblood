class_name PincheGatoMeow
extends Area2D
## Walking past the parked car while Sergio is following the pizza man's lead
## (quest stage 2): a meow, once (Substory #01, Scene 3). Pippo can't be
## seen yet, only heard.

const QUEST: StringName = &"substory_01_pinche_gato"
const HEARD: StringName = &"pg_meow_heard"
## Physics layer 2, the player.
const PLAYER_LAYER_BIT: int = 1 << 1


func _init() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER_BIT
	monitorable = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Player and Quests.stage(QUEST) == 2 and not GameState.is_flag_set(HEARD):
		GameState.set_flag(HEARD)
		Sfx.play(get_tree(), &"meow")
