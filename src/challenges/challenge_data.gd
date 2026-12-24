class_name ChallengeData
extends Resource
## An optional fight with rules and a record (ADR 0020): the retired boxer's
## exhibition, the underground wrestling ladder and each neighborhood's
## mastery bout. Started from dialogue with [code]~ do challenge_<id>[/code]
## (see [WorldEvents]); results kept in story flags by [Challenges].
## Authored by tools/build_challenges_data.gd.

## Exhibition, championship, bout (a ladder rung) or mastery (a training
## tree's last lesson).
@export var id: StringName = &""
@export var title: String = ""
@export var kind: StringName = &"bout"
@export var neighborhood: String = ""
## Who runs it, for the log.
@export var host: String = ""
@export var encounter: EncounterData

@export_group("Rules")
## Sergio's Weapon slot must be empty (gloves that "count as unarmed" don't).
@export var bare_hands: bool = false
## Sergio must carry a weapon of this family; -1 for any.
@export var required_family: int = -1
## A win counts only if the party used at least this many items.
@export var min_items_used: int = 0
## A win counts only if the party landed at least this many counters.
@export var min_counters: int = 0
## The rules in one line for the log and the lock reason.
@export var rule_text: String = ""

@export_group("Unlock")
## Training trees whose lessons must all be learned (mastered).
@export var requires_mastered: Array[StringName] = []
## Trees whose talking lessons must be done (all but the last step).
@export var requires_lessons: Array[StringName] = []
## Challenges that must be won first (a ladder).
@export var requires_challenges: Array[StringName] = []
## Story flags that must be set.
@export var requires_flags: Array[StringName] = []

@export_group("First win")
## Training trees advanced one lesson (the mastery bout's last step).
@export var training: Array[StringName] = []
@export var reward_items: Array[ItemData] = []
@export var reward_money: int = 0
## XP for the first counted win. 0 everywhere until James sets numbers;
## rematches never give any (ADR 0038).
@export var reward_xp: int = 0
@export var set_flags: Array[StringName] = []
@export var progression_event: StringName = &""
## Played after the first counted win, in the dialogue format
## (narration, or SPEAKER: line). Verbatim from the design docs.
@export var win_lines: PackedStringArray = []

@export_group("Rematch")
## Can be fought again after the first counted win.
@export var rematch: bool = false
## Paid for each rematch win.
@export var rematch_money: int = 0
