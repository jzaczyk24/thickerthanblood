class_name PincheGatoMeow
extends StageZone
## Walking past the parked car while Sergio is following the pizza man's lead
## (quest stage 2): a meow, once (Substory #01, Scene 3). Pippo can't be
## seen yet, only heard.

const QUEST: StringName = &"substory_01_pinche_gato"
const HEARD: StringName = &"pg_meow_heard"


func _init() -> void:
	super()
	quest_id = QUEST
	at_stage = 2
	once_flag = HEARD
	sound = &"meow"
