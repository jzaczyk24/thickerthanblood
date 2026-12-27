# Art request: townspeople (playtest 04)

Room art (apartment and shop surrounds, 2026-12-25) is in `ART_REQUEST_ROOMS.md`.

One deduplicated list for James and ChatGPT, covering every NPC who is drawn with a
placeholder figure or speaks without a face. All are 2002. The party, Ettore and the whole
1990 cast already have art. Nothing here blocks play: the game runs with placeholders.

## Specs

- **Map sprite:** `assets/characters/townsfolk/<actor>_sheet.png`, 48 x 64 cells, transparent,
  feet on the bottom row, rows E, SE, S, SW, W, NW, N, NE, column 0 idle, columns 1-4 walk at
  8 fps. People who never walk need only the idle cells listed. The game draws them at 1.25x.
- **Portrait:** `assets/portraits/npc/<actor>_<expression>.png`, 128 x 128, transparent, facing
  right (towards the text). `neutral` is required. A portrait shows as soon as its file is there;
  map sprites need a short wiring pass when they arrive.

## Speaking NPCs (sprite and portrait)

| Actor | Who | Where | Current figure | Sprite cells | Portrait expressions | Facing |
|---|---|---|---|---|---|---|
| `mrs_russo` | Mrs. Russo | 12th Avenue (12th_ave_west) | widow | idle, S + SW + SE | neutral, worried, delighted | S |
| `slice_man` | Man with a slice | 150th St outside the pizzeria | mustard | idle S + N; pointing up the street (1-2 frames) | neutral | W, turns N |
| `driveway_man_1` | Driveway man 1 | 12th Avenue driveway | leather | idle W + S | neutral, angry | W |
| `driveway_man_2` | Driveway man 2 | 12th Avenue driveway | tracksuit | idle E + S | neutral, angry | E |
| `driveway_old_man` | Old man | 12th Avenue driveway yard | old_man | idle + 4-frame walk, all 8 directions | neutral, laugh | SW, ends N |
| `bodega_clerk` | Bodega clerk | Bodega | counter placeholder | idle S | neutral | S |
| `clothing_clerk` | Clothing shop clerk | Clothing and gear shop | counter placeholder | idle S | neutral | S |
| `pizza_counter_guy` | Pizza counter guy | Pizzeria | counter placeholder | idle S | neutral | S |
| `deli_counter_guy` | Deli counter guy | 14th Ave deli | apron | idle S | neutral | S |
| `barber` | Barber | 14th Ave barber shop | apron | idle S | neutral | S |
| `electronics_clerk` | Electronics clerk | 14th Ave electronics shop | coveralls | idle S | neutral | S |
| `mechanic` | Mechanic | 14th Ave east | coveralls | idle S | neutral | S |
| `sanitation_crew` | Sanitation crew | 14th Ave east | vest | idle N | neutral | N |
| `communion_kid` | Communion kid | 14th Ave east | child | idle S (about 48 px tall) | neutral, worried | S |
| `communion_mother` | Communion mother | 14th Ave east | woman | idle S | neutral, worried | S |
| `porch_neighbor` | Neighbor on the porch | 14th Ave east | mustard | idle S | neutral | S |
| `lost_driver` | Lost driver | 14th Ave east | tracksuit | idle N | neutral | N |
| `summit_guy_1` | Retired guy 1 | 14th Ave east, lawn chairs | old_man | idle S | neutral | S |
| `summit_guy_2` | Retired guy 2 | 14th Ave east, lawn chairs | gray | idle S | neutral | S |
| `summit_guy_3` | Retired guy 3 | 14th Ave east, lawn chairs | old_man | idle S | neutral | S |
| `q14_woman` | Older woman (Q14) | 150th St bus stop, and in her car | old_woman | idle S + E | neutral | S, E |
| `boxer` | Retired boxer | Astoria gym | venue placeholder | idle S | neutral | S |
| `promoter` | Promoter | Underground venue | venue placeholder | idle S | neutral | S |
| `bouncer` | Bouncer | Flushing club | venue placeholder | idle S | neutral | S |
| `restaurant_owner` | Restaurant owner | Jackson Heights | venue placeholder | idle S | neutral | S |
| `next_tenant` | Next tenant | Darius's storefront | venue placeholder | idle S | neutral | S |
| `jamaica_teacher` | Teacher (Jamaica) | Jamaica venue | venue placeholder | idle S | neutral | S |
| `lic_teacher` | Teacher (LIC) | LIC venue | venue placeholder | idle S | neutral | S |
| `lic_tenant` | Older tenant | LIC apartment | venue placeholder | idle S | neutral | S |
| `lic_neighbor_1` | Neighbor 1 | LIC, tenant move | venue placeholder | idle S | neutral | S |
| `lic_neighbor_2` | Neighbor 2 | LIC, tenant move | venue placeholder | idle S | neutral | S |
| `lic_neighbor_3` | Neighbor 3 | LIC, tenant move | venue placeholder | idle S | neutral | S |
| `ems_partner` | Tina's partner | EMS stop | venue placeholder | idle S | neutral | S |

## Silent NPCs (sprite only)

| Actor | Where | Current figure | Sprite cells |
|---|---|---|---|
| deli_regular_1, deli_regular_2 | 14th Ave west | gray, mustard | idle E / W |
| neighbor_a, neighbor_b | 14th Ave east | woman, gray | idle E / W |
| sparring_partner, champion | Astoria gym, underground venue | venue placeholder | idle S |

## Poses and props the playtest 04 staging stands in for

| Asset | Size | Now | Destination |
|---|---|---|---|
| Sergio, Alex (16) and Ettore (1990) sitting on a bed edge, facing south | one 48 x 64 cell each | derived from each idle frame by `tools/make_sit.gd` | `assets/environment/prologue/before_eleven/cast/<name>_sit.png` |
| Ettore (2002) washing up, back view | one or two 48 x 64 cells | the pack's `reach_back` pose | `.../cast/ettore_2002_wash.png` |
| Sergio (2002) drying a plate | one or two 48 x 64 cells | stands facing the counter | `assets/characters/sergio/` |
| Morales front door threshold and doormat | 112 x 26 | drawn in code (`src/world/props/exit_cue.gd`) | `assets/environment/prologue/props/doormat.png` |
| Street hockey kid, portrait (speaks in 1990) | 128 x 128: neutral | none | `assets/portraits/prologue/128/kid_1990_neutral.png` |

## Playtest candidate: visual issues seen in the build (2026-12-24)

Found by looking at native 640x360 captures of every interior and the first fight.
Nothing was rescaled or repainted. In priority order for a first-time player:

| Issue | Where | What is needed |
|---|---|---|
| The first street fight's enemy is a red placeholder figure | Combat, `pizzeria_street` | A battle sprite for the "Street Guy" (48 x 64, facing right) |
| 2002 Morales apartment is programmer art, with a placeholder figure standing in for the personal story | `morales_apartment.tscn` | Room background and furniture art |
| Jimmy's Pizza tables read tiny and the counter low beside 48 x 64 characters | `pizzeria.tscn` | Table, chair and counter art at character scale |
| Clothing racks carry an interlocked "NY" mark that reads as a real team logo | `clothing_shop.tscn` | A rack without the mark (fictional brands only) |
| Deli, barber and electronics interiors are flat and sparse | `deli.tscn`, `barber_shop.tscn`, `electronics_shop.tscn` | Room art |

# Art fixes from Playtest 07 (for ChatGPT)

From the independent QA pass. The code side of each is done or needs only a wiring change when
the art lands. Validate new props against `docs/production/scale.md`.

| Where | Problem | Needed |
|---|---|---|
| Clothing shop racks | One jersey carries a real New York team logo | A fictional mark or a plain jersey. Real brands are not allowed |
| Corpodega cooler | Reads as standing high above the flat, top-down snack aisles | A cooler and aisles drawn at one viewing angle |
| Deli display case | Floats: no base or contact shadow | Base or kick plate that meets the floor |
| 12th Avenue driveway sedan | Top-down and turned 90 degrees from the 3/4 cars around it | A 3/4 sedan on the same footprint |
| Barber shop mirrors | Reuses the standing cheval mirrors from the clothing shop | Wall mirrors for the barber stations |
| Everybody Eats (battle) | The convoy trucks are flat dark rectangles | A truck, side view, about 140 x 70 px, transparent |
| Lou's landing, Morales apartment 2002, Sergio's room | Placeholder boxes (fridge, hand truck, one NPC, one box) | Already listed in `ART_REQUEST_ROOMS.md` and above where they overlap |
