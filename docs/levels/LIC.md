# Long Island City 01

Use the neighborhood picker to arrive at Vernon Boulevard and 49th Avenue. The six original map pins and Eminent Domain cue stay in place. This pass adds four businesses and an explorable overlook, plus new art for the existing warehouse.

**Music.** The DiStefano Construction office plays Imported Goods, the family business cue (James approved it on 2026-12-30, [music.md](../production/music.md)). The street, warehouse and other rooms keep Eminent Domain.

## Controller walk

| Destination | Route | Check |
|---|---|---|
| DiStefano Construction | East on 49th toward 11th St | Check the blueprints and desk clearance. |
| Vernon-Jackson Diner | Back to Vernon, north to 47th Rd, then east | Check the chrome counter, stools and booths. |
| Iron Works | West of Vernon on 48th Ave | Check the workbench and side racks. Iron Works is a working sign for the existing Works pin. |
| Gantry Plaza | Continue west on 48th until the road reaches the water | Approach the center of the gantry from below. Walk both ends of the overlook, then leave by the gold arrow at bottom center. |
| Warehouse | South on 5th, east loading court between 51st and Borden | Enter through the centered green door. Check the relocation board, tenants and stock. |
| Tio Pepe's | East of 5th on Borden | Approach the truck window. The service area is outside. Check the red stools and return mat. |

The overlook is available for exploration. It uses the approved night panorama and has no final battle trigger or story advancement. The original combat scene, music transitions and presets are unchanged. Check the rails and skyline at native scale and verify follower spacing on the return.

## Warehouse

The Walking Stick retains the older tenant, three moving tenants and existing dialogue. Paid in Full retains the stage-two stock crate in the upper right. Check the pickup and the return to Jamaica with Darius present. The field actors use existing townsfolk sprites as stand-ins.

## Art and rebuild

The truck sheet supplies both the exterior and counter. Tile 1 of the generic shop and room sheets is unused. The warehouse sheet contains the loading facade, room, plan and stock. The runtime overlook copies the source panorama because source is excluded from Godot imports. The new business rooms contain no new purchases or staff.

```sh
godot --headless --import
godot --headless -s res://tools/build_lic.gd
godot --headless -s res://tools/build_queens_venues.gd -- --lic-only
godot --headless -s res://tools/build_queens_streets.gd -- --lic-only
godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- queens_streets
```
