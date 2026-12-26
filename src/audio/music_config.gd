class_name MusicConfig
extends Resource
## Which cue plays for each game-wide role, and how fast music changes.
## Authored at [code]data/music/music_config.tres[/code]. Cues are named by
## their manifest key (see [MusicCue.key]). Places and fights pick their own
## music on [Level] and [EncounterData]; this is for everything else.

@export_group("Roles")
## Title theme: Before Eleven, cue 17 of James's V3 soundtrack, written for
## the title screen. (Across the River played here before V3.)
@export var title_cue: StringName = &"before_eleven"
## How much quieter the title plays than gameplay, in dB (James set -7
## for Across the River, then asked for Before Eleven a little louder: -3).
@export var title_volume_db: float = -3.0
## A different render for the title cue, played in place of the manifest's.
## Empty (James's Logic studio mix plays, from the manifest) unless set.
@export_file("*.ogg") var title_render: String = ""
## Regular fights, unless the encounter names its own.
@export var battle_cue: StringName = &"on_sight"
## For boss encounters to name; not chosen automatically.
@export var boss_cue: StringName = &"you_got_a_problem"
@export var game_over_cue: StringName = &"shouldve_been_home_by_now"
@export var continue_cue: StringName = &"continue"
@export var return_to_title_cue: StringName = &"return_to_title"
## An ordinary win, while Results is open: a short opening phrase, once, into
## a quiet loop. For audition (docs/pt06/README.md). A cue the soundtrack
## doesn't have is skipped and the battle music simply carries on.
@export var victory_cue: StringName = &"ordinary_win"
@export var victory_bed_cue: StringName = &"results_bed"
@export var victory_cue_volume_db: float = 0.0
## The Morales kitchen on the first morning. James picks: [code]kitchen_keys[/code]
## (A, leaves the pulse for Alex) or [code]kitchen_pulse[/code] (B).
@export var morning_cue: StringName = &"kitchen_keys"

@export_group("Fades (seconds)")
## Ordinary music changes, such as walking into a place with other music.
@export var crossfade: float = 1.0
## Title music fading in, and a cue coming up to full volume when it's
## asked for again louder.
@export var title_fade: float = 1.5
## Exploration out, battle in: quick.
@export var battle_fade: float = 0.3
## Battle music out, the win cue in.
@export var victory_cue_fade: float = 0.02
## The quiet loop in, under the end of the opening phrase.
@export var bed_fade: float = 0.02
## Exploration coming back after a win.
@export var victory_fade: float = 1.5
## Battle music out, Game Over in, after a loss.
@export var defeat_fade: float = 0.5
## What's left of the Game Over piano when a menu choice is made
## (assets/music/README.md: 120 ms).
@export var confirmation_fade: float = 0.12
## Old movement out at a beat-aligned switch, just enough to avoid a click.
@export var aligned_fade: float = 0.03

@export_group("Phrases")
## Bars per phrase for aligned changes outside a suite.
@export var phrase_bars: int = 4
## Bars per phrase inside a suite, counted at the suite's slowest tempo. With
## 4, Thicker Than Blood switches on a four-bar boundary in I and III (86 BPM)
## and an eight-bar boundary in II (172 BPM), as the score's notes say.
@export var suite_phrase_bars: int = 4
