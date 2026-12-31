# The Lamb Chop records

Three original records, each sampled by us: **Imported Goods**, **Market Price** and
**White Label** ("From the Lamb Chop" was the challenge's working name). James approved
all three on 2026-12-30. The standard they set is [docs/production/music.md](../../../docs/production/music.md).

| | A | B | C |
|---|---|---|---|
| Title | Imported Goods | Market Price | White Label |
| Assigned to | DiStefano family business | Darius's electronics shop, Jamaica | Hot Off the Burner reward CD |
| Beat | 86 BPM, A minor | 94 BPM, D Dorian | 89 BPM, G minor |
| Source record (fictional) | La stanza del notaio: 1970s Italian crime-film cue, 96 BPM 4/4 | Weights and Measures: jazz-funk side, 108 BPM 4/4 | Walc dla dozorcy: minor-key waltz, 126 BPM 3/4 |
| Chop repitch | -3 semitones | -2 semitones | -3 semitones |
| Game file | `assets/music/lamb_chop/imported_goods.ogg` | `.../market_price.ogg` | `.../white_label.ogg` |

The record titles and backstories are creative direction, not narrative canon.

## Where everything is

The archive is on James's Mac, not in Git: `~/Documents/ChatGPT/Thicker Than Blood/Lamb Chop Challenge/`.
`archive.sha256` here lists every file in it with its checksum.

| Deliverable | Archive | Git |
|---|---|---|
| Approved masters (48 kHz 24-bit WAV, 320k MP3): the sonic reference | `demos/` | no |
| Source-record bounces, and the reduced-drum copies the chops were cut from (32-bit float) | `sources/` | no |
| Stems | `stems/` | no |
| Source-record Logic projects (editable MIDI) | `A|B|C-Source-Record.logicx` | no |
| Beat Logic projects | `A|B|C-Beat.logicx` | no |
| The sessions as they were at approval | `approval-originals/` (source records) | no |
| MIDI, chop maps | `midi/`, `notes/` | `midi/`, `notes/` |
| Scripts | `tools/` | this folder |
| Game-ready Ogg Vorbis | `game/` | `assets/music/lamb_chop/` |

## Editable arrangement and mastered playback are different things

- The **source-record projects** hold the performances as live MIDI. Their bounced audio
  tracks were removed (2026-12-30) so nothing plays twice. The bounces the scripts read are
  still inside each project's `Media/Audio Files`.
- The **beat projects** hold the live MIDI bass (`Simple Foundation`) and the chop, kick,
  snare and percussion stems inside a "Music" stack. Playing one in Logic is **not** the
  master: the mix below happens outside Logic, and the individual chops are not Logic regions.
- The **mastered sound** is what `engine.py` renders, and what is in `demos/`.

## Rebuild

Needs the archive, the Logic Pro Library drum one-shots (Electronic Drums: Mixed Boom Bap
and Dusty Fingers) and Python 3.13.

```sh
python3 -m venv venv && ./venv/bin/pip install -r requirements.txt
TTB_LAMB_OUT=/tmp/lamb ./venv/bin/python engine.py           # all three, always in this order
./venv/bin/python game_assets.py "<archive folder>" /tmp/lamb/game
```

Checked 2026-12-30: this reproduces the three masters, the three source records and all
fifteen stems sample for sample. All three must render in one run, because they share one
seeded generator. `compose.py <folder>` rewrites the source-record MIDI and
`beats.bass_midi()` the bass MIDI; both match the archive byte for byte. Without
`TTB_LAMB_OUT`, `engine.py` writes over the archive's `demos/`, `sources/` and `stems/`.

## Processing done outside Logic

Logic played the instruments and bounced one stem per part. Everything after that is
`engine.py`:

- **Source record:** level and pan per stem, saturation and band-limiting on drums and
  some leads, generated room reverb, wow and flutter, tape-style filtering and saturation.
- **Chops:** cut from a copy with the record's drums 15 dB down, repitched, swung, about
  26 kHz / 12-bit, filtered per section, with tape stops, reverses and one scratch figure.
- **Drums:** programmed in the script from library one-shots, with seeded timing and velocity.
- **Mix:** bass EQ, saturation and ducking; added vinyl noise; glue compression; mono below
  140 Hz; fade on the run out; loudness to about -15 LUFS with a true-peak limiter.

## Loops

`game_assets.py` cuts from the approved masters and re-mixes nothing. A and B loop from
sample zero, like every cue in the game: the needle intro through the last bar before the
run out (28 and 30 bars), with a 10 ms fade at the very end. The intro therefore comes round
on each pass. The run out and its fade are not in the game file. C is the whole record,
intro and ending, and does not loop.

## Provenance

All three compositions and every part were written new for this, as MIDI. They are played
by sampled instruments from the Logic Pro library, not by human performers. No commercial
recordings, no Apple Loops, no vocals, nothing reused from the game's soundtrack. Library
samples are never committed.

Source-record instruments: A: Studio Violins, Violas and Cellos, Vintage Upright,
Simple Foundation (bass), SoCal (drums), Vibraphone, Mellotron Flute, Sugar Hill (horns).
B: Classic Rock Organ, Simple Foundation, SoCal, Phasing Guitar Plucks, 70s Funk Clav,
Sugar Hill. C: Vintage Upright, Roots Upright, SoCal, Mellotron Choir, Vibraphone,
Studio Baritone Sax.

## Honest limits

- Nobody but James has heard these. Claude judged balance from meters and spectrograms.
- The "records" are sampled instruments playing written parts, which may show.
- The loop seams and the in-game level against dialogue and effects are unheard in the game.
