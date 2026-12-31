# Jamaica 01

Start at Parsons Boulevard and Archer Avenue in the development picker. Walk north to Jamaica Avenue, then east toward 165th Street. The original five pins, car, mall arch, bus terminal marker and the street's Sutphin cue are unchanged.

| Stop | Location | Controller check |
|---|---|---|
| Darius's storefront | Jamaica Ave near Parsons | Look for the worn blue Stereo awning. Enter and walk left of center to speak to Darius. |
| Kingston Flame | Jamaica Ave near 160th | Check the steam table and booth clearance. |
| Records | Jamaica Ave west of 165th | Check the bins and DJ counter. |
| Indoor mall | West side of 165th toward 89th Ave | Check the wider facade and the jewelry and phone displays. The corridor beyond the lobby is painted scenery. |
| Sneakers | East side of 165th | Enter the recessed court and check the display cases. |
| Jamaica Avenue Grocery | Jamaica Ave west of 168th | Check the produce stand and the cat by the register. The shop name is provisional. |

**Music.** Darius's storefront plays Market Price (James approved it on 2026-12-30, [music.md](../production/music.md)). The street keeps Sutphin, which resumes on the way out. The other rooms are unchanged.

The five new rooms exit at the bottom mat. Verify native-scale lettering, follower clearance, held-input exits and map position. These rooms have no new transactions or staff. The grocery cat is scenery.

## Paid in Full

The current playable quest starts with a vacant space. This pass follows that staging and leaves the story bible and dialogue unchanged. The shelves stay empty until the invoice. The gloves then appear using the existing completion flags. Check the reveal again after leaving and returning.

Darius stands by the shelves when another character leads. If leading as Darius, switch to another leader to talk to him. The teacher and tenant use existing mechanic and electronics clerk sprites as stand-ins. The teacher stands one tile farther forward to clear the new counter.

The next-morning truck and cartons use the existing BoxHaul interaction positions inside the storefront scene. No new street truck or loot event is created. Test picking up all four cartons and using the truck before returning to Darius.

## Rebuild with Godot 4.8

```sh
godot --headless --import
godot --headless -s res://tools/build_jamaica.gd
godot --headless -s res://tools/build_queens_venues.gd -- --jamaica-only
godot --headless -s res://tools/build_queens_streets.gd -- --jamaica-only
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- queens_streets
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- challenges
```
