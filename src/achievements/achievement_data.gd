class_name AchievementData
extends Resource
## An in-game achievement (no platform integration yet). Authored in
## data/achievements/, read-only at runtime. Unlocked state is one story
## flag, [code]achievement_<id>[/code], so saves carry it.

@export var id: StringName = &""
@export var display_name: String = ""
@export var description: String = ""
