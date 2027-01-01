# Music

The game plays James's V3 soundtrack (17 cues, composed and rendered by James), in
`assets/music/v3/`. `assets/music/v3/cues.json` is the authoritative list: title, BPM,
bars, beats per bar, loop flag and the OGG render for every cue. The game plays the OGG
renders; the MIDI files, the original breaks and the listening MP3s sit in folders with a
`.gdignore`, so Godot never imports or exports them. The pre-V3 renders in
`assets/music/OGG/` are kept but ignored the same way (and `assets/music/cues.json` is no
longer read).
Don't edit the renders, their `.import` files or the manifest to fix game behaviour.

Playback goes through one autoload, `MusicManager` (`src/audio/music_manager.gd`). Game
code asks for music by intent; nothing else loads audio or knows a file path.

## Naming cues

Code and data name a cue by its **key**: the OGG file name without the number, in lower
case with underscores. The manager also accepts the cue number or the exact title.

| # | Key | Used for |
|---|---|---|
| 01 | `150th_street` | Whitestone exploration |
| 02 | `cash_only` | Flushing exploration |
| 03 | `last_stop_on_the_n` | Astoria exploration |
| 04 | `sutphin` | Jamaica exploration |
| 05 | `eminent_domain` | Long Island City exploration |
| 06 | `under_my_roof` | Malba, the 1990 return with the bag and the drawer in Alex’s room |
| 07 | `roosevelt_after_five` | Jackson Heights exploration |
| 08 | `on_sight` | Regular combat (default battle cue) |
| 09 | `you_got_a_problem` | Boss combat |
| 10 | `across_the_river` | Gantry Plaza confrontation before the final battle |
| 11 | `thicker_than_blood_i_just_business` | Final boss, phase one (plays once, then II) |
| 12 | `thicker_than_blood_ii_collateral_damage` | Final boss, phase two |
| 13 | `thicker_than_blood_iii_his_fathers_son` | Final boss, phase three, in 3/4 (plays once, resolves) |
| 14 | `shouldve_been_home_by_now` | Game Over (plays once, then silence) |
| 15 | `continue` | Continue confirmation |
| 16 | `return_to_title` | Return to Title confirmation |
| 17 | `before_eleven` | The title theme until 2027-01-01; kept |

Game-wide roles (title, regular battle, boss, Game Over, the two confirmations) and all
fade times are in `data/music/music_config.tres` (`MusicConfig`). The title
plays cue 31, Before Eleven (Refinement), at -3.4 dB, and New Game fades it out over 1.5 s as the 1990 prologue
opens; to change it, set `title_cue` and `title_volume_db` there
(add a new composition to the manifest first). No code changes.

The default music manager also loads the PT06 and PT09 manifests. Keep PT06 cues
18–21 available for comparison. James approved these [PT09 recordings](../assets/music/pt09/cues.json)
for Whitestone. [Editable arrangements and lossless mixes](../source/music/pt09/) live outside the game export.

| ID | Key | Placement |
|---|---|---|
| 22 | `kitchen_table` | Morales kitchen, 1990. The door still leads to `150th_street`. |
| 23 | `groceries` | Ettore arrives in Malba. Fade before Alex’s stereo. |
| 24 | `malba_sunday` | The keys cut to 2002. Continue through plates, reload and departure. |
| 25 | `paid` | Ordinary victory, two bars at 96 BPM, once. |
| 26 | `count_up` | Eight-bar results loop after `paid`. Early dismissal returns to the field. |

The Lamb Chop cues (James approved them on 2026-12-30; [standard and assignments](production/music.md),
[manifest](../assets/music/lamb_chop/cues.json)):

| ID | Key | Placement |
|---|---|---|
| 28 | `imported_goods` | DiStefano Construction office, Long Island City |
| 29 | `market_price` | Darius's storefront, Jamaica (interior) |
| 30 | `white_label` | Reserved: Hot Off the Burner reward, in `reserved.json`, which nothing loads |

28 and 29 loop from sample zero like the other cues: intro to the last bar before the run out.

The news and the following morning stay quiet. Cue 06 returns with the bag and
continues upstairs until the keys. The death-scene solo stays reserved.

## The title's opening

The title plays cue 31, Before Eleven (Refinement), which James approved on 2027-01-01
([manifest](../assets/music/title/cues.json), [composition](../source/music/title_alternatives/README.md)):
34 bars at 76 BPM, looping from sample zero. Cue 17, Audio First B, stays in the files and the
soundtrack list. The [old Logic mix](pt07/audio/Before-Eleven-Logic-Archive.ogg) is archived.
`title_render` in `data/music/music_config.tres` can swap in another file; it is empty. The
earlier derived drum opening (`assets/music/derived/`) is no longer used.

## Giving a new area music

Set `music_cue` on the level's root node (the `Level` script) to the cue's key. Whitestone
does this in `tools/build_150th_street.gd` (and so in `whitestone_150th_st.tscn`).

- **Empty** `music_cue` means "keep what's playing". Interiors leave it empty, so the
  street's music carries on through the bodega, Freddy's and the clothing shop.
- An interior **with** a cue (say a home using `under_my_roof`) crossfades to it; walking
  back out crossfades back, and the street continues from where it was.
- Moving between levels or spawn points that share a cue never restarts it.

## Giving an encounter music

On an `EncounterData` resource (`data/encounters/*.tres`):

- `music_cue`: empty for the regular battle cue; a boss names `you_got_a_problem`, the
  final battle `thicker_than_blood_i_just_business`.
- `restore_music_after`: on (default) brings exploration back after a win, from where it
  was when the fight began. Off ends the fight in silence and restores nothing (the
  final battle).

A loss always goes straight to the Game Over cue; exploration music is never heard between
the fight and the Game Over screen.

## Calling the manager from story or combat code

```gdscript
MusicManager.play(&"across_the_river")        # crossfade; no-op if already playing
MusicManager.stop()                           # fade to silence
MusicManager.push_override(&"under_my_roof")  # temporary music; saves what was playing
MusicManager.pop_override()                   # ... and brings it back from where it was
MusicManager.play_one_shot(&"continue")       # once, then silence
MusicManager.play_confirmation(&"continue")   # once; the next scene's music waits for it
MusicManager.play_then(&"paid", &"count_up")  # once, then loops the second
MusicManager.pause() / MusicManager.resume()
MusicManager.set_music_volume(0.8) / MusicManager.set_muted(true)   # saved to user://settings.cfg
```

### The final boss suite

Movement I plays once and leads straight into II when it ends; II loops until the fight or
the story asks for III; III (in 3/4) plays once and resolves into silence. A transition
queued during I replaces the automatic lead-in. The holds the score's notes describe for
variable battle length (before the last four bars of I, before bar 25 of III) aren't in
the renders, so they aren't implemented.

```gdscript
# The encounter's music_cue starts movement I; then, when the story says so:
MusicManager.queue_transition(&"thicker_than_blood_ii_collateral_damage")
MusicManager.queue_transition(&"thicker_than_blood_iii_his_fathers_son")
# The battle ends: restore_music_after = false on the encounter gives silence,
# or call MusicManager.end_battle(true, false) directly.
```

`queue_transition` switches on the next phrase boundary of the movement that's playing.
Phrases are counted at the suite's slowest tempo (`suite_phrase_bars = 4` at 86 BPM), so
the switch lands on a four-bar line in I and III (four bars of 3/4 in III) and an eight-bar line in II (172 BPM,
double time), as the score's notes ask. `Align.BAR`, `Align.BEAT` and `Align.NOW` are there
for other uses. A later request replaces a queued one; asking for what's already playing
cancels it.

## Street sounds

`StreetSound` (`src/world/neighborhood/street_sound.gd`) is a small positional sound a street
person makes: a shop bell, leaves, a vehicle. They are quiet, tied to the visible action, and
heard only near it. They don't touch the music.

## Auditioning (debug builds only)

Press **F4** in any level to open the soundtrack panel (F3's debug overlay hosts it).
It lists the loaded cues, has play, pause, resume and stop, shows the current cue, position,
bar and beat, BPM and loop status, the saved volume and mute, and rehearses exploration to
combat, victory, defeat, the Continue and Return to Title cues and the three final boss
movements with phrase-aligned changes. Release exports never create it.

## Tests

`tests/unit/test_music.gd` covers the manifest, all 17 resources, the playback rules and
the game wiring. `tests/smoke/music_smoke.gd` plays through the slice with audio on and
records the mixed output:

```sh
xvfb-run godot --path . -s res://tests/smoke/music_smoke.gd -- /tmp/music_smoke
```

## Section loops and bar jumps (Gantry Plaza)

`MusicManager.set_section_loop(from, to)` loops rendered bars of the playing cue until cleared;
`jump_to_bar(bar)` jumps at the next bar line. The Volkov HUD uses them because the V3 renders don't
include the holds the score notes describe: I loops bars 5-12 and leaves through 13-16 into II, III
loops 17-24 and plays its cadence from bar 25 on victory. See docs/GANTRY.md.
