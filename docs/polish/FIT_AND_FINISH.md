# Operation Fit & Finish (2026-12-23)

Branch `claude/project-thread-ovy0wa`, stacked on PR 57 (World's Borough) with PR 56's
latest commits and main's studio mixes merged in. Do not merge until James approves.
Screenshots referenced below are in the project files under
`thicker-than-blood/fit-and-finish/` (`before/`, `after/`, `ba0-3.png` side by side,
`assets/`).

## Test report

| Run | Result |
|---|---|
| Baseline (before the sprint) | 897 passed, 0 failed |
| After the fixes, run by an agent that wrote none of them | 924 passed, 0 failed, 0 SCRIPT ERROR |
| Added after that run (dialogue box stale text) | `test_ui_polish`, `test_dialogue_box`: 20 passed |

New files: `tests/unit/test_ui_polish.gd`, `test_continue_resume.gd`, `test_fit_and_finish.gd`.
No existing assertion was removed or weakened.

Load and memory (headless Linux, all 43 level scenes loaded three times): mean 26-41 ms,
worst 245 ms first load and 94 ms after, static memory flat at 95.7 MB, 0 orphan nodes.
This is not a frame-pacing measurement and says nothing about the Mac.

## Manual verification

| Checked | How |
|---|---|
| New Game to save and Continue, both prologue branches, Pinche Gato end to end | Rendered playthroughs with simulated input, screenshots read by eye (0 failures, 0 walk misses) |
| Menus by gamepad events, long list scrolling, sale confirm, chained choices, shop in/out x4, Continue in a shop and on the street, fight and return | Throwaway scripted drivers |
| Exported macOS pack starts | Run headless on Linux only |

**Not verified:** a physical controller; launching or signing on a Mac; any audio by ear;
a fresh player finding the way unaided (the walker knows the route); Windows save
behaviour; 14th Ave side stories, challenges and Queens venues by eye (automated tests
only); regenerating the Queens venues from `tools/build_queens_venues.gd` (it raised
errors in a scratch copy, so those scenes were left as they are).

## James's answers (2026-12-23)

- Pause menu added (Start/Tab/Esc in the prologue, combat and over conversations; last row of the
  item menu in 2002): Resume, Return to title, Quit, each leaving step confirmed. No prologue saving.
- Title track trim raised from -7 to -3 dB.
- Board chairs enlarged from 42x68 to 54x88, board rests on the seats.
- Names applied after a web search (not a legal clearance): Sealed Saejima Comet 128, Lucky Subway Token,
  Local 912, JHS 914, Stag Lodge, Tank Malone, "Fold the World champion", "According to Akiyama" (Japanese brands take Like a Dragon names, James), Rooks Championship Ring, and Sergio's car is the Majima RZ-180 S. Item ids are unchanged, so
  saves still load. Local 912 is also a Teamsters local in California.

After these: 927 of 928 tests passed; the one failure (Start closing a map page also paused) was
fixed and its file and `test_pause_menu` re-run, 6 of 6 passed.

## Defect register

### Resolved
| P | Defect |
|---|---|
| P1 | A choice leading straight to another choice broke the menu (14th Ave car) |
| P1 | Item menu and long sell lists ran off the top and bottom of the screen |
| P1 | Continue inside a shop left the title theme playing |
| P1 | Camera drifted on arrival, leaving Sergio half off screen |
| P1 | "PLACEHOLDER: a fight starts." banner in every fight |
| P2 | The car's first prompt showed "SPEAKER / Dialogue text." |
| P2 | Pad players saw keyboard glyphs again after every door; game over named keys |
| P2 | Esc in a submenu closed the whole menu; submenus landed on "Back"; Relationships closed to the world |
| P2 | "Sell All" confirm could be double-tapped through |
| P2 | Only 4 of 9 combat commands visible with no sign of more; enemy labels cut to "ToA" (turn strip still is) |
| P2 | Alex stood on top of Sergio and inside counters |
| P2 | Sergio stood inside shop counters |
| P2 | Bakery: baker standing on the counter, hand truck floating on the shelves |
| P2 | Flat placeholder rectangles in Sergio's room and over the 2002 key hooks |
| P2 | Save could be lost if the game died mid-write |
| P2 | Continue cue (track 15) never played |
| P3 | Continue advanced the Jamaica morning and counted as a Q14 visit; hidden NPCs could still be talked to; a driver confrontation skipped its lines |
| P3 | Hard cuts into levels and fights (now a 0.25 s fade up) |

### Outstanding, needs James
| P | Item |
|---|---|
| P3 | Art file names still say `takeda_` and `knicks_`; only the names players and docs see changed |
| P2 | Visible PLACEHOLDER lines and PLACEHOLDER greetings in shops, side stories and Gantry. Yours to write |
| P3 | Only Volkov has its own battle cue; track 09 is never heard |

### Deferred
| P | Item |
|---|---|
| P2 | Shop interiors, counter clerks, street enemies and townspeople are placeholders (art, see asset list) |
| P2 | No menu, dialogue, footstep, door or combat sounds; several prologue sounds are synthesized beeps. No assets exist |
| P2 | North/south walks have still arms. They are the derived frames you approved; painted frames would fix it |
| P3 | No music volume or mute control in game |
| P3 | Nothing can be saved during the 1990 prologue (James: pause yes, save no) |
| P3 | Turn-order strip abbreviates enemy names; party panel is mostly empty space |
| P3 | Alex and Sergio still overlap while walking straight north or south |

Balance concerns are unchanged and separate: `docs/COMBAT_EVALUATION.md`. Nothing was rebalanced.

## Asset requests

Character cells are 48x64, transparent, feet on the bottom row, drawn in game at 1.25x.
The full townsperson list with frames and portraits (128x128) is in `docs/ART_REQUEST.md`.

| Priority | Asset | Spec | Screenshot (`assets/`) |
|---|---|---|---|
| 1 | Shop interiors: Freddy's, deli, barber, electronics, bodega, clothing, Morales apartment 2002 | 640x360 painted room each, counter front about 40 px tall so it reads at waist height, clerk position behind it | `10_freddys_inside`, `23_deli`, `24_barber`, `25_electronics`, `30_bodega_tuna`, `33_clothing`, `35_home` |
| 2 | Counter clerks and townspeople | Sheets per `docs/ART_REQUEST.md` | `21_mrs_russo`, `29_pippo_wont_come` |
| 3 | Street fight enemies (overworld and battle) | 48x64 sheets like the party's. A painted source, `whitestone_scrapper.png`, is in the repo: confirm it is meant for these fights and it can be cut | `13_street_fight`, `27_driveway_fight` |
| 4 | Walk north and south, Sergio and Alex, 2002 and 1990 | 4 frames each direction, with arm swing and alternating feet | `9_150th_street_control` |
| 5 | Sitting frames: young Sergio, young Alex, 1990 Ettore | 48x64, hips on a mattress edge, facing south | `5_alex_room` |
| 6 | Sounds | Menu move, confirm, cancel; dialogue blip; footsteps; door; hit, miss, guard, skill, KO, victory; pickup, purchase, save; real horn, keys, engine, phone | none |

## Playtest 05 checklist

1. Play on the Mac with your controller. Note any keyboard letter that appears.
2. Title: is Before Eleven loud enough now, and do you hear the Continue cue? Pause with Start in the prologue and in a fight.
3. 1990 kitchen: do Mom, Dad and Sergio read as three people? Do the bigger chairs look right?
4. Bakery: does the baker read as behind the counter?
5. Bedroom: sit-down beats (unchanged since playtest 04).
6. 2002: walk into each shop. Does Alex stay out of the way and do the counters read?
7. Cross several streets. Do you arrive fully on screen with no drift?
8. Open the item menu with lots of items; back out of each submenu.
9. Save inside a shop, quit, Continue: right music, right place.
10. Do the short fades feel right or slow?

## Obstacles to an externally shareable slice, in order

1. Placeholder interiors, clerks, townspeople and enemies.
2. Visible PLACEHOLDER dialogue.
3. No UI, footstep or combat sounds.
4. No saving in the prologue.
5. Real brand and person names.
6. No physical-controller or Mac playtest of this build, and no signed build.
