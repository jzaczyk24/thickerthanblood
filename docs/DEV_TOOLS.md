# Development tools

For playtests. All of these exist only in debug builds (running from the Godot
editor, or a debug export). A release build never creates them.

**Careful:** the tools change the live game. If you then save (or the game saves
from the item menu), those changes are in your real save file. Back up
`save.json` first if you care about your playthrough.

## Tools menu (F2)

Open it while walking around a level:

- Keyboard: **F2** (F2 again closes it).
- Controller: click **both sticks in** (L3 + R3) and hold for about half a second.

It will not open during a conversation, a staged scene, another menu or a
fight. The game is paused while it is open.

| To do | Keyboard | Controller |
|---|---|---|
| Move | W/S or up/down | D-pad or left stick up/down |
| Pick | E, Space, Enter | A |
| Change a value, or jump ten rows | A/D or left/right | D-pad or stick left/right |
| Back one page | Esc, Backspace | B |
| Close | Tab | Start |

(Esc is "back"; at the top page it closes.)

| Page | What it does |
|---|---|
| Teleport | Every neighborhood arrival point, then every Whitestone map. |
| Story flags | Every flag that is set. Pick one to toggle it on/off, raise or lower a number, or clear it. |
| Side stories | Each story and its stage. Stage up/down, Reset, Complete (pays the rewards). Stage up/down ignore prerequisites; going down does not take rewards back. "Load development test stories" adds the two test stories; "Play dialogue" runs their script. Reset on a test story lets it play through again. |
| Party | Add Alex, Darius or Tina. Pick a member to change level or XP, full heal or knock out. |
| Inventory | Bag (left removes one, right adds one), Add item, Add equipment. |
| Encounter test | Starts any fight in `data/encounters`, dev ones included, from where you stand. Winning counts as a real win (XP, rewards, won flag); losing goes to the game over screen (friendly bouts excepted). |
| Show collision | Draws solid tiles and bodies in red, trigger areas in blue. Stays on between maps until turned off. |
| Roaming groups (prototype) | Off by default. Visible, avoidable groups on Whitestone streets, one per 4 to 6 minutes of active walking. "Next timed route" starts a new route. Opportunities, contacts, avoided groups and XP go to `user://roaming_prototype_log.csv`. Not approved for shipping. |
| Save file | What is in the save file (version, location, party, flag count), and Save now, which asks before overwriting. |

## Other development keys and screens

| Tool | How |
|---|---|
| Readout (position, HP, SP, money) and map reference labels | **F3** or controller **Back/Select** |
| Soundtrack audition panel | **F4** |
| World inspector (place, stories, flags; read only) | **F7** |
| Enemy-mind inspector (in a fight) | **F6** |
| Combat lab, Gantry lab, other shortcuts | Title screen, "Development Slices" (development builds) |
| Neighborhood picker | Title screen, map button (**M**, or controller **Y**), development builds only |

## Development build: slices and the Development page

A development build is the "macOS Dev" export preset (feature `ttb_dev`), or running from the
editor (ADR 0047). `tools/macos/release.sh --dev FL01` builds, signs and notarizes one.

- Title screen, **Development Slices**: each entry is labeled Playable, In Development or
  Blockout and starts from a clean state. A slice with a save offers Continue or Restart.
  Slice saves live in `user://dev/` and never touch your own save.
- **Development Slices, Soundtrack**: the listening mode. Every cue the game loads (reserved ones
  stay out), from a pad or mouse: interact plays or pauses, left and right set the volume, "Play all" moves
  on after one pass of each track, cancel goes back. Unlike F4, it works in the signed DEV build.
- Pause menu, **Development** (inside a slice): selector, restart, restore HP/SP, +$500,
  encounters on/off, collision and trigger shapes, performance and position readout,
  pedestrian density, who fights beside Sergio, and in Flushing the optional test fights.

Production exports leave out `src/dev/` and `data/dev/`.

## Timed street route

Walks a loop of Whitestone and back with simulated keyboard input, roaming groups on, and writes
what it met. The policy says how the player treats a group: go straight, avoid it, or walk into it.

```sh
godot --headless --path . --fixed-fps 60 -s res://tests/smoke/street_route.gd -- <report.json> [straight|avoid|seek] [seed] [out|short]
```

Playtest 06, one route each, about seven minutes of walking. Fights were settled as wins, not played:

| Policy | Opportunities | Contacts | Avoided | XP |
|---|---|---|---|---|
| avoid | 1 | 0 | 1 | 0 |
| straight | 1 | 0 | 1 | 0 |
| seek | 1 | 1 | 0 | 40 |

`tests/smoke/review_film.gd` films the review scenes with `--write-movie` (see its header).

## For developers

`src/debug/dev_menu.gd` (the menu), `dev_tools.gd` (the actions) and
`dev_collision_view.gd`. `Level` loads the menu by path only when
`Level.dev_tools_allowed` returns true (`OS.is_debug_build()`; tests override it).

## Malba estate (development build)

Start the "Malba estate" slice (or drive there inside any slice). The pause
menu's Development page then has **Malba year** (from the story, 1990, 2002,
after Ettore) and **Malba door markers**. Neither is in a release build, and the
year picked here is never saved.
