# The prologue: "Before Eleven" (1990)

New Game now starts here. Seven beats play from the Morales kitchen to the
2002 DiStefano kitchen, then the back door opens onto the existing 150th
Street walkaround. All lines come from James's script, verbatim, in
`data/dialogue/prologue_*.txt` (one file per beat, `Speaker (mood): line`
so the portrait matches the acting cue). Nothing about the caller or the
favor is added anywhere.

## Where things are

| Beat | Scene | Director |
|---|---|---|
| 1 The garage | `morales_house.tscn` (Morales kitchen, garage through the door) | `morales_house.gd` |
| 2 One flight | `street_1990.tscn` (blockout), `lou_landing.tscn` | `street_1990.gd`, `lou_landing.gd` |
| 3 Three fifty-eight | `street_1990.tscn`, `bakery.tscn` | `street_1990.gd`, `bakery.gd` |
| 4 The kitchen phone | `malba_house.tscn` (stage `evening`) | `malba_house.gd` |
| 5 Left channel | `alex_room.tscn` | `alex_room.gd` |
| 6 The ride | `malba_house.tscn` (`morning`), `sergio_room.tscn`, street (`bakery_stop`), bakery (`pickup`), Malba (`bag`), Alex's room (`bag`) | as above |
| 7 Twelve years later | `malba_house.tscn` (stage `2002`) | `malba_house.gd` |

- Scenes are generated: edit `tools/build_prologue.gd`, then run
  `godot --headless --path . --import` and
  `godot --headless --path . -s res://tools/build_prologue.gd`. Coordinates
  follow `assets/environment/prologue/README.md`.
- Every director extends `PrologueScene` (`src/levels/prologue/prologue_scene.gd`).
- Story state is `pro_*` flags; `GameState.reset()` (New Game) clears all of
  them. `pro_stage` says which beat a reused room plays. The hand truck's
  place and cargo persist across scenes in `pro_cart_at` / `pro_cart_cargo`.
- Choices recorded: `pro_ride_come_up` / `pro_ride_wait`,
  `pro_good_tape_taken`, `pro_kitchen_choice` (`stay` / `follow`),
  `pro_complete`.
- Debug builds add two title options: **DEV: 2002 STREET** (straight to the
  walkaround) and **DEV: 2002 KITCHEN** (beat 7).

## Tests

- `tests/unit/test_prologue.gd`: both full routes through real input (come
  up / take the tape / stay at the sink; wait in the car / socks first /
  leave the tape / follow Alex, other tapes, skip optional lines), held
  interact never skips a line or picks a choice, the landing from three
  approaches, New Game clears every choice, both kitchens share one camera,
  no shops / money / combat / items in 1990. The route driver is
  `tests/support/prologue_walkthrough.gd`.
- Run just these: `godot --headless --path . -s res://tests/run_tests.gd -- test_prologue`
  (a second argument filters test names).
- Rendered playthrough with screenshots and transcript:
  `xvfb-run godot --path . -s res://tests/smoke/prologue_smoke.gd -- <dir> [wait]`.

## Temporary staging (my choices, for James to review)

- **Stand-in sprites.** Teen Sergio and Alex, Dad, Mom, Ettore, Lou, the
  baker and the seller are the placeholder walker recoloured
  (`tools/make_prologue_cast.gd`), 32x48. Adult Alex in 2002 uses his real
  48x64 frames. No adult portraits or the suit in 1990.
- **Props are labelled blocks** (board, shoes, keys, phone, tapes, bag,
  plates, towel, laundry, hand truck states). Carried things show as a
  small label over Sergio's head.
- **1990 street** has no art: a labelled blockout (Lou's stoop, the seller's
  stoop with the stereo and a "3:58" clock, the bakery front, Ettore's car).
- **Backgrounds** are James's 1182x665 halves scaled to 640x360 with linear
  filtering, so they read softer than the pixel-art street.
- **Lou's landing**: the "Hold it." trigger covers the whole landing in
  front of the door; if the player somehow reaches the next flight first,
  Alex calls it there. Movement stays stopped until the stick is let go,
  then Alex frees his fingers and changes grip. No timer, no failure.
- **Left channel**: the left channel is a real effect on the Music bus (pan
  hard right, -14 dB) until both the wire and the volume are fixed; the
  music stops outright when Alex turns it down, and the bus effects are
  removed when the room is left.
- **The phone cord** runs across the DiStefano kitchen at x 152 (Ettore
  steps over it). In the "stay" ending Alex crosses the kitchen over it to
  the next room, which is the right edge of the screen.
- **Restaurant stays offscreen**: the story never shows it.
- **Chapter card** ("Chapter One / The Good Plates") is the narration from
  the script, read from `prologue_7_twelve_years.txt` and shown as a centred title card over black; then the kitchen fades back in and the back door opens onto 2002.
- **Sound effects** (horn, click, bump, dial tone, keys, rattle, zip, ring)
  are synthesized placeholders (`src/audio/placeholder_sfx.gd`).
- **Music**: 150th Street on meeting Alex, fades when getting in the car;
  the two tapes play Cash Only and Sutphin; Under My Roof at the dresser in
  the return home. Cue keys are in `prologue_scene.gd` and the directors.

## Missing art

Sizes are native pixels at 640x360. Characters anchor bottom centre (feet),
offset (0, -32) as in ADR 0004.

| What | Size | Facings | Animations / states | Notes |
|---|---|---|---|---|
| Sergio, 16 (1990) | 48x64 | 8 | idle, walk; push hand truck; carry (bag, board end, plates); sit on bed edge; reach up (shelf, drawer) | Same frame names as `assets/characters/sergio` |
| Alex, 16 (1990) | 48x64 | 8 | idle, walk; walk backward carrying; hold wire; sit on bed; carry laundry; open drawer | |
| Dad (1990) | 48x64 | 8 | idle, walk; carry board end; phone at dinner (offscreen voice ok) | |
| Mom (1990) | 48x64 | S, SW, W | idle, phone (offscreen voice ok) | |
| Ettore (1990) | 48x64 | 8 | idle, walk; seated on bed left edge; carry bag; lift cart with baker; take keys from hook | |
| Ettore (2002) | 48x64 | 8 | idle, walk; at sink with towel; hold plates | |
| Lou | 48x64 | S, E, W | idle, walk | |
| Baker | 48x64 | S, W | idle at register; walk; lift cart | |
| Stereo seller | 48x64 | S | idle on stoop | |
| Hand truck | 32x48 | 4 (N/E/S/W) | empty, with refrigerator, with stereo | Anchor at the wheels |
| Board | 150x12 | side | on floor, on chairs | |
| Shoes, keys + hook, wall phone + receiver, cord | small | front | keys on hook / gone; receiver up / down | Phone and hook share (145, 220) |
| Tapes | 12x8 | front | crate of tapes, "ALEX / SIDE A", "DO NOT TAPE OVER / SIDE B", the good tape | |
| Speakers / stereo | 36x22 | front | on stoop, on cart, in back seat | |
| Duffel bag | 36x18 | front | on floor, carried | Plus empty shelf patch in Sergio's room |
| Empty desk patch | match tape area | front | | Sergio's room, when the tape is taken |
| Laundry bundle | 20x10 | front | on bed, in Alex's lap | |
| Plates, towel | 24x8 | front | stack, two dried | 2002 kitchen |
| Empty top drawer | per README (449, 141) | front | | Alex's room, return home |
| Ettore's car | ~140x40 | side | parked, with speakers in back | Street and through Sergio's window |
| 1990 150th Street | tileset like the 2002 street | | | Lou's stoop, seller's stoop, bakery front, clock reading 3:58 |
| Window dimming (evening) | 640x360 overlay | | | Currently a flat dark overlay |
| Wear around the 2002 hooks | patch | | | Currently a flat overlay |
| Sound effects | | | horn, door/phone click, receiver bump, dial tone, keys, cart rattle on stairs, zip, phone ring | |
| Backgrounds at native 640x360 | 640x360 | | | Optional: the current 1182x665 halves are scaled down |
