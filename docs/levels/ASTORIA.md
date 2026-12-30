# Astoria field art

This pass keeps the existing Astoria map, arrival and music cue. The four food rooms have walkable aisles, solid counters and seats, and a burgundy exit mat. Dining transactions, staff and story scenes are outside this art pass. Prague Hall depicts the indoor bar only.

| Street | Cross street | Destination | Atlas tile |
|---|---|---|---|
| 30th Ave | 31st St | Bakery Cafe | 3 |
| 31st Ave | Steinway St | Boxing gym | gym 0 |
| Broadway | 31st St | Jupiter Diner | 0 |
| Broadway | 33rd St | Prague Hall | 2 |
| Broadway | Steinway St | Taverna Athena | 1 |

The shops and rooms atlases use the same row-major order. Regions trim four source pixels per edge. The gym has a separate atlas and uses a white matte for equipment. The row-house strip repeats along the south faces of Astoria blocks.

## Rebuild in Godot 4.8

Run in a clean checkout. The Queens street builder also writes other neighborhoods. Review the diff and stage only the intended files.

```sh
godot --headless --import
godot --headless -s res://tools/build_astoria.gd
godot --headless -s res://tools/build_queens_venues.gd -- --astoria-only
godot --headless -s res://tools/build_queens_streets.gd
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- queens_streets
```

## Controller review

Use the development neighborhood picker. Follow 31st St from 30th Ave to Broadway, then head east toward Steinway. Check storefront lettering at native scale, party clearance, and each return point. Check the gym ropes and bag edges on the graphical renderer. Verify both the boxer and sparring partner are reachable.
