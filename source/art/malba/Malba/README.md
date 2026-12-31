# Malba | The DiStefano House
Unzip, import project.godot in Godot 4.8 and press F5. Start at the gate in 2002. Walk north to the gold ring and press A on the controller or E on the keyboard. Each arrival ring also takes you back.

Walk with left stick, D-pad, arrows or WASD. Y cycles eras, or use 1 / 2 / 3. X or H toggles the guide. Try switching eras upstairs in Sergio's room and then in the study.

## Production handoff
Integrated on 2026-12-31: `src/levels/malba/` (ADR 0051). This study is kept as reference.

Standalone art and traversal study. Keep the existing scripted kitchen scene, save flags, travel and audio intact. The walkthrough has no dialogue, music, followers, combat or save writes. Gate is the boundary. The routes and prop choices are proposals. Portraits and vehicles are illustrative and need a likeness and model pass before release. Both 2002 states layer the original blue assets/vehicles/2002/alex_coupe_side_w.png over empty pavement. No coupe in 1990.

Each atlas reads across then down. Early, now and late represent 1990, 2002 and after Ettore's death. The runtime trims five source pixels inside each quadrant. Coordinates in estate.gd refer to the 640 by 360 viewport. FLOOR defines permitted foot positions. LINKS pairs entrances and exits. Use these as blocking references for production triggers. Use hard cuts between eras because small painted details shift.
* grounds | Gate, driveway, garden, terrace
* main | Foyer, study, dining, sitting room
* up | Landing, Alex, Sergio, parents
* Kitchen | Original back.png with props and lighting switched at runtime. Keys disappear after Ettore.

Source assets from jzaczyk24/thickerthanblood main include assets/environment/pt06/malba_house, assets/characters/sergio/sergio_sheet.png and assets/environment/prologue/before_eleven/cast/sergio_1990_sheet.png. Nine new environment atlases generated for this study.

After import, run godot --headless -s verify.gd to check connectivity and return trips.
