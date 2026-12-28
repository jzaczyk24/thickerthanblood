# Whitestone 09: systems and staging

James's Steam Controller playtest pass, stacked on #86. Scale, Full Court Press and Darius are
unchanged.

## Controls

| Action | Controller | Keyboard | Change it in |
|---|---|---|---|
| Run (hold, or toggle) | right shoulder (R1) | Shift | Pause, then Controls |

Rebinding refuses buttons that already move, confirm, cancel, open a menu or the map.

## Timings (headless, simulated input)

150th Street west sidewalk, 12th Road to 14th Avenue, 1408 px.

| | Walk | Run |
|---|---|---|
| Time | 8.8 s | 5.5 s |
| Diagonal speed | 160 px/s | 256 px/s |

Analog and digital input gave identical results. Alex trails 36 to 50 px at both speeds.

## Jimmy's

James's correction and street photo: one building, split by a wall. The corner half at 14th Ave
is a carpet store and Jimmy's is the other half, toward the middle of the block. The painted door
is already in Jimmy's half, so the entrance, exit, collision, map marker, travel stop and the man
outside did not move. A placeholder carpet front covers the corner face; James's art file is
unchanged, and a painted two-shop version is requested in `docs/ART_REQUEST.md`.

## Battle to results

A recording of the street fight ending in the results screen, with sound, is in the project files
as `whitestone-09/battle_to_results.mp4`. It was staged: the opponent started on 1 HP and the
button presses were scripted.

## Tests

Full suite: 1243 passed, 0 failed. Two older tests logged script errors while passing because the
car is no longer in the scene files; both now build it first and were re-run clean, along with
the street and art tests after the Jimmy's split. `tools/ttb.sh validate` passes.

## Audio

The approved music from #86 is merged in: `groceries` for the first Malba evening,
`under_my_roof` for the return with the bag, and `malba_sunday` for 2002, including resume.

## Not tested

A physical Steam Controller, and how anything feels in the hand. All input above was simulated.
