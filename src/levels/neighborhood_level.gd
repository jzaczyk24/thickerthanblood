class_name NeighborhoodLevel
extends Level
## A street or room in a neighborhood (Whitestone first). Clears the
## once-per-visit flags on arrival, so the barber tells one chapter a visit
## and the mechanic teaches one lesson a visit.

@export var visit_flags: Array[StringName] = []


func _ready() -> void:
	for flag: StringName in visit_flags:
		GameState.clear_flag(flag)
	super()
