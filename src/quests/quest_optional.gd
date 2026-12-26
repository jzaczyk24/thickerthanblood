class_name QuestOptional
extends Resource
## An optional objective of a side story (ADR 0043): a flag the story sets
## along the way, and a bonus paid with the story's own reward if it is set.

@export var flag: StringName = &""
## One line, shown in the log.
@export var text: String = ""
@export var reward_money: int = 0
@export var reward_items: Array[ItemData] = []
@export var achievement: StringName = &""
