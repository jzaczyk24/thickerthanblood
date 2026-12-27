# Thicker Than Blood
## In-game score

Six neighborhoods, regular battles, boss battles, the Gantry Plaza negotiation, all three movements of the final battle and the title use audio-first recordings. The matching Logic sessions and MIDI files are archived arrangements. Re-exporting them would replace the approved performances. Use the OGG files for playback and `cues.json` for current timing.

| Cue | Scene | Recording | BPM | Bars |
|---|---|---|---:|---:|
| 01 | Whitestone | 150th Street | 90 | 24 |
| 02 | Flushing | Cash Only | 94 | 24 |
| 03 | Astoria | Last Stop on the N | 96 | 24 |
| 04 | Jamaica | Sutphin | 140 | 32 |
| 05 | Long Island City | Eminent Domain V3 | 84 | 20 |
| 07 | Jackson Heights | Roosevelt After Five | 98 | 24 |
| 08 | Regular battle | On Sight | 96 | 24 |
| 09 | Boss battle | You Got a Problem? | 174 | 48 |
| 10 | Gantry Plaza | Across the River | 78 | 20 |
| 11 | Final battle I | Just Business | 86 | 16 |
| 12 | Final battle II | Collateral Damage | 172 | 32 |
| 13 | Final battle III | His Father’s Son | 86 | 32 |
| 17 | Title screen | Before Eleven (Audio First B) | 76 | 24 |

The thirteen recordings are level-matched to about -16.8 LUFS. Just Business plays once and leads directly into Collateral Damage at double tempo. His Father’s Son plays once in 3/4. The other eleven recordings loop from sample zero. Eminent Domain V3 keeps the machinery for four bars before the orchestral entrance.

## Logic Pro sessions

All 17 game cues use 48 kHz stereo mixes. The game reads the OGG files and `cues.json`. The original listening album retains its earlier arrangements.

For cues 01, 03–05, 07 and 09–16, unzip [Queens-Score.logicx.zip](Logic/Queens-Score.logicx.zip). The [session guide](Logic/Session-guide.txt) lists the start bar, duration, tempo and meter for each cue. Exclude the one-bar gaps when exporting. The three finale movements retain their original timing and playback rules. The other four cues have individual Logic projects in the same folder.

## V3 • Original listening album

The table gives the original album timings. See the studio mixes below for updated in-game loop lengths.

| Start | ID | Title | Scene | BPM | Bars |
|---|---|---|---|---|---|
| 0:00 | 17 | Before Eleven | Title screen | 76 | 24 |
| 1:16 | 01 | 150th Street | Whitestone | 90 | 16 |
| 2:00 | 02 | Cash Only | Flushing | 94 | 24 |
| 3:02 | 03 | Last Stop on the N | Astoria | 96 | 24 |
| 4:03 | 04 | Sutphin | Jamaica | 140 | 32 |
| 4:59 | 05 | Eminent Domain | Long Island City | 84 | 20 |
| 5:57 | 06 | Under My Roof | Malba, DiStefano residence | 72 | 16 |
| 6:52 | 07 | Roosevelt After Five | Jackson Heights | 98 | 24 |
| 7:51 | 08 | On Sight | Regular battle | 108 | 24 |
| 8:46 | 09 | You Got a Problem? | Boss battle | 174 | 48 |
| 9:53 | 10 | Across the River | Gantry Plaza | 78 | 20 |
| 10:55 | 11 | Thicker Than Blood · I. Just Business | Final battle I | 86 | 16 |
| 11:40 | 12 | Thicker Than Blood · II. Collateral Damage | Final battle II | 172 | 32 |
| 12:25 | 13 | Thicker Than Blood · III. His Father's Son | Final battle III | 86 | 32 |
| 13:33 | 14 | Should've Been Home by Now | Game Over | 60 | 8 |
| 14:06 | 15 | Continue | Continue | 90 | 2 |
| 14:12 | 16 | Return to Title | Return to Title | 60 | 2 |

## Original album production notes

Cues 01–05, 07, 08, 10 and 17 use original source passages. Breaks contains the pre-chop stereo recordings and matching source MIDI. The recordings run faster and higher than the finished cuts. Pitch down by 3, 4, 2, 0, 5, 2, 3, 5 and 0 semitones respectively. For the title cue the beat enters at bar 9.

The main MIDI files provide the kit, bass, hook where present and sampler triggers. Mute Record cuts for ordinary MIDI playback. For a sampler, key 36 starts the first bar, increasing six keys per source bar. The other five keys per bar indicate approximate offsets in half beats. Follow MIDI gate lengths. Turntable effects, pitch slides, mix automation and exact slice offsets are audio-only. Use the OGG masters for playback.

## Playback

Cue 17 opens the album and keeps all existing cue IDs stable. Its 24 bars at 76 BPM form one full title loop. Set Godot's loop offset to zero. Fade on selection, leaving the 1990 opening scene room for street sounds. Reserve cue 01 for Whitestone.

The cue sheet uses paths relative to this folder. Set beats per bar from beats_per_bar and beat count from bars × beats_per_bar. Keep MIDI and Breaks outside the runtime imports. The MIDI contains the editable notes. Kit selection, sampled voices, effects and mastering live in the audio renders.

## Finale

The listening album retains the second arrangement of cues 11 and 13. The listening album also keeps the original recording of 12. For this listening cut, 11 and 13 each play once. Cue 11 builds into 12, which can loop. Cue 13 switches to 3/4 and resolves. For variable battle length, arrange separate holds before the last four bars of 11 and before bar 25 of 13. Those holds are not implemented here.

## Instrument credits

Piano uses Alexander Holm's [Salamander Grand Piano](https://tonejs.github.io/audio/salamander/README), the [Tone.js sample set](https://github.com/Tonejs/audio/tree/master/salamander), under [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). The recordings were trimmed, pitch shifted, enveloped, processed and mixed into these cues. Retain this credit with distributed music.

Additional instruments and drums use [GeneralUser GS](https://github.com/mrbumpy409/GeneralUser-GS) by S. Christian Collins, rendered via TinySoundFont. The author's [license](https://github.com/mrbumpy409/GeneralUser-GS/blob/main/documentation/LICENSE.txt) permits commercial music creation and describes incomplete provenance for some source samples. No raw bank is included. The main recording of 12 retains the original synthesized instruments.

## Before Eleven, Audio First B

Cue 17 uses the approved 48 kHz audio-first performance. Keep the original Logic session and MIDI as historical arrangements. The [previous game recording](../../../docs/pt07/audio/Before-Eleven-Logic-Archive.ogg) and the earlier listening album remain available.

## Flushing, Malba and battle studio mixes

The game uses the Malba loop below. The Flushing and regular battle projects preserve the previous mixes. Each starts at sample zero. Unzip the matching project in `Logic/` to edit the arrangement. The MIDI exports carry the notes and timing. The game mix also includes processing and cuts from the instrument prints.

| Cue | Logic session | BPM | Bars | Use |
|---|---|---:|---:|---|
| 02 | Cash-Only-Studio | 94 | 32 | Flushing (archive) |
| 06 | Ettore-Studio | 76 | 32 | DiStefano residence, keyed as `under_my_roof` |
| 08 | On-Sight-Studio | 108 | 40 | Regular battles (archive) |

Reserve `Logic/Ettore-Vintage-Upright-Solo.mp3` for Ettore’s death scene. Godot skips this folder. The residence uses the full ensemble.
