class_name TrainingData
extends Resource
## One of Sergio's neighborhood training trees (docs/COMBAT_DESIGN.md,
## "Teachers" and "Made in Queens"; ADR 0017). Lessons are reusable
## progression events; finishing [member steps] lessons completes the tree,
## which adds a Made in Queens hit and backdrop and grants [member rewards].

@export var id: StringName = &""
@export var neighborhood: String = ""
## Who teaches (the design's roles; PLACEHOLDER where it has none).
@export var teacher: String = ""
@export var steps: int = 3
@export var rewards: Array[RewardData] = []
