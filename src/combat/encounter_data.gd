class_name EncounterData
extends Resource
## A fight that can start from exploration: who you fight and what you get
## for winning. Authored in data/encounters/, read-only at runtime.

@export var id: StringName = &""
@export var enemies: Array[CharacterData] = []
## Paid once, on the first win, in cents.
@export var reward_money: int = 0
## Given once, on the first win.
@export var reward_items: Array[ItemData] = []
## The trigger only appears once this story flag is set; empty for always.
@export var requires_flag: StringName = &""
## Alex's The Sit-Down can end it peacefully (bosses still refuse).
@export var terms_possible: bool = false

@export var backdrop: Texture2D

@export_group("Music")
## What plays during the fight: a key from assets/music/v3/cues.json. Empty for
## the regular battle cue (MusicConfig.battle_cue); bosses name theirs,
## such as [code]&"you_got_a_problem"[/code].
@export var music_cue: StringName = &""
## After a win, bring back the exploration music from where it was. Off for
## fights that end in silence, such as the final battle.
@export var restore_music_after: bool = true


## Story flag set when it's won, so it isn't fought or paid twice.
func get_won_flag() -> StringName:
	return StringName("encounter_%s_won" % id)
