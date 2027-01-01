# Title theme alternatives

James asked (2026-12-31) for three alternatives to the title theme, cue 17 Before Eleven
(Audio First B). James approved concept A, version 5, as the title theme (2027-01-01); see
[Version 5 in the game](#version-5-in-the-game). B and C are not in the game. No other music changes. Ettore's solo piano is not used or quoted.

## What the current theme does

B minor, 76 BPM. One eight-bar melody over Bm G D A, Em Bm G F#, played three times: piano
alone, then with the beat, then again. Its best idea is the opening sigh, F#-C#-D. The tune
is the same each time, has no second half and never arrives anywhere, so the drum entrance
is the only event.

## A: Refinement (34 bars, 76 BPM, B minor)

Same key, tempo, piano opening and sigh. The eight bars are rewritten to climb (the sigh
comes back a step higher, at G5), and a new eight-bar bridge for flugelhorn opens into
D major, the first time the theme lets itself be warm. The last statement brings cello and
strings in under the piano, then everyone drops out and the sigh is heard once, unresolved.

## B: Reinterpretation (40 bars, 88 BPM, D major)

The tune becomes a 1970s soul record, and the title screen plays it off the $50 stereo:
first through one speaker, the right one, because the left is dead. The left cuts in, then
the record is chopped into a boom bap beat, and it ends back in one speaker. The warmth is
in the record, the hardness is in the flip.

## C: Clean Slate (52 bars, 92 BPM, waltz, D major)

A new melody built on the drill from *His Father's Hands*: two taps with the left, one with
the right. Two short notes, then a reach upward, and the reach goes higher each time. A
borrowed G minor chord under the answering phrase is the grief. One guitar, then flugelhorn,
then a cello middle strain, then strings. At the end the two taps come and the reach does
not; the loop's first bar supplies it.

**Why it can come back in Thicker Than Blood.** It is already in three, like the third
movement, *His Father's Son*, and it turns to D minor with no change of shape. On the title
screen the reach is just a pretty leap. After Gantry it is his father's hand.

## Files

`compose.py` writes `midi/`. [PATCHES.md](PATCHES.md) is the Logic and stem route, `mix.py`
makes the masters, stems and reel. Audio stays out of Git.

## Version 5 in the game

Cue 31, Before Eleven (Refinement), `assets/music/title/before_eleven_refinement.ogg`: the loop
master of A version 5, Ogg Vorbis quality 6, 5,153,684 frames (34 bars at 76 BPM) from sample
zero, -16.8 LUFS. Cue 17 stays in the game's files and soundtrack list.

- Composition: `compose.py` (`concept_a4`, then `regroove`), `midi/A5.mid`. Mix: `mix.py`.
- Instruments: Logic Pro stock Library, no recorded players and no third-party samples;
  see PATCHES.md, plus Mixed Boom Bap and Simple Foundation for the beat.
- WAV masters, stems and the Logic package stay out of Git in James's archive
  (`ChatGPT/Thicker Than Blood/Title Theme Alternatives`); checksums in `ARCHIVE-v5.sha256`.
