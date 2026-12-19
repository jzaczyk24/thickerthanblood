class_name ProgressionEventData
extends Resource
## A reusable reason to advance (ADR 0017): a meal, a favor, a side story,
## a lesson. Story content fires it by id ([method Progression.trigger]),
## so quests never touch bond numbers themselves.

@export var id: StringName = &""
@export var display_name: String = ""
## Can happen more than once (meals, lessons).
@export var repeatable: bool = false
## Only once this story flag is set (empty: always).
@export var requires_flag: StringName = &""
## Bond id -> points.
@export var bond_points: Dictionary[StringName, int] = {}
## Training id -> lessons.
@export var training: Dictionary[StringName, int] = {}
## Items handed over each time it happens (side-story and tournament
## prizes, valuables included; ADR 0018).
@export var reward_items: Array[ItemData] = []
## Story flags to set.
@export var set_flags: Array[StringName] = []
