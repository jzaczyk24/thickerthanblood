# Transit 01 | Continuous DEV exploration

Choose Development Slices at the title. Start in Whitestone 2002 or Flushing. Face a sign or station entrance and press Interact, choose a destination and confirm. Use Stay here or Not yet to cancel. No fares, new saves or slice restarts are required.

| Where | Service |
| --- | --- |
| 150th Street | All three Q14 signs go to Flushing. Q44 offers Flushing or Jamaica. |
| Downtown Flushing | Q14 at Roosevelt and Union returns to Whitestone. Q44 poles offer Whitestone and Jamaica. |
| Flushing Main Street | All four 7 entrances serve Jackson Heights and LIC. Astoria includes an N transfer. |
| Jackson Heights | 7 to Flushing or LIC, E to Jamaica |
| LIC | 7 to Jackson Heights or Flushing, N to Astoria |
| Astoria | N to LIC or transfer to the 7 for Flushing |
| Jamaica | E to Jackson Heights, Q44 to Flushing or Whitestone |

Blockout maps use labeled return markers just to the right of the outdoor landing. Transfers happen in one selection. These are temporary playtest links and shared spawn points. Malba grounds uses the DEV shortcut. Q20 signs shared with Q44 offer the Q44 only.

## Shortcuts and saves

On an outdoor street, open Pause → Development and scroll down to Travel. Select either Flushing landing, Whitestone, Jackson Heights, LIC, Astoria, Jamaica or Malba grounds. The menu is also the way back from Malba grounds without driving. The starting slice keeps ownership of the save. For example, if you start in Whitestone and save in Jackson Heights, use Continue under Whitestone.

## Integration

Q14 uses the existing poles and BusService for both normal and development sessions. Extended stops and quick travel run only inside DEV slices. The arrival happens before player placement. Keep the call in Level before find_spawn and retain the active party when changing streets. No changes to DevSlices.start, roster, combat, save format or the 1990 maps. Test together with Party 01 after integrating both branches.

Headless regression from the project root with an isolated Godot user directory:

```sh
godot --headless --path . -s res://tests/run_tests.gd -- transit
```
