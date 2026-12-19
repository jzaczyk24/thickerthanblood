# Queens | Street kit 01

[Neighborhood placement and period maps](QUEENS_PLACEMENT.md) · [Scale sheet](../images/queens_fronts.png)

Open `src/review/queens_walk.tscn` in Godot 4.8 and press **F6**. Use the movement controls and **[** or **]** to change views. Walk north under each steel span to reveal the top. The nine views are scale and collision checks. Adjacent samples can be blocks apart in the story. The preview sheet reduces both tall steel pieces to fit their cells. In Godot every asset uses native resolution.

![First street set with Sergio for scale](../images/queens_fronts.png)

## Where the pieces belong

Instance `res://src/world/queens/<name>.tscn` in a Y-sorted world. Each scene loads its matching transparent PNG under `assets/environment/queens/`. The art faces south. Keep lettering upright. Do not rotate these scenes onto east-facing doors.

| Name | Placement |
|---|---|
| whitestone_house | 12th Road toward 149th, behind the hockey curb. Keep the stoop clear. |
| whitestone_grocery | Front-facing neighborhood store study. Keep the built 14th Avenue bodega door facing its lot. |
| malba_villa | End of the estate drive facing the arriving party. |
| malba_gate | Street side of the drive. Closed state. Trigger a transition or switch art and collision together before admitting the party. |
| flushing_dumplings | Main near 39th. Fictional restaurant, separate from the named lunch stop. |
| flushing_electronics | Roosevelt toward Prince, with open sky over the street. |
| jackson_saris | 74th between 37th Road and 37th Avenue. Leave rear delivery access for the tenant scene. |
| jackson_bakery | Side street off Roosevelt. The calling card window is on the right. |
| astoria_cafe | 30th Avenue just off 31st Street. Two tables are painted in. |
| astoria_stoops | 31st Avenue by 33rd Street. Two independent approaches. |
| jamaica_records | Jamaica Avenue west of 165th. Reserve the window for the dancehall scene. |
| jamaica_sneakers | 165th pedestrian mall. No through traffic. |
| lic_loading | 5th near Borden. Use the left stair as the approach. The freight door is closed. |
| lic_works | Industrial block toward Vernon. Use the green door for worker access. |
| lic_gantry | River end of 48th Avenue. Frame the approach to the finale. The separate night battle plate stays in combat. |
| elevated_bay | Roosevelt in Jackson Heights or 31st Street in Astoria. Preserve a walkable center. Keep away from Flushing Main and Jamaica Avenue. |

## Integration

- Root at bottom center, whole pixel positions. The building body covers 96 px behind the front. Fill deeper lots with the level's collision. For existing solid footprints, omit the instance's Body or disable its shapes to avoid double collision.
- Entrance and Return are local Marker2D nodes. Place the level's interaction trigger at the first and restore the player at the second, 32 px south. The stoops add Entrance2 and Return2. Bind interiors and story flags in the level. Keep flat art separate from interaction state.
- The spans have two solid feet each. The middle stays open. Use the props in a Y-sorted parent with the player as a sibling. Do not fill the opening with a building footprint.
- These signs and façades are art direction for fictional businesses. Review lettering and period details before shipping. No neighborhood levels, shop inventory, interiors or destination transitions are added here.

Run `godot --headless --import` followed by `godot --headless -s res://tests/run_tests.gd -- queens_fronts`. The test loads all nine views, checks ground alignment, blocked bases, open spans and clear return points.
