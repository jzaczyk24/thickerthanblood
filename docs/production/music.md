# Music production: the fictional source record

James's standard for sample-driven music (2026-12-30): hip-hop, trip-hop, boom bap, soul and
related soundtrack material. We compose an original record, then sample it ourselves.
The graphics are 16-bit. The soundtrack isn't.

How the game plays music is in [../MUSIC.md](../MUSIC.md); files and identifiers are in
[logic.md](logic.md). The first three records, with their scripts and provenance, are in
[source/music/lamb_chop](../../source/music/lamb_chop/README.md).

## Stage 1: Creative direction

Establish the location or narrative purpose, emotional character, musical era, rhythmic
identity, instrumentation and relationship to existing approved music.

## Stage 2: Compose the fictional source record

An original record that could plausibly have existed before the fictional producer found
it. Give it an internal title, a genre and approximate recording era, its own tempo and
key, distinctive instrumentation, harmonic movement and phrasing, humanized performances
and a recognizable production aesthetic. It must work independently as music.

Prefer professional Logic instruments and convincing performances, with appropriate
articulation, dynamics, room sound, timing variation and period-informed processing.
Render the source record before sampling.

## Stage 3: Sample production

Treat the bounce as discovered vinyl: phrase selection, chopping and retriggering,
repitching, reordering, reversing, filtering, resampling, saturation, dynamics, rhythmic
displacement, isolating instruments. The result should have an identity of its own. The
record's tempo, meter and key need not match the beat: White Label turns a 3/4 waltz into
an 89 BPM hip-hop record.

## Stage 4: Build the finished record

Compose drums, percussion and bass around the sample. Prioritize groove, swing, weight,
texture, instrumental character, negative space, memorable production and intentional
arrangement changes. Avoid chiptune aesthetics, General MIDI presentation, mechanical
sequencing, busy melodic leads, generic retro-game instrumentation, unnecessary
orchestral layering, and treating pixel art as a reason for retro audio.

## Stage 5: Mixing and mastering

- Match the established soundtrack's production quality and compare against approved references.
- Preserve transients and dynamic range.
- Verify stereo and mono compatibility and low-frequency translation.
- Validate loop boundaries where there are loops.
- Evaluate dialogue interaction in the actual game mix.
- Keep enough headroom for simultaneous sound effects.

## Stage 6: Creative review

For substantial new assignments, present distinct concepts when asked, or when the
direction is genuinely open: a level-matched listening reel, mastered demos, the source
recordings, production notes, recommended placement and an honest account of technical
limitations. **James is the final listening and creative approval authority.** A meter
reading or spectrogram is never reported as having listened to the music.

## Deliverables for each track

Archival 48 kHz stereo 24-bit WAV master; high-quality MP3; Godot Ogg Vorbis; the source
record bounce; editable Logic projects for the record and the beat; stems; MIDI; chop map;
reproducible production and mastering scripts; provenance. Document any processing done
outside Logic. MIDI instruments and their bounces must not both play in a session, and
projects keep their audio inside the package.

Loops must be built as loops. Turning on loop mode over a file that fades out or ends in
silence is not enough.

WAVs, stems and Logic packages that hold audio stay out of Git, in James's archive, listed
with checksums in the repository. Git holds the game files, MIDI, scripts and notes.

## Originality and provenance

Every source record is an original composition: no commercial recordings, no unlicensed
samples, no copied melodies, no invented claim that a recording really existed. Document
instrument libraries, and keep sampled instruments distinct from recorded human players.
Record titles and backstories are creative direction, not narrative canon.

## Scope

This is a production method, not a house sound. Intimate piano pieces, orchestral scoring,
drum and bass, combat music, environmental sound, narrative exceptions and Marlowe's own
identity keep their freedom. Don't replace approved music, and don't compromise a piece to
satisfy a process.

## Approved assignments

Approved by James on 2026-12-30. No recomposition without his approval: arrangements,
instrumentation, tempos, sample selections and production character are fixed.

| Cue | Title | Assignment | State |
|---|---|---|---|
| 28 `imported_goods` | Imported Goods, 86 BPM, A minor | DiStefano family business | In the DiStefano Construction office, Long Island City |
| 29 `market_price` | Market Price, 94 BPM, D Dorian | Darius's electronics shop, Jamaica | In the Jamaica storefront |
| 30 `white_label` | White Label, 89 BPM, G minor | Hot Off the Burner reward CD | **Reserved**: in the files, not loaded |

**Imported Goods** is luxurious, calculated, sophisticated and slightly threatening: for
business-facing environments and narrative sequences about the family's commercial
operations. It does not replace Ettore's theme, Malba's domestic music, approved emotional
or narrative cues, or combat music.

**Market Price** is Darius in his natural habitat. Interior only: the neighborhood keeps
its music outside, and it does not extend to his LIC warehouse.

**White Label** is exclusive. It is earned by completing Hot Off the Burner and receiving
the Handwritten Mix CD, then plays on the car stereo, replayable as the stereo does. Never
by default, in ordinary shops or on the overworld; no celebrity reveal and no real artist
in player-facing text; the item name and flavor text are the story bible's. Neither the
substory nor a car stereo exists yet. To unlock it, load
`assets/music/lamb_chop/reserved.json` into the manifest when the stereo plays it.

### Placements still for James

- Which other scenes count as DiStefano business: the LIC warehouse (it has a relocation
  board), future boardroom or deal scenes. Only the office has the cue now.
- Market Price plays in the storefront from the first visit, while Paid in Full still shows
  it as a vacant space. It could instead wait for the shop to open.
