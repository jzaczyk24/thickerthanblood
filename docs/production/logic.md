# Logic Pro: the soundtrack

James composes and arranges. Nothing here changes a note: these are the rules for keeping
his work findable and unaltered. How the game plays music is in [`../MUSIC.md`](../MUSIC.md).

## What lives where

| What | Where | In Git |
|---|---|---|
| Logic projects | `assets/music/v3/Logic/`: `Queens-Score` (13 cues, see `Session-guide.txt`) and one `<Name>-Studio` each for cues 02, 06, 08, 17 | yes (small: they hold no audio) |
| In-game renders | `assets/music/v3/OGG/<NN>-<Title>.ogg` | yes |
| Cue MIDI | `assets/music/v3/MIDI/<NN>-<Title>.mid` | yes |
| Listening copies | `assets/music/v3/listening/` | yes |
| Cue list: id, title, scene, tempo, bars, loop, length | `assets/music/v3/cues.json` (authoritative) | yes |
| Logic project per cue, reserved recordings, approved hashes | `source/audio/register.json` | yes |
| WAV masters and stems | James's machine or private storage | no |

## Cue identifiers

A cue is its number (`01` to `17`) and its key, the OGG name without the number in lower
case with underscores (`150th_street`). Code and data use the key. A number is never reused,
and a new cue takes the next one. The scene each cue belongs to is `scene` in `cues.json`;
the game roles and encounter use are in `MUSIC.md`.

## Ettore's theme: two arrangements, both kept

| Arrangement | File | Use |
|---|---|---|
| Full ensemble | cue 06, `OGG/06-Under-My-Roof.ogg`; project `Logic/Ettore-Studio.logicx.zip` | The DiStefano residence |
| Solo vintage upright | `Logic/Ettore-Vintage-Upright-Solo.mp3` | **Reserved for Ettore's death scene** |

The solo is not in the cue list, so nothing can play it by accident, and validation fails if
any file under `src/` or `data/` names it. When the death scene is built, add that file to
its `used_by` list in the register. The solo exists only as an MP3: a 24-bit WAV bounce
should be kept with the other masters.

## Naming

- Project: `<Name>-Studio.logicx`, zipped with its folder, one per cue, or a shared score with a
  session guide listing each cue's start bar, length and tempo (`Queens-Score`).
- Alternate arrangement: `<Name>-<Instrumentation>-<Variant>`, such as
  `Ettore-Vintage-Upright-Solo`.
- Master: `<NN>-<Title>[-<variant>]-master.wav`, 48 kHz, 24-bit.
- Stem: `<NN>-<Title>-stem-<instrument>.wav`, same start and length as the master.

## Libraries a project needs

The projects use Apple's Logic Pro sound library, referenced by path and not embedded
(pianos, strings, horns, bass, guitar and Drum Kit Designer among them). Open them with Logic
Pro 13.0.1 (the version they were saved from) or later, with that library downloaded. The
listening album's earlier arrangements were rendered with Salamander Grand Piano (CC BY 3.0,
keep the credit) and GeneralUser GS; see `assets/music/v3/README.md`. Apple allows its
content in your own music but not redistribution of the loops or samples themselves
([Apple](https://support.apple.com/en-uz/101908)), so never commit the library, a project's
`Media` folder or `.exs`/`.caf` files.

## Export a studio mix

Manual, on the Mac: Logic can't be driven from the command line, so CI cannot rebuild a mix.

1. Unzip the project outside the repository and open it.
2. Bounce (File > Bounce) 48 kHz stereo from bar 1 to the first bar after the loop, audio
   tail off. Tail on for one-shots.
3. Apply the finishing pass (EQ, dynamics, stereo placement, level matching, edge fades;
   done outside Logic) and encode to OGG Vorbis under the same file name.
4. Update `frames`, `rate`, `bars` and `bpm` in `cues.json` if they changed.
5. After James approves it: `tools/ttb.sh audio validate --pin`.

Loops start at sample zero and are as long as the file, so the bounce range is the loop
point. Section loops inside a cue (Gantry Plaza) are bar numbers in code; see `MUSIC.md`.

## Validation

`tools/ttb.sh audio validate` (part of `check`, runs anywhere with Python 3) confirms that
every cue has its render and MIDI (`midi`, or `archived_midi` for an audio-first recording), each render is exactly the length and rate the manifest
says, each studio project's tempo and sample rate match its cue, no project carries audio,
the reserved solo is unused, and no approved file has changed since it was pinned.

It can't judge how anything sounds, or whether a loop seam clicks: listen with the F4 panel.

## Not doing

No FMOD or other audio middleware. No Git LFS for music: the renders and projects are
small, and masters stay out of Git.
