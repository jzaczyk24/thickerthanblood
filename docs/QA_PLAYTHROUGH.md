# QA playthrough (polish pass, 2026-12-20)

What was checked by playing, what was checked by tests, and what was not
checked at all. Re-run it any time; nothing here needs James.

## How to run it

| What | Command |
|---|---|
| Whole route, rendered, real time (~10 min) | `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . -s res://tests/smoke/qa_playthrough.gd -- <dir>` |
| Freddy's and the first fight only | same, `-- <dir> slice` |
| Prologue on foot, unit test (~5 min) | `godot --headless --path . -s res://tests/run_tests.gd -- test_prologue_walked` |
| Acceptance route from the drive over, on foot, unit test | `godot --headless --fixed-fps 60 --path . -s res://tests/run_tests.gd -- route_walked` |
| Interact prompt screenshots | `xvfb-run ... -s res://tests/smoke/prompt_smoke.gd -- <dir>` |
| Gantry Plaza screenshots | `xvfb-run ... -s res://tests/smoke/gantry_smoke.gd -- <dir>` |
| Combat numbers (docs/COMBAT_EVALUATION.md) | `godot --headless --path . -s res://tests/smoke/combat_eval.gd -- <dir>` |

`qa_playthrough` writes `report.txt` (timeline, walk misses, failures, the
full dialogue transcript) and one PNG per beat.

**How it plays.** `tests/support/walker.gd` plans a route on an 8 px grid
around walls, furniture, doors, story zones and encounter triggers, then
holds the move actions along it, frame by frame, the way a player holds a
d-pad. It faces with a one-frame tap and presses `interact`, `ui_accept`,
`ui_up/down` like a player. Nothing is teleported in the walked run: if an
approach can't be made on foot it is logged as a walk miss. Dialogue choices
are picked by menu presses.

## Playtest 02 route (2026-12-22)

`qa_playthrough` now carries on after the first fight (`tests/support/route_walkthrough.gd`):
12th Avenue and Mrs. Russo, back by 149th Street, the deli, barber and electronics shop, Pinche
Gato to the lunch (with its fight), the bodega, clothing shop, the Morales apartment, save and
Continue. All on foot with simulated input; 0 walk misses, 0 failures, nothing placed.
Not covered: a physical gamepad, a person finding the way unaided.

## Verified by playing (2026-12-20, real time, 0 failures)

New Game from the title, then on foot through:

1. Kitchen: board on the chairs, Dad's boxing lesson (first right sails
   past, the retry lands), coffee, out the front door only after the errand
   is given.
2. Street: Alex outside, street hockey, CAR!, carrying the goal to the curb,
   the sticks back, Lou and the fridge on the sidewalk, the hand truck down
   the stairs.
3. Stereo seller's stoop, Ettore pulls up, cart at the window.
4. Evening kitchen, Alex's room (wire, left channel, tape), Ettore in the
   doorway.
5. Morning: Sergio's room, packing, the car still parked, the hand truck,
   the top drawer.
6. Back door, mirror, phone, chapter card, out onto 150th St in 2002.
7. 150th St: into Freddy's, counter guy, buy a slice ($20.00 to $18.50), out,
   into the street fight, win (11 turns, 7 commands), eat the slice under
   half HP from the item command.

8,232 px walked, 0 walk misses, 0 failures, 290 s. Screenshots of every beat:
`builds/2026-12-20-polish/screens/playthrough/`.

Also verified by playing: the interact prompt appears only when Sergio is in
range and facing the target, disappears when he turns away, shows `E` on
keyboard and the pad's face button after a pad press, and never covers
Sergio (`screens/prompts/`).

## Verified by automated tests

- `test_prologue_walked`: the whole prologue on foot (as above, headless);
  the kitchen front door waits for the errand; every street door's in-and-out
  changes no story flags.
- `test_interact_prompt` (12): prompt shown only when targeted, hidden under
  dialogue, menus, locks and disabled targets, verbs (Check, Talk, Push),
  glyphs per device, never over Sergio's body, clamped to the screen.
- `test_prologue_deep_cuts`: no prop caption visible in the kitchen.
- `test_150th_street`: F3 overlay and debug labels start hidden.
- `test_gantry_art` (7): Volkov's three sheets, phase swaps, backdrop,
  Sergio's calm levels.
- Existing coverage kept: point-blank interaction (PR 42), title menu
  (PR 43), the prologue route variants, deep cuts, Gantry, Volkov's mind.

Earlier QA fixes confirmed present on main: InteractProbe `hit_from_inside`
plus the in-front-wins guard (PR 42), the title menu row layout (PR 43).

## Not verified

- A real gamepad. Pad bindings exist for every action and the prompt reads
  the pad glyph from simulated joypad events; no physical controller was
  used.
- The prologue's other branches by playing (ride: ask, skipping the lesson,
  missing the hockey goal, other crate picks). They have their own unit
  tests from earlier passes, but were not walked on foot this pass.
- 2002 Whitestone beyond 150th St (14th Ave maps, side stories, challenges):
  not replayed this pass.
- Gantry Plaza by a person: only the bot and screenshots.
- The macOS build on a Mac: exported here, not launched.
- Save, quit and resume.

## Noticed, not fixed (outside this pass)

- Freddy's interior, the counter guy and the street enemy are placeholders.
- The coffee pot, Gloria plate and JHS 194 shirt are now uncaptioned
  coloured blocks; they aren't interactive (giving them lines would mean
  writing dialogue).
- The camera drifts for a moment on a fresh 150th St load.
- The combat party row clips long names (see COMBAT_EVALUATION.md).
