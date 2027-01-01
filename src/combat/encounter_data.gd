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
## XP each fighter gets on the first win, in full, fallen or not (ADR 0039).
## Leave it at 0 for a challenge: [member ChallengeData.reward_xp] is its own.
@export var xp_reward: int = 0
## The trigger only appears once this story flag is set; empty for always.
@export var requires_flag: StringName = &""
## Alex's The Sit-Down can end it peacefully (bosses still refuse).
@export var terms_possible: bool = false
## A bout, not a street fight (optional challenges): losing sends the
## player back to where it started with 1 HP instead of game over.
@export var friendly: bool = false
## Who fights beside Sergio, by character id (&"alex"), each one commanded
## by the player like Sergio is. Empty: he fights alone. Their HP and SP are
## the party's own, so they carry back to the map and into saves.
@export var allies: Array[StringName] = []
## No backup: only Sergio fights, whatever [member allies] says.
@export var solo: bool = false
## The Item command is unavailable for the whole fight.
@export var no_items: bool = false

## Leans the escalation roll toward or away from a shootout, in percent,
## for every armed enemy here (a tense standoff +, a schoolyard scrap -).
@export_range(-100, 100) var escalation: int = 0

@export var backdrop: Texture2D
## How far below the usual spots the party stands, in pixels, for a backdrop
## whose floor starts lower (the Stag Lodge ring).
@export var party_drop: float = 0.0

## A dialogue file played in the level the player returns to after the first
## win (the lines "following victory"), once. Empty for none.
@export_file("*.txt") var after_dialogue: String = ""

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
