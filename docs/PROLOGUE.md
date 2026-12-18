# The prologue: "Before Eleven" (1990)

New Game now starts here. Seven beats play from the Morales kitchen to the
2002 DiStefano kitchen, then the back door opens onto the existing 150th
Street walkaround. All lines come from James's script, verbatim, in
`data/dialogue/prologue_*.txt` (one file per beat, `Speaker (mood): line`
so the portrait matches the acting cue). Nothing about the caller or the
favor is added anywhere.

[Playable script](TTB-Playable-Prologue.md)

At 3:58, fourteen-year-old Dee sells Sergio the stereo for $50 at his aunt’s house. Keep the Seller node and cart flags. The street sprite is a stand-in. Dialogue uses the 1990 row of Dee’s portrait sheet, baked to `assets/portraits/party/128/dee_1990_*.png` by `tools/bake_party_portraits.gd`.

## Where things are

| Beat | Scene | Director |
|---|---|---|
| 1 The garage | `morales_house.tscn` (Morales kitchen, garage through the door) | `morales_house.gd` |
| 2 One flight | `street_1990.tscn` (James's street over an invisible blockout), `lou_landing.tscn` | `street_1990.gd`, `lou_landing.gd` |
| 3 Three fifty-eight | `street_1990.tscn`, `bakery.tscn` | `street_1990.gd`, `bakery.gd` |
| 4 The kitchen phone | `malba_house.tscn` (stage `evening`) | `malba_house.gd` |
| 5 Left channel | `alex_room.tscn` | `alex_room.gd` |
| 6 The ride | `malba_house.tscn` (`morning`), `sergio_room.tscn`, street (`bakery_stop`), bakery (`pickup`), Malba (`bag`), Alex's room (`bag`) | as above |
| 7 Twelve years later | `malba_house.tscn` (stage `2002`) | `malba_house.gd` |

- Scenes are generated: edit `tools/build_prologue.gd`, then run
  `godot --headless --path . --import` and
  `godot --headless --path . -s res://tools/build_prologue.gd`. Coordinates
  follow `assets/environment/prologue/README.md`.
- James's Before Eleven pack (`assets/environment/prologue/before_eleven/`,
  README there) is not loaded directly. `tools/bake_before_eleven.gd` renders
  the street layers and object cutouts once at their destination size into
  `assets/environment/prologue/derived/`, and writes one SpriteFrames per
  cast sheet into `assets/characters/prologue/` (idle/walk in eight
  directions, plus `pose_push`, `pose_carry`, `pose_seated`,
  `pose_reach_high`, `pose_hold_wire`, `pose_cradle`, `pose_reach_back`).
  After new art: run it, `--import`, run it with `-- --frames`, then
  `build_prologue.gd`. Never edit the derived files.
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

- **Cast** is James's Before Eleven sheets, 48x64. Teen Sergio and Alex in
  1990, adult Sergio and Alex in 2002; Ettore switches to his 2002 sheet in
  the 2002 kitchen.
- **Action poses** are held, east-facing and mirrored for west
  (`PrologueScene.pose()` / `unpose()`): Sergio leans into the handles
  whenever the hand truck is side on (stride animates while moving, holds
  when still; north/south pushes keep the walk); Sergio and Dad carry the
  board; Alex holds the wire (mirrored toward the crate) and sits on the
  bed; Sergio and Ettore sit on the bed; Ettore reaches for the top shelf
  then holds the bag open; Ettore and the baker carry the hand truck out.
  `cradle` and `reach_back` aren't used yet: the moments they would suit
  (laundry onto Alex's lap while seated, the drawer) happen sitting or in a
  single beat, so I left them for James to place.
- **Props** with art in the pack draw it (board, chairs, keys, groceries,
  plates, towel, laundry, bag, stereo, sedan, clock, the hand truck's
  twelve turns) and drop their labels; collision and reach are unchanged.
  Labels stay where there is no art yet (top drawer, Ettore behind the
  wheel through Sergio's window, closet and drawer hints). Carried bag and
  plates show their cutout over Sergio's head; socks are still a label.
- **1990 street** is one painted 1600x480 strip. Lou now starts beside the
  refrigerator (442, 246) so it doesn't cover him while he speaks. The 3:58
  clock shows only from Dee’s beat on (after the fridge is up). The
  cart left in the bakery shows small and dimmed through the west window.
  "Speakers in the back seat" has no art, so the sedan looks the same
  before and after loading.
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

James's Before Eleven pack (commit 25eff7d) covered the cast, the 1990
street and most props. Still missing, all outside that pack by its README:

| What | Notes |
|---|---|
| Speakers in the sedan's back seat | the car looks the same loaded and empty |
| Bare-surface patches | empty top shelf (Sergio's closet), empty desk where the good tape was, empty top drawer (Alex's room); flat overlays or labels now |
| Socks | carried as a label |
| Lighting | evening window dimming, wear around the 2002 hooks; flat overlays now |
| Dialogue-specific animation | Alex walking backward with the fridge, phone at dinner, keys off the hook |
| Ettore behind the wheel | seen through Sergio's window; a label now |
| Sound effects | horn, door/phone click, receiver bump, dial tone, keys, cart rattle on stairs, zip, phone ring; synthesized placeholders now |
| Backgrounds at native 640x360 | optional: the 1182x665 halves are scaled down |
