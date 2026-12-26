class_name QuestData
extends Resource
## A tracked side quest (ADR 0019): it shows in the quest log and its NPCs
## carry an objective marker. Ambient discoveries (a joke at a bus stop, a
## lost driver) are never QuestData: they are only flags and dialogue.
##
## Progress is one integer story flag, [code]quest_<id>[/code]: 0 not
## started, 1 the first objective, and so on. Dialogue moves it with
## [code]~ set quest_<id> = 2[/code] and finishes it with
## [code]~ do quest_done_<id>[/code] (see [WorldEvents]).
## Authored by tools/build_whitestone_data.gd.

@export var id: StringName = &""
## Verbatim from the design docs where they name it.
@export var title: String = ""
@export var neighborhood: String = ""
## Who hands it out, for the log.
@export var giver: String = ""
## Optional prerequisites (ADR 0031): story flags that must be set, and side
## stories that must be finished, before this one can start. Empty: always
## available. Its marker and map "!" stay hidden until then; a script asks
## with [code]~ do check_quest_<id>[/code] and reads [code]quest_<id>_open[/code].
@export var requires_flags: Array[StringName] = []
@export var requires_quests: Array[StringName] = []
## Further prerequisites as [Requirements] conditions (party member, level,
## a flag that must be unset, ...).
@export var requires: PackedStringArray = []
## Bonuses for doing more than the story asks.
@export var optional: Array[QuestOptional] = []
## One line per stage: objectives[0] is stage 1.
@export var objectives: Array[String] = []
@export var reward_money: int = 0
@export var reward_items: Array[ItemData] = []
## Fired once on completion (bond points, training; ADR 0017).
@export var progression_event: StringName = &""
## Story flags set on completion (world-state changes).
@export var set_flags: Array[StringName] = []
## Money that belongs to the quest, not the player (the communion
## envelopes): kept in its own ledger flag, never in GameState.money or the
## inventory, so it can't be spent in shops or counted as resale goods.
@export var fund_label: String = ""
@export var fund_cents: int = 0
## Achievement unlocked once on completion ([Achievements]); empty for none.
@export var achievement: StringName = &""
