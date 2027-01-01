# Instruments and stem export (Logic Pro)

One Logic project per concept (`A-Refinement`, `B-Reinterpretation`, `C-Clean-Slate`), 48 kHz,
at the MIDI file's tempo and meter, with `midi/<A|B|C>.mid` imported at bar 1. Each MIDI
track keeps its name and gets one real Logic Library instrument (never a General MIDI sound).

| Track | Instrument |
|---|---|
| `piano_melody`, `piano_left` | Vintage Upright |
| `flugelhorn` | Studio Horns: Flugelhorn, legato, expressive |
| `french_horn` | Studio French Horn |
| `solo_cello` | Studio Cello (solo, not the section) |
| `violins`, `violins_low`, `violas`, `cellos` | Studio Strings sections, legato, slow-ish attack |
| `upright_bass` | Upright bass (Roots Upright or Upright Jazz Bass) |
| `drums` | Drum Kit Designer, SoCal: warm, dry, not a stadium kit |
| `brushes` | Drum Kit Designer brush kit (GM notes: 36 kick, 38 snare, 42 hat, 49 crash) |
| `vibraphone` | Vibraphone |
| `nylon_guitar_melody`, `nylon_guitar` | Classical (nylon) guitar |
| `rhodes`, `src_rhodes` | Vintage Electric Piano, Rhodes (Mark I) |
| `src_vibes_lead` | Vibraphone |
| `src_flute` | Studio Flute |
| `src_horns` | Studio Horns section (trumpet, sax, trombone) |
| `src_strings` | Studio Strings ensemble |
| `src_guitar` | Clean electric guitar, muted |
| `src_bass` | Fingerstyle electric bass |
| `src_drums` | Drum Kit Designer vintage kit |
| `beat_drums` | Drum Machine Designer boom bap kit (Mixed Boom Bap or Dusty Fingers); check 36/38/42 land on kick, snare, closed hat |
| `beat_bass` | Simple Foundation or a round upright |

Check that every note is inside its instrument's range and sounds (drum maps and solo
patches are the usual silent ones). Turn off reverb and delay sends: `mix.py` adds one
shared room. Save each project with its audio inside the package.

Export: File > Export > All Tracks as Audio Files, 48 kHz 24-bit WAV, no normalisation,
from bar 1 beat 1, with the tail. Name each file exactly `<track>.wav` under
`<stems>/<A|B|C>/`.

## Mix

```sh
python3 -m venv venv && ./venv/bin/pip install -r ../lamb_chop/requirements.txt
./venv/bin/python mix.py <stems> <out> --reference <Before Eleven as 48 kHz WAV>
```

## As rendered (2027-01-01, James's Mac)

Several instruments above are not installed on that Mac, and nothing was downloaded.

| Track | Used instead |
|---|---|
| `piano_melody`, `piano_left` | Vintage Upright |
| `flugelhorn` | Studio Trumpet 1 |
| `french_horn` | Studio Trombone 1 |
| `solo_cello` | Studio Cellos (section, not solo) |
| `violins_low` | Studio Violas: its F#3 is below the violin range and was silent on Studio Violins |
| `src_horns` | Hell's Kitchen |
| `src_flute` | Mellotron Flute |
| `src_guitar` | Muted Clav |
| `brushes` | SoCal, played with sticks (no brush kit) |

Logic notes: a Bounce in Place of each track (`<track>_bip`, Overload Protection Only) stood in
for Export All Tracks. A MIDI import can leave one track as External MIDI: move its region to a
software instrument track. The source tracks are muted in the saved projects.
