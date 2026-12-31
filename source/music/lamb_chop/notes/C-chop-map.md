# C: White Label — chop map

89 BPM, sample repitched -3 semitones from a 126 BPM record (3 beats per source bar).
Each chop is `source bar.beat > place in new bar (length in beats)`. Bars are numbered from 1.

## Form

- bars 1–2: needle (pattern `intro`)
- bars 3–6: hook (pattern `hook`)
- bars 7–14: verse 1 (pattern `loop`)
- bars 15–18: hook (pattern `hook`)
- bars 19–22: stairwell (pattern `break`)
- bars 23–26: verse 2 (pattern `loop`)
- bars 27–30: hook (pattern `hook`)
- bars 31–32: lock up (pattern `end`)

## Pattern `hook`

- bar 1: 9.1 > 1 (2.5); 10.3 > 3.5 (1.5)
- bar 2: 11.1 > 1 (2); 11.2 > 3 (0.5); 12.3 > 3.5 (1.5)
- bar 3: 13.1 > 1 (2.5); 14.3 > 3.5 (1.5)
- bar 4: 15.1 > 1 (1.5); 15.2 > 2.5 (1); 16.1 > 3.5 (0.75); 16.1 > 4.25 (0.75) stop

## Pattern `loop`

- bar 1: 1.1 > 1 (2.5); 1.2 > 3.5 (1.5)
- bar 2: 3.1 > 1 (2); 3.1.67 > 3 (0.5); 3.2 > 3.5 (1.5)
- bar 3: 5.1 > 1 (2.5); 5.2 > 3.5 (1.5)
- bar 4: 8.1 > 1 (2); 8.1 > 3 (1); 8.3 > 4 (1)

## Pattern `break`

- bar 1: 21.1 > 1 (4)
- bar 2: 22.1 > 1 (4)
- bar 3: 23.1 > 1 (2.5); 23.3 > 3.5 (1.5)
- bar 4: 24.1 > 1 (2); 24.1 > 3 (1); 24.1 > 4 (1) rev

## Pattern `intro`

- bar 1: 9.1 > 1 (4)
- bar 2: 11.1 > 1 (4)

## Pattern `end`

- bar 1: 9.1 > 1 (1.5); 9.1 > 2.5 (0.5); 9.1 > 3 (0.5); 10.3 > 3.5 (1.5) stop
- bar 2: 25.1 > 1 (4)
