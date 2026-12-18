# Thicker Than Blood
## Queens, 2002 • Original MIDI score • Draft 01

| Album | Cue | Title | Scene | BPM | Bars |
|---|---|---|---|---|---|
| 0:00 | 01 | 150th Street | Whitestone | 90 | 16 |
| 0:43 | 02 | Cash Only | Flushing | 94 | 24 |
| 1:45 | 03 | Last Stop on the N | Astoria | 96 | 24 |
| 2:46 | 04 | Sutphin | Jamaica | 140 | 32 |
| 3:42 | 05 | Eminent Domain | Long Island City | 84 | 20 |
| 4:40 | 06 | Under My Roof | Malba, DiStefano residence | 72 | 16 |
| 5:35 | 07 | Roosevelt After Five | Jackson Heights | 98 | 24 |
| 6:35 | 08 | On Sight | Regular battle | 108 | 24 |
| 7:29 | 09 | You Got a Problem? | Boss battle | 174 | 48 |
| 8:36 | 10 | Across the River | Gantry Plaza | 78 | 20 |
| 9:39 | 11 | Thicker Than Blood · I. Just Business | Final battle I | 86 | 16 |
| 10:23 | 12 | Thicker Than Blood · II. Collateral Damage | Final battle II | 172 | 32 |
| 11:08 | 13 | Thicker Than Blood · III. His Father's Son | Final battle III | 86 | 24 |
| 12:16 | 14 | Should've Been Home by Now | Game Over | 60 | 8 |
| 12:49 | 15 | Continue | Continue | 90 | 2 |
| 12:55 | 16 | Return to Title | Return to Title | 60 | 2 |

## Playback in Godot 4

Load cues from `res://assets/music/cues.json`. The paths in the manifest are relative to this folder. The stereo Vorbis renders contain the intended instruments, space and effects. The Type 1 MIDI files use General MIDI programs and channel 10 drums for editing. Playback timbre depends on the sound bank. The tape stop in 16 lives in the audio render only.

Godot imports 01 through 13 as full-length loops and 14 through 16 as one-shots. The MIDI and listening folders are excluded from imports. Play 14 once and let the menu rest in silence. On a choice, fade any remaining piano over 120 ms and play either 15 or 16 once. Keep the MP3 outside the game.

## Final boss suite · Thicker Than Blood

Cue 11 brings the metallic pulse of LIC to the waterfront. Cue 12 doubles the drum tempo while holding the piano motif at its original pace relative to 11. For a beat-aligned transition, switch on a four-bar boundary in 11 or an eight-bar boundary in 12. Cue 13 opens with the Whitestone hook, drops the drums in bars 13 to 16 and brings the strings, horn and beat together at bar 17. At the end of combat, cut to the waterfront ambience.

The album plays each cue once. The three finale movements run together. Both menu choices follow Game Over for auditioning.

## V3 soundtrack

[17 individual MP3s](v3/listening/) · [V3 source recordings, MIDI and game renders](v3/README.md)

V3 is staged separately from the active game soundtrack. Album track 01 is cue 17, Before Eleven. Tracks 02 through 17 correspond to cues 01 through 16.
