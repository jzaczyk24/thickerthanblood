# Room scale standard

What furniture should measure beside an adult, and how to check it (Playtest 06). Everything is
in room pixels at 640x360 with characters at 1.25x ([ADR 0028](../adr/0028-map-character-and-vehicle-scale.md)).
An adult stands 79 px tall, a 1990 teenager 77.

| Landmark | Measure | Range |
|---|---|---|
| Door opening | sill to inside lintel | 92 to 104 |
| Retail service ledge | floor to near edge | 43 to 51 |
| Kitchen counter or sink rim | floor to near edge | 39 to 46 |
| Dining chair back | floor to top | 38 to 47 |
| Desk or dining tabletop | floor to near edge | 32 to 38 |
| Chair seat or mattress edge | floor to near edge | 19 to 25 |
| Two-person tabletop | width | 68 to 84 |

Measure from the object's own floor contact to its near working edge. Don't use the back of a
tabletop or the top of the PNG.

## Where things live

- `tools/data/scale/landmarks.json`: the ranges, every room's landmarks, and the standing places
  the pictures are taken from.
- `assets/environment/pt06/<room>/`: James's native-size room art, one PNG per object.
  `tools/level_parts.gd` (`add_scaled_shop`) and `tools/build_prologue.gd` place it.
- `tests/unit/test_scale_standard.gd` fails when a landmark leaves its range.
- `tests/smoke/scale_capture.gd` takes the pictures and writes the measured table:

```sh
xvfb-run -a godot --path . --rendering-driver opengl3 -s res://tests/smoke/scale_capture.gd -- <out dir> [room ids]
```

## Adding or changing a room

1. Paint or place the object at native size. Never stretch an old picture to reach a range.
2. Add its landmarks to `landmarks.json` and run the test.
3. Stand an adult at each spot in the pictures. The numbers can pass while a hand still misses
   the counter.

## Clothing shop

Playtest 07 raises the near edge from 30 to 46 px at the original floor line (212). The shop now participates in the same checks as the other rooms.
