class_name BossPhaseData
extends Resource
## One movement of a multi-phase boss (ADR 0021): its own health bar, stats
## and moves ([member character]), its score and the staging that plays
## when it starts and ends. Read-only at runtime. Written by
## tools/build_gantry_data.gd.

@export var id: StringName = &""
## Shown over the phase's health bar, such as "I · Just Business".
@export var title: String = ""
## Stats, health and moves for this phase. Battle swaps the boss's
## [member CharacterState.data] to it at the handoff.
@export var character: CharacterData
## The battle background for this movement; null keeps the fight's own.
@export var backdrop: Texture2D
@export_group("Score")
## The cue this phase plays (docs/MUSIC.md keys).
@export var music_cue: StringName = &""
## A repeatable passage for a long phase, in bars counted from 1:
## after bar [member vamp_to_bar] ends, the music goes back to the start of
## [member vamp_from_bar] while the phase lasts. 0 for none.
@export var vamp_from_bar: int = 0
@export var vamp_to_bar: int = 0
## Where the ending cadence starts (bars from 1), reserved for victory. 0
## lets the cue play on from where it is.
@export var cadence_bar: int = 0
@export_group("Portraits")
## Portrait beats (zero-based frame numbers shared by both battle sheets)
## this phase moves through, in order. The first shows when the phase starts.
@export var beats: Array[int] = []
## Boss HP percent below which each later beat shows: one entry for each
## beat after the first.
@export var beat_below_percent: Array[int] = []
@export_group("Staging")
## Lines when the phase starts, as "SPEAKER: text" or plain narration.
## PLACEHOLDER marks lines James hasn't written.
@export var opening_lines: PackedStringArray = []
## Lines when the party breaks this phase's bar.
@export var closing_lines: PackedStringArray = []
## Lines keyed by beat (frame number) that play when that beat shows.
@export var beat_lines: Dictionary[int, PackedStringArray] = {}
@export_group("Rules")
## The boss's hits can't take a party member below 1 HP (I · Just Business).
@export var spares_party: bool = false
## Most actions in a row before the soonest party member is brought
## forward and any bonus expires (II · Collateral Damage). 0: no cap.
@export var max_streak: int = 0
## Heal cycles with no net progress before the stall report shows. 0: never.
@export var stall_cycles: int = 0
