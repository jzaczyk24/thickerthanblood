# Conventions

Based on the official GDScript style guide, with the project-specific choices below.

## Files and folders

- `snake_case` for every file and folder: `player.gd`, `test_street.tscn`.
- A scene and its main script share a name and folder:
  `src/actors/player/player.tscn` + `player.gd`.
- Group by feature, not by file type: a feature's scene, script and feature-only
  assets sit together. Shared art goes in `assets/`.

```
res://
├── src/                  code and scenes
│   ├── core/             engine-agnostic helpers, pure functions (Direction8)
│   ├── actors/           things that move: player, NPCs (later)
│   ├── camera/
│   ├── world/            reusable level pieces: props, doors, interactables
│   ├── levels/           one folder per playable map
│   ├── ui/               (later) dialogue box, menus, HUD
│   ├── combat/           (later)
│   └── debug/            development-only tools, never in release UI
├── data/                 authored .tres content, by type (see DATA_SCHEMAS.md)
├── assets/               shared art, audio, fonts; assets/placeholder/ for stand-ins
├── tests/                test runner, TestCase, tests/unit/test_*.gd
├── tools/                editor and command-line scripts (input map generator)
└── docs/                 architecture, conventions, schemas, milestones, ADRs
```

## GDScript

- Static typing everywhere. `project.godot` makes an untyped declaration an **error**,
  and unsafe property, method, cast and argument use a warning.
  - `var speed: float = 80.0` or `var shape := RectangleShape2D.new()` (inferred is fine
    when the type is obvious on the right-hand side).
  - Typed loops: `for event: InputEvent in events:`.
  - Typed arrays and return types on every function, including `-> void`.
- Names: `PascalCase` for `class_name` and nodes, `snake_case` for functions and
  variables, `CONSTANT_CASE` for constants and enum values, a leading `_` for private
  members and virtual callbacks.
- Use `class_name` for types other code refers to (`Player`, `GameCamera`); skip it for
  one-off scripts such as level roots and tests.
- Member order: `class_name`, `extends`, doc comment, signals, enums, constants,
  `@export`, public vars, private vars, `@onready`, built-in callbacks, public methods,
  private methods.
- `##` doc comments on every class and public member.
- Input action and group names are `StringName` literals: `&"move_left"`.
- Reach children with `%UniqueName` (scene-unique names) or typed `@export` node
  references, never long `$A/B/C` paths or `get_parent()`.
- Signals are past tense: `facing_changed`, `dialogue_finished`.

## Scenes

- One responsibility per scene; compose by instancing, don't inherit scenes unless a
  variant truly is the same thing with different data.
- Node names in `PascalCase`. Visual-only children are named for their role
  (`Body`, `FacingMarker`, `Visual`), not their type.
- Origins: actors and props at their feet or base (for y-sort); UI at top-left.
- Exported node references in a level are wired in the level scene, not found at
  runtime.

## Physics layers

Named in Project Settings → Layer Names → 2D Physics.

| Layer | Name | Used by |
|---|---|---|
| 1 | world | buildings, props, world bounds |
| 2 | player | the player body |
| 3 | npc | NPC bodies (later) |
| 4 | interactable | `Interactable` Area2Ds the player can interact with |

The player is on layer 2 and collides with layers 1 and 3. Static world bodies set
their mask to 0; they don't need to detect anything.

## Input actions

Defined in `tools/setup_input_map.gd`, which writes `project.godot`. Edit the script and
re-run it rather than hand-editing the input map, so bindings stay reviewable.

| Action | Keyboard | Gamepad |
|---|---|---|
| `move_left/right/up/down` | WASD (physical keys) and arrow keys | D-pad and left stick (deadzone 0.25) |
| `interact` | E, Space, Enter | A (bottom face button) |
| `cancel` | Escape, Backspace | B (right face button) |
| `menu_open` | Tab, Escape | Start |
| `run` (on foot, remappable in Pause > Controls) | Shift | right shoulder |
| `run_hold` (on foot, always hold, not remappable) | none | B, the right face button |
| `map_open` | M | Y (top face button) |
| `leader_prev` | Q | left trigger |
| `leader_next` | R | right trigger |
| `menu_prev` | Q, Page Up | left shoulder |
| `menu_next` | R, Page Down | right shoulder |
| `debug_toggle_overlay` | F3 | Back / Select / View |
| `debug_toggle_music` | F4 (debug builds) | |

## Tiles

- Floor goes on a `Ground` TileMapLayer with no collision. Anything solid and
  tile-shaped (building walls) goes on a y-sorted TileMapLayer inside `World`, with a
  collision polygon on TileSet physics layer 0 and `y_sort_origin` at the tile's bottom.
- Free-standing objects (cars, poles, NPCs) are scenes, not tiles.
- Placeholder tile atlases document their layout at the top of the script that draws
  them; keep atlas coordinates stable once tiles are painted.

## Pixels and units

- 1 tile = 32 px; characters are 32×48. Base resolution 640×360 (20×11.25 tiles on
  screen). Placeholder art is drawn on a 16 px grid and upscaled 2× (ADR 0004).
- Speeds in px/s, durations in seconds, angles in radians in code.

## IDs for data

- Every authored Resource has an `id: StringName` in `snake_case`, unique within its
  type, never shown to players and never changed once referenced: `item_example_01`
  style prefixes are optional; the folder already gives the type.
- Display text is a separate field, so it can be localised later.

## Git

- Commit `.uid` and `.import` files; ignore `.godot/`.
- One task from the milestone per branch / pull request.
