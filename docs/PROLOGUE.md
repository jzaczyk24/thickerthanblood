# The prologue: "Before Eleven" (1990)

New Game now starts here. Seven beats play from the Morales kitchen to the
2002 DiStefano kitchen, then the back door opens onto the existing 150th
Street walkaround. All lines come from James's script, verbatim, in
`data/dialogue/prologue_*.txt` (one file per beat, `Speaker (mood): line`
so the portrait matches the acting cue). Nothing about the caller or the
favor is added anywhere.

[Playable script](TTB-Playable-Prologue.md)

At 3:58, fourteen-year-old Darius sells Sergio the stereo for $50 at his aunt’s house. Keep the Seller node and cart flags. The street sprite is a stand-in. Dialogue uses the 1990 row of Darius’s portrait sheet, baked to `assets/portraits/party/128/darius_1990_*.png` by `tools/bake_party_portraits.gd`.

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
| Late game: His Father's Hands | `fathers_hands_memory.tscn` (Morales kitchen, 2002) | `fathers_hands_memory.gd` |

## Added from the latest story bible and deep cuts (2026-12-19)

- **The boxing lesson** (STORY_BIBLE.md, "His Father's Hands"). After Sergio
  asks for the hand truck, talking to Dad sends him to the stove to wait for
  the coffee with his palms up. The prompts over his palms read L L R
  (move left twice, move right once; `PalmDrill`). The first right sails
  past: Dad moves the palm and Sergio overshoots. Mom then walks to the
  silverware drawer between them, and they step apart until she's done.
  The second try lands, Dad turns to Sergio, and the coffee is ready. It's
  wordless and optional (talking to Dad again after it plays the shelves
  line). Wrong directions only flash the prompt. `pro_lesson_done`.
- **Gloria Pizza plate** on the counter and the **JHS 914 gym shirt**
  (MORALES on the tag) over a chair. Both are labelled stand-ins until
  there's art. There's no inspection text, because the script gives none.
- **Street hockey** ("Car!", QUEENS_DEEP_CUTS.md). After Alex falls in,
  walking east from the house (`HockeyZone`) starts the boys' shift, and
  the camera holds the reference shot with the bakery door in view. Walking
  into the ball hits it. After the first goal, or 14 seconds, a car waits
  at the west edge and a kid yells "CAR!". Take a post (either one) and
  Alex walks to the other. Up/down then moves the goal, both posts, Sergio
  and Alex together, and only while both hold on. Once the goal is at the
  curb, the car crawls past and "GAME ON!". Drag the net back and the game
  finishes by itself: the stick kid takes the sticks, and Alex points out the
  hand truck under Lou's refrigerator (playtest 01). Lou's beat waits for
  this (`pro_hockey_done`). The callout, the shouts and the handoff are in
  `data/dialogue/prologue_2_street_hockey.txt`. The kids are default
  placeholder sprites, and the passing car is the sedan cutout tinted blue.
- **What the prologue remembers** (`PrologueMemory`,
  `src/levels/prologue/prologue_memory.gd`). Later content reads these
  `mem_*` flags instead of the `pro_*` staging flags. New Game clears them.

| Key | Values |
|---|---|
| `mem_hand_truck` | `lou`, `bakery`, `ettore_trunk` (lifted into Ettore's trunk Sunday morning) |
| `mem_stereo` | `alex_room` once fixed and playing (never sold: `data/keepsakes/secondhand_stereo.tres`) |
| `mem_last_tape` | the cue of the last tape played in 1990 |
| `mem_good_tape` | `taken` / `left` |
| `mem_gloria_plate`, `mem_gym_shirt` | seen; the shirt is `morales_kitchen` (2002: the hall closet) |
| `mem_moms_shoes` | looked at |
| `mem_boxing_lesson_tries` | 0 if skipped, else tries (2) |
| `mem_street_hockey` | took the shift |
| `mem_ride` | `come_up` / `wait` |

## Guidance on the 1990 street (playtest 01, 2026-12-21)

- A kid calls the boys over, the camera glides to the net, and the clock
  starts only when they are in the street with control. The camera no longer
  cuts between Sergio and the hockey shot, and the player is kept in frame
  while the game is on.
- Step hints are in `data/dialogue/prologue_hints.txt` (**placeholder
  wording**, shown by `StageHint` with the current device's buttons). The door
  arrow over Lou's and the outline at the seller's are temporary
  (`StageMarker`).
- Lou or the loaded hand truck starts the one Lou conversation. Talking to the
  seller with the cart in the spot sets it down.
- One invisible block runs along the back edge of the whole sidewalk.
  Pushing into the Morales front door gets "Nah, I gotta go pick up the
  stereo." and leaves Sergio where he is.
- The goal is a placeholder drawing (`HockeyNet`); the passing car is the
  sedan at 1.25x (the parked car and the 2002 framing are unchanged).

## 2002 street hockey callback: the reference

`data/prologue/street_hockey_framing.tres` (`StreetHockeyFraming`) is the
1990 shot, measured from one point on the curb line (`curb_anchor`, (600, 300)
in `street_1990.tscn`). The 1990 scene is laid out from it and holds its
camera on it, so the same numbers give the same shot on any curb:

- camera centre = anchor + (0, 0), 640x360 view, no zoom, north up
- goal in play at anchor + (0, 118), at the curb at anchor + (0, 20); posts
  22 px either side
- car lane base line at anchor.y + 104; it waits at anchor.x - 420 and
  leaves past anchor.x + 760 (west to east)
- stick kid on the curb at anchor + (-150, -4), goalie at anchor + (0, 126)
- landmark in frame: the bakery door at anchor + (232, -76)

The 2002 shot is on 14th Avenue east (docs/levels/WHITESTONE.md, `CarCallback`): the anchor is
placed so James's bakery door lands at anchor + (232, -76).

For 2002, put the anchor on the matching curb of the 2002 street and use
`camera_center(anchor)`, `goal_play(anchor)` and the rest. Then, per the
deep cuts: the brothers are in the car, Alex waits for a kid to get his
stick clear, and "GAME ON!" comes through the open window as they pull away
(no flashback, achievement or prompt). The 2002 street is a different map
at a different scale, so the matching curb is James's call.

## His Father's Hands (late game)

`FathersHandsMemory` (`src/levels/prologue/fathers_hands_memory.gd`) is a
self-contained scene that can be tested on its own.

- Unlock (`why_locked()`): Sergio's personal story finished (flag
  `completed_sergio_personal_story`, for that story's last beat to set) and
  every neighborhood discipline mastered (all six training trees,
  `Progression.neighborhoods_completed()`). Then the revisit:
  `FathersHandsMemory.visit(tree)` from whatever leads to the apartment.
  Before that, the kitchen is just a kitchen.
- In the 2002 kitchen (same camera as 1990), standing where his father
  stood by the stove starts it. The afternoon from years before the stereo
  plays the bible's exchange word for word
  (`data/dialogue/memory_his_fathers_hands.txt`). Father holds out a hand,
  the player takes it (interact), and halfway up he pulls Sergio down into
  the chair. Back in the kitchen the player catches R R and the left palm
  moves out of reach (L). He smiles.
- It sets `memory_fathers_hands_seen` and
  `GameStateNode.FATHERS_HANDS_FLAG`. The next look at Sergio's empty
  weapon slot shows "He taught you more than you realized." once.
- Developer shortcut: **DEV: HIS FATHER'S HANDS** on the debug title meets
  the conditions and goes there (`DevUnlocks.ready_fathers_hands_memory()`).
- Not placed yet: no door to the Morales apartment exists on the 2002 map.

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
  clock shows only from Darius’s beat on (after the fridge is up). The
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
- **No phone cable** (James, playtest 03): the wall phone and the calls stay;
  the floor cable and the step over it are gone, in both years. This differs
  from the script's stage direction in TTB-Playable-Prologue.md.
- **Restaurant stays offscreen**: the story never shows it.
- **Chapter card** ("Chapter One / The Good Plates") is the narration from
  the script, read from `prologue_7_twelve_years.txt` and shown as a centred title card over black; then the kitchen fades back in and the back door opens onto 2002.
- **Sound effects** (horn, click, bump, dial tone, keys, rattle, zip, ring)
  are synthesized placeholders (`src/audio/placeholder_sfx.gd`).
- **Music**: `kitchen_keys` in the Morales kitchen on the first morning (take A; `kitchen_pulse` is take B);
  150th Street on meeting Alex and through the errands, fades when getting in the car;
  the two tapes play Cash Only and Sutphin; Under My Roof at the dresser in
  the return home, cut at the keys, and again under the 2002 kitchen, carrying into
  the drive until Whitestone's cue crossfades in. Cue keys are in `prologue_scene.gd` and the directors.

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
| Coffee pot, Gloria Pizza plate, JHS 914 gym shirt | unlabelled coloured blocks on the stove, counter and chair since the 2026-12-20 polish pass (captions now only with F3); not interactive |
| Boxing lesson | Dad's palms-up pose uses `reach_high`; Sergio's taps are a nudge; a jab pose would help |
| Street hockey | kids (stick holder, goalie), sticks, ball, goal, a passing car (the sedan tinted now), paired lift/drag of the goal |
| Morales kitchen, 2002 | the memory reuses the 1990 painting, so Mom's shoes are still on the table; needs an emptier 2002 variant from the same camera |
| His Father's Hands memory | the living room and armchair (a tinted kitchen and a labelled block now), Sergio younger than 16 (the 1990 sheet stands in), father holding out a hand (`reach_back` now) |
