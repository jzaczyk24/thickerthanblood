# Jackson Heights 01

Start at 74th Street and Roosevelt Avenue in the development neighborhood picker. The diagonal, street grid, car, elevated railway, five original location IDs and pin coordinates stay in place. The neighborhood and its new rooms use `roosevelt_after_five`.

## Controller route

| Stop | Location | Review |
|---|---|---|
| La Esquina Colombiana | 37th Rd near 74th St | Enter, go right of the center table, then north to the owner. Check the existing training dialogue. |
| Sari shop | East side of 74th St between 37th Rd and 37th Ave | Walk into the recessed court from the west. Check the magenta door and textile racks. |
| Spice Lotus | 37th Ave near 75th St | Check the sign at the north camera limit. This facade is six tiles high to fit the existing map edge. |
| Dhaka Sweets | Roosevelt Ave west of 77th St | Check the display case and the nearest elevated support on exit. |
| Roosevelt Grocery | Roosevelt Ave east of 78th St | Check the produce stand, sleeping cat, TV and clearance from the steel columns. |
| Abuela's Empanadas | Roosevelt Ave east of 80th St | Check the awning and stool clearance. |

Return by the burgundy mat in the five new rooms. Hold the stick on exit, then release and turn back to verify the entrance re-arms. Check party spacing and lettering at native resolution. The restaurant retains its original exit.

## Scope

La Esquina Colombiana and Dhaka Sweets are working signs for the existing restaurant and bakery. Roosevelt Grocery is a new location. All three names come from the proposals in [Dining design](../DINING_DESIGN.md) and remain subject to James's approval. The teacher uses the existing deli counter sprite as a stand-in. Inventory, sales, new dialogue and cat interaction are outside this pass. The cat is painted into the grocery counter.

## Rebuild

Run in Godot 4.8 from the project root. The two scoped flags avoid regenerating unrelated neighborhoods.

```sh
godot --headless --import
godot --headless -s res://tools/build_jackson_heights.gd
godot --headless -s res://tools/build_queens_venues.gd -- --jackson-only
godot --headless -s res://tools/build_queens_streets.gd -- --jackson-only
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- queens_streets
```

The four tiles in shops.png and rooms.png run in reading order from saris to sweets, Spice Lotus and Abuela's. The top row of corner.png holds the restaurant and grocery fronts. Their interiors sit directly below. The restaurant uses separate table sprites so the player can walk behind them. Atlas regions trim four pixels per edge.
