![Thicker Than Blood | Sergio and Alex at Gantry Plaza, looking across the East River at Manhattan](docs/images/gantry_title.png)

# Thicker Than Blood

**Queens, New York · 2002**

When Sergio Morales was sixteen, his parents went out to dinner and never came home.
He spent that night at his best friend Alex DiStefano’s house in Malba.
Twelve years later, his keys still hang by the back door.

Now somebody wants the Long Island City waterfront. Alex is the Don’s son.
Sergio is the man the Don sends to negotiate. At home, they’re brothers.

*Thicker Than Blood* is a single-player, 16-bit-inspired crime JRPG with turn-based combat,
timed inputs and a slice from Jimmy’s Pizza when you’re running low on health.

## Queens, 3 a.m.

![Darius, Tina, Sergio and Alex sharing fries and coffee in a Queens diner](docs/images/party/diner.png)

> **Darius** “Yo, serious question. When this is over, are we still gonna hang out?”
>
> **Alex** “You asking us to be your friends?”

[Darius in Jamaica](docs/images/party/darius_jamaica.png) · [Tina in Astoria](docs/images/party/tina_astoria.png)

## Playable build

The current Godot 4.8 build starts in Whitestone. Walk down 150th Street, talk to the
regulars and stop at Jimmy’s Pizza for a slice. Street art is still in progress.
The [level notes](docs/levels/150th_street.md) cover the OpenStreetMap reference data
and the F3 overlay.

## Docs

- [Story bible](docs/STORY_BIBLE.md) (full story spoilers)
- [Production pipeline](docs/production/README.md): tools, source files, exports and approvals
- [Writing dialogue](docs/DIALOGUE_FORMAT.md): the plain-text format for conversations
- [Architecture](docs/ARCHITECTURE.md): system boundaries, what's built, what's planned
- [Music](docs/MUSIC.md): the soundtrack, and how to give areas and fights their music
- [Conventions](docs/CONVENTIONS.md): naming, folders, scenes, physics layers, input
- [Data schemas](docs/DATA_SCHEMAS.md): proposed Resource types for content
- [Milestone 0.1 tasks](docs/MILESTONE_0_1.md): small, testable tasks and their status
- [Decision records](docs/adr/README.md)

## Run it

1. Install [Godot 4.8 stable](https://godotengine.org/download) (standard build, not .NET).
2. In the Project Manager choose **Import**, pick this folder's `project.godot`, then
   **Import & Edit**. The first open imports assets and takes a few seconds.
3. Press **F5** (Run Project). The title screen opens at Gantry Plaza.
   Choose **New Game** to start on 150th Street in Whitestone. The simpler
   `src/levels/test_street/test_street.tscn` stays as a controller test bed (open it and
   press F6).

From a terminal: `godot --path .` runs the game directly.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move (8 directions) | WASD or arrow keys | D-pad or left stick |
| Interact (with what you're facing) | E, Space or Enter | A / Cross |
| Items (eat food) | Tab or Escape | Start |
| Back / close a menu | Escape or Backspace | B / Circle |
| Toggle debug overlay | F3 | Back / Select / View |
| Soundtrack audition panel (debug builds) | F4 | |

The debug overlay (top-left) shows facing, speed, position, the last input device used,
how many gamepads are connected, the last thing you interacted with, and the player's
health, stamina and money.

## Test it

Automated tests run headless:

```sh
godot --headless --path . --import          # first time only, builds the class cache
godot --headless --path . -s res://tests/run_tests.gd
```

Expected output ends with `250 passed, 0 failed` and exit code 0. A failure prints the
test name and message and exits with code 1.

GitHub Actions runs these on Linux (`.github/workflows/tests.yml`). Every pull request
update gets a quick script check (`tools/ci/check_scripts.gd`). The full suite runs when
the pull request is ready for review (not a draft) and on `main` after a merge.

What they cover: direction snapping, input bindings, speed on cardinal and diagonal
headings, partial analog input, facing memory, wall blocking, sliding along walls,
world edges, the level wiring the camera to the player, and the street's tile
layers (building tiles solid, ground walkable, gaps between buildings open), and the
150th Street level (wiring, solid map detail, 150th Street open end to end,
walls stop the player, reference labels follow the debug toggle), the walk and idle animations in all 8 directions, interaction (fires once per
press, only on what's in front of you and within reach, in all 8 directions, never when
disabled or while controls are locked), `GameState` (money can't go negative,
flags, location, reset), and doors (every door leads to a real spawn point, walking in
and out of the pizzeria lands you at the right spot, arrivals don't bounce back), and dialogue (parsing, every branch and condition of a
sample script, error messages with line numbers, every file in `data/dialogue/` valid), and the dialogue box (locks movement, advances,
menus wrap, one press is never read twice, controls come back after closing), and NPCs (block the player, turn to face you,
the counter guy's conversation reaches the shop), and stats (damage, healing and
stamina never go past their limits), and items (stacks, eating heals without
overhealing, food isn't wasted at full health, every item file is valid), and the pizzeria shop (buying takes money and adds the
slice, refused when short, the item menu eats it, and the whole loop from the door to
recovered HP).

Manual checklist (a few minutes):

1. Walk all 8 directions with the keyboard. The overlay speed reads 160 on every heading,
   including diagonals.
2. Walk into a building and a parked car; you stop at the base of each. Walk diagonally
   into a wall; you slide along it.
3. Walk up into the gaps between buildings and behind the top of a parked car; the car
   draws over you.
4. Walk to each end of the street; the camera stops at the edge and you can't leave.
5. Plug in a controller. Repeat steps 1 and 2 with the d-pad and the left stick. Small
   stick movements under about a quarter tilt do nothing; anything more walks at full
   speed in the nearest of 8 directions.
6. Resize the window: the picture scales by whole numbers with black borders.
7. On 150th Street, walk up to a bus stop (blue post on the sidewalk), face it and
   press E or the A button. The overlay's last line reads `interacted BusStopN`.
   Turn away and press again: nothing changes.
8. Walk to the south-west corner of 150th Street and 14th Avenue (the orange building,
   labelled with today's restaurant under F3) and walk up into its door. You're inside
   the placeholder pizzeria. Walk down through the doorway to come back out in front of
   the door.
9. In the pizzeria, walk up to the counter and press interact facing the counter guy.
   His (placeholder) conversation opens; interact advances, up and down pick a choice.
   You can't walk while it's open. "Buy a slice" opens the shop when the
   conversation ends: interact buys ($1.50 each), "Leave" or Escape closes it.
10. Press Tab (or Start) to open your items and pick the slice to eat it. HP goes from
    60 to 90 (F3 shows HP and money).

## Changing input bindings

Edit `tools/setup_input_map.gd`, then run
`godot --headless --path . -s res://tools/setup_input_map.gd`. It rewrites the input
section of `project.godot`.

## Known limitations (task 1)

- **Placeholder visuals only.** Coloured rectangles stand in for the player, buildings,
  props and street. The street is a generic layout, not a representation of any real
  Whitestone block, and contains no story content.
- **Placeholder character.** `assets/placeholder/characters/player_sheet.png` is drawn
  by `tools/make_placeholder_character.gd`: 32×48 px frames (drawn at 16×24, upscaled 2×), one row per direction,
  an idle pose and a 4-frame walk at 8 fps. Swap in real art by replacing the sheet
  (same layout) or the SpriteFrames.
- **Placeholder tileset.** `assets/placeholder/tiles/street_tiles.png` is drawn by
  `tools/make_placeholder_tiles.gd`: flat colours, three building palettes, one window
  and one door tile. Doors are decoration until task 6.
- **Analog stick is digital in feel.** Past the deadzone it always walks at full speed in
  one of 8 directions. No walk/run. Intentional (ADR 0007), easy to revisit.
- **Pixel snapping on diagonals.** Diagonal speed is about 113 px/s per axis, so
  movement may step unevenly by a pixel at times. Needs a look on real hardware with
  real sprites.
- **Gamepad tested only through simulated input.** Tests press the same actions a pad
  would, but a physical controller hasn't been tried; please check step 5 above.
  Godot maps controllers through SDL's database, so unusual pads may need a mapping.
- **Rendering checked only under a virtual display**, not on a real GPU or a high
  refresh rate monitor.
- **`PlaceholderBlock` makes a new collision shape per instance** at load time. Fine for a
  test street, not meant for final levels.
- **No pause, menus, audio, saving, interaction, NPCs, dialogue, combat or inventory**
  yet. They follow in the task order in `docs/MILESTONE_0_1.md`.
