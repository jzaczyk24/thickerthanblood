# Missing assets and placeholders (as of 2026-12-22)

One list for review. The detailed tables stay where they were:
[PROLOGUE.md](PROLOGUE.md#missing-art),
[levels/WHITESTONE.md](levels/WHITESTONE.md#missing-production-art),
[GANTRY.md](GANTRY.md#missing-art). Placeholder dialogue lines are marked
`PLACEHOLDER` in `data/dialogue/`.

Townspeople sprites and portraits, and the poses playtest 04 stands in for, are listed one by
one in [ART_REQUEST.md](ART_REQUEST.md).

## Seen on the main route (New Game to the first fight)

| What | Now |
|---|---|
| Coffee pot, Gloria Pizza plate, JHS 194 gym shirt (1990 kitchen) | coloured blocks, caption only with F3 |
| Bare-surface patches, socks, Ettore behind the wheel | flat overlays or labels |
| Boxing lesson jab pose | Sergio's tap is a nudge; Dad uses `reach_high` |
| Street hockey kids, sticks, ball, goal, passing car | placeholder figures, tinted sedan |
| 2002 Morales kitchen (emptier variant) | reuses the 1990 painting |
| Prologue sound effects | synthesized placeholders |
| Freddy's interior and counter guy sprite | placeholder room and figure; greeting lines PLACEHOLDER |
| Street fight enemy sprite and portrait | tinted placeholder |
| Interact prompt glyph art | text glyphs (`E`, `A`, `X`, `B`) in a box |

## Queens neighborhoods outside Whitestone (ADR 0038)

| What | Now |
|---|---|
| Ground, roads and unnamed buildings | drawn in code |
| Named places with no art (diners, bakery, tea, gym, club, restaurant, offices, mall, closed palace) | plain signed fronts |
| DiStefano house interior, 2002 | door shut |
| Townspeople, traffic, buses | none |

## Gantry Plaza

| What | Now |
|---|---|
| Calm, settled Sergio stance (Movement III) | idle with a slower breath |
| Volkov windup and knockout poses | idle for telegraphs, III's `down` for the knockout |
| Staged bottom-row moments (tie, beckon, sleeves, blood, point, shout) | baked, not tied to beats |
| Russian shout, after-fight dialogue | PLACEHOLDER |

Supplied this pass and now in use: `lic_gantry_final.png` (night stage) and
Volkov's three phase sheets (baked by `tools/bake_volkov_battle.gd`).

## Whitestone 2002 (not on the main route)

NPC sprites and portraits for the side-story cast, storefronts and interiors
(deli, barber, electronics shop, bakery, Morales apartment), props, vehicles,
item icons and sounds: see WHITESTONE.md.

## Substory #01 Pinche Gato

Placeholders to replace: Pippo (orange kitten sprite `assets/placeholder/props/kitten.png`),
the meow, hiss and purr sounds (`assets/placeholder/sfx/`, synthesised), the parked car
(stock sedan prop), the two Tough Guys and the pizza-place man (generic NPC sprites), and
portraits for Mrs. Russo, the old man and the tough guys.

## Playtest 02: art and animation pass (production art needed)

Map scale (ADR 0028): the game now draws people at 1.25x and cars at 1.6x.
Current 48x64 sheets work as they are but scale unevenly; art drawn at the
on-screen size (60x80 cells, not upscaled) removes that, and the map scale for
it would then be 1.0. Screenshots: `thicker-than-blood/playtest-02/screens/scale/`.

All sheets follow the existing character layout unless noted: 48x64 cells,
rows E, SE, S, SW, W, NW, N, NE, column 0 idle, columns 1-4 the walk at 8 fps,
transparent background, feet on the bottom row. Screenshots are 640x360, in
the project files under `thicker-than-blood/playtest-02/screens/phase3/`.

| Asset | Size and frames | Now | Reference |
|---|---|---|---|
| Brothers' straight north and south walks | 48x64, rows S and N, 4 frames each at 8 fps (narrow stance, elbows in, weight and feet alternating) | Derived from each idle frame by `tools/make_walk_ns.gd`; side and diagonal frames are James's, unchanged | `walk_ns_before_after.gif`, `walk_ns_frame_strip.png` |
| Sergio and Alex at sixteen (1990): straight north and south walks | 48x64 cells, sheet rows S (row 3) and N (row 7) of `cast/*_1990_sheet.png`, columns 1-4 walk, 8 fps (narrow stance, elbows in, weight and feet alternating) | Derived from each idle frame by `tools/make_walk_ns.gd` (run after `bake_before_eleven.gd --frames`); side and diagonal frames are James's, unchanged | `walk_ns_1990_three_cycles.gif` |
| 1990 Sergio and Alex map sprites | 48x64, 8 rows x 5 columns, visibly shorter than an adult (about 48 px of figure against 63; 60 against 79 on screen) | Kids' sprites are about as tall as the adults | `scale_characters_home.png` |
| Characters at native 1.25x | 60x80 cells, same layout (do not upscale) | 48x64 scaled 1.25x in game | `screens/scale/` |
| 1990 and 2002 sedans at native 1.6x | 1990 side view 266x96; 2002 top view 115x202 canvas (about 197x109 of car) | 166x60 and 72x126 scaled 1.6x | `screens/scale/` |
| 2002 street hockey kids | Two sheets, 48x64, 8 rows x 5 columns, 2002 clothes and sticks | The 1990 sheets, so they do not read as a later generation | `hockey_2002_arrives.png` |
| Townspeople: Mrs. Russo, Pippo's owner cast (two tough guys, old man, pizza-place man), deli, pizzeria, bodega, clothing and electronics clerks, barber, Q14 woman, mechanic, sanitation crew, three retired guys, two neighbors, communion kid and mother, lost driver, deli regulars | 48x64, 8 rows x 5 columns (idle only is enough for people who never walk); the kid about 48 px tall | 32x48 placeholder figure in twelve colorways | `townspeople_14th_ave_after.png`, `interior_*_after.png` |
| Interior rooms: pizzeria, bodega, clothing shop, deli, barber, electronics, 2002 Morales apartment | One painted background per room at room size (pizzeria 640x384, bodega and clothing 512x360 approx., Whitestone rooms 384-512 x 320-384), with the doorway bottom center; counters, shelves, racks and tables as separate bottom-anchored cutouts so people sort behind them | Drawn shapes (`src/world/props/interior_shell.gd`, `furniture_art.gd`) | `interior_*_before.png`, `interior_*_after.png` |
| Street hockey goal | 48x32 front view, one frame (1990 and 2002) | Drawn net (`hockey_net.gd`) | `hockey_1990_play.png`, `hockey_2002_net_to_curb.png` |
| Lawn chair, curb couch, bike rack | 24x20, 56x30, 24x14, one frame each | Drawn shapes | `townspeople_14th_ave_after.png`, `bulk_pickup_after.png` |
| Ettore behind the wheel (bedroom window) | 14x12 cutout | Grey block | listed above |
