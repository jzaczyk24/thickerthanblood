# Architecture

Status: proposal for Milestone 0.1. Only the parts marked **built** exist in code.
Everything else is a boundary we intend to respect when we build it, not a commitment
to a design. Decisions with lasting consequences are recorded in [`adr/`](adr/).

## Goals

1. Ship a small playable vertical slice on one street in Whitestone.
2. Keep each system small, testable on its own, and replaceable.
3. Let designers and writers add content (equipment, dialogue, encounters) as data,
   without touching code.
4. Add abstractions only when a second real use appears.

## Shape of the game

```
                ┌──────────────────────────────┐
                │ Game (autoloads, added later) │  save data, flags, scene changes
                └──────────────┬───────────────┘
                               │
     ┌─────────────────────────┼──────────────────────────┐
     │                         │                          │
 Exploration (built: 0.1)   Combat (later)          UI (later)
 level scenes, Player,      own scene, entered      dialogue box, menus,
 GameCamera, props,         from exploration,       HUD; reads state,
 interactables (later)      returns a result        never owns it
     │                         │                          │
     └──────────── Data (Resources in res://data) ────────┘
          characters, stats, equipment, dialogue, substories
```

Rules that keep these pieces independent:

- **Scenes own behaviour, Resources own data.** A `.tscn` plus its script is a unit of
  behaviour. Tunable numbers and authored content live in `.tres` Resources
  (see [DATA_SCHEMAS.md](DATA_SCHEMAS.md)).
- **Call down, signal up.** A parent may call methods on its children. A child never
  reaches up the tree (`get_parent()`, absolute paths); it emits a signal or exposes a
  property, and the parent wires it. The level wires `GameCamera.target` to the
  `Player`; the player does not know a camera exists.
- **Two autoloads.** `GameState` (task 5) holds money, story flags and the player's
  location. `MusicManager` plays the soundtrack across scene changes (ADR 0009).
  Everything else is wired by parents (ADR 0006). Scenes call into the autoloads; the
  autoloads never reach into scenes.
- **Exploration and combat are separate scenes.** Combat will be entered and exited
  through a narrow interface (an encounter Resource in, a result out), so it can be
  developed and tested in its own test scene.

## What is built (Milestone 0.1, tasks 1 to 11 and 14 for the pizzeria)

| Piece | Path | Responsibility |
|---|---|---|
| `GameState` | `src/core/game_state.gd` | Autoload (class `GameStateNode`). Money in whole cents (`add_money`, `spend_money` refuses if short, `can_afford`), story flags (`set_flag`, `get_flag`, `is_flag_set`, `clear_flag`), location (`set_location(level_path, spawn)`), `reset()` for a new game. Emits `money_changed`, `flag_changed`, `location_changed`. Placeholder starting money: $20.00. |
| `MusicManager` | `src/audio/music_manager.gd` | Autoload (class `MusicManagerNode`, ADR 0009). Plays the soundtrack on the `Music` bus with two crossfading players; music persists across scenes and a cue that's playing is never restarted. Reads `assets/music/cues.json` through `MusicManifest` / `MusicCue`; roles and fades in `MusicConfig` (`data/music/music_config.tres`). Play, stop, pause, resume, crossfade, one-shots, confirmation cues that carry over scene changes, nested overrides that restore the previous cue from its position, battle enter/leave (victory restores, defeat goes straight to Game Over, the final battle can end in silence), beat/bar/phrase-aligned transitions for the final boss suite, saved volume and mute. How to assign music: [MUSIC.md](MUSIC.md). |
| `SoundtrackPanel` | `src/debug/soundtrack_panel.gd` | Debug builds only: F4 in a level opens a mouse-driven audition panel (all 16 cues, transport, position/bar/beat, BPM, loop, volume, combat and final boss rehearsals). Created by `DebugOverlay`. |
| `Level` | `src/levels/level.gd` | Root script of playable levels. On load, if `GameState` says the player arrived through a door, moves `%Player` to that `SpawnPoint` (position and facing) and snaps `%GameCamera`. Otherwise records the level as the current location. Asks `MusicManager` for its `music_cue` (empty keeps what's playing, as interiors do). |
| `Door` | `src/world/door.gd` | Walk-in `Area2D` (mask: player), FFVI-style, no button. Sets `GameState` location to `target_level` / `target_spawn` and changes scene. Fires once. |
| `SpawnPoint` | `src/world/spawn_point.gd` | `Marker2D` with an `id` unique in its level and an arrival `facing`. Kept outside door shapes so arrivals don't bounce back. |
| `Pizzeria` | `src/levels/pizzeria/` | Placeholder one-room interior (counter, two tables, doorway back to 150th Street), built by `tools/build_pizzeria.gd`. |
| `DialogueScript` | `src/dialogue/` | Parses James's plain-text dialogue files (`data/dialogue/*.txt`, format in `docs/DIALOGUE_FORMAT.md`) into sections of steps; collects errors with file and line. |
| `DialogueRunner` | `src/dialogue/` | Plays a `DialogueScript` with no UI: `start`, `advance`, `choose`; emits `line_shown`, `choices_shown`, `event_raised` (`~ do`), `finished`. Reads and writes flags on a `GameStateNode`. |
| `DialogueBox` | `src/ui/` | `CanvasLayer` with speaker, letter-by-letter text and choice menus. `play(dialogue)` locks the player's controls; interact reveals then advances, up and down pick a choice; `~ do` events come out as `event_raised`; `closed` when done. One per level (`Level.dialogue_box`), added by the level generators. A press is only read once it was let go, so the press that opens or closes the box never does anything else. |
| `Npc` | `src/actors/npc/` | `StaticBody2D` on layer 3 with a `DirectionalSprite` and an `Interactable`. Plays `dialogue_path` in the level's `DialogueBox` (wired by the level) and turns to face the player. If its dialogue raises `~ do open_shop`, it opens its `shop` in the level's `ShopMenu` once the conversation ends. `talk_reach` extends the talk area downward for talking across a counter. The pizzeria's counter guy is the first one. |
| `StatBlock`, `CharacterData` | `src/stats/` | Resources: stats (max health, max stamina, attack, defense, speed; `StatBlock.sum` for modifiers) and who a character is. Placeholder player at `data/characters/player.tres`. |
| `CharacterState` | `src/stats/` | Current health and stamina, clamped to the stats: `take_damage`, `heal` (not past max, not when defeated), `spend_stamina` (refuses if short), `restore_stamina`; signals for changes and defeat. `GameState.player` holds the player's, starting at 60/100 health for the pizzeria loop. |
| `ItemData`, `Inventory` | `src/items/` | Consumables (restore health and/or stamina, price in cents; `use_on` refuses when it wouldn't help) and stacks of carried items (`add`, `remove` never below zero, `use` on a `CharacterState`). `GameState.inventory` is the player's. Food restores HP and drinks restore SP (James, 2026-12-16). Pizzeria stock (drink names by James): slice ($1.50, +30 HP); Spark Cola, Spark Orange, Spark Citrus ($1.00, +10 SP); Diet Spark ($1.00, +8 SP); Chillsteep Lemon, Peach, Raspberry ($1.50, +15 SP); Turbolixr ($2.50, +40 SP but -15 HP, never below 1 HP). |
| `ShopData` | `src/items/` | Resource: stock and optional price overrides; `buy(item, game_state)` takes the money and adds the item, or changes nothing. Pizzeria stock at `data/shops/pizzeria.tres`. |
| `ListMenu` | `src/ui/` | Boxed list with a cursor that builds its own controls; locks the player while open; up/down, interact picks, cancel closes. Base of `ShopMenu` (buying, last entry leaves) and `ItemMenu`. |
| `ItemMenu`, `FieldMenuView` | `src/ui/` | The field menu (`menu_open` while walking): all party members, a command window (items, equipment, status, skills, relationships, map, save, journals), pauses the tree while open. `ItemMenu` holds the state and rules; `FieldMenuView` draws it on `assets/ui/field/` (docs/art05). |
| `PressGuard` | `src/ui/` | One button press is acted on once, by one menu: armed on open, a press only counts after release. Used by the dialogue box and the list menus. |
| `Direction8` | `src/core/direction_8.gd` | Pure static helpers: snap a vector to 8 directions, index and name them. |
| `Player` | `src/actors/player/` | `CharacterBody2D`. Reads `move_*` actions, snaps to 8 directions, moves at constant speed with collision, keeps `facing`, drives its `DirectionalSprite`. On `interact` it casts a 28 px `RayCast2D` from its feet along `facing` and calls `interact()` on the `Interactable` it hits, then emits `interacted(target)`. `lock_controls(holder)` / `unlock_controls(holder)`: movement and interaction stop while any holder (dialogue, a menu) has a lock, so one closing can't free the player while another is open. `controls_enabled` reads true with no locks. |
| `Interactable` | `src/world/interaction/` | `Area2D` on layer 4 with an `enabled` flag; `interact(by)` emits `interacted(by)`. Owners (doors, NPCs) listen and decide what happens. The bus stops on 150th Street carry one as a placeholder. |
| `DirectionalSprite` | `src/actors/directional_sprite.gd` | `AnimatedSprite2D` that plays `idle_<dir>` / `walk_<dir>` for 8 directions; reusable by NPCs. Keeps the step frame when turning mid-walk. |
| `GameCamera` | `src/camera/` | `Camera2D` that follows any `Node2D` target on the physics tick. Level sets limits. |
| `PlaceholderBlock` | `src/world/props/` | `@tool` coloured solid rectangle with a configurable footprint, standing in for cars, poles and small props. |
| Street tileset | `assets/placeholder/tiles/` | 32 px placeholder `TileSet`. Physics layer 0 = `world`; only building tiles have collision. Image drawn by `tools/make_placeholder_tiles.gd`. |
| `DebugOverlay` | `src/debug/` | In debug builds, F3 / gamepad Back toggles a readout of facing, speed, position, last input device and last interaction, plus every `debug_only` node such as the map labels. |
| `TestStreet` | `src/levels/test_street/` | Small placeholder level for controller testing. |
| `Whitestone150thSt` | `src/levels/whitestone_150th_st/` | 150th Street from 12th Road to the Cross Island Parkway, traced from OpenStreetMap by `tools/osm/osm_to_blockout.py` and `tools/build_150th_street.gd`. Main scene. See `docs/levels/150th_street.md`. |
| Prologue (1990) | `src/levels/prologue/` | "Before Eleven", seven beats from New Game to the 2002 walkaround. Scenes built by `tools/build_prologue.gd` on James's backgrounds (`assets/environment/prologue/`); each root script extends `PrologueScene` (a `Level`) and directs its beats: `say(section)`, `lock`/`unlock`, fades, `go_to(level, spawn, stage)`. Story state lives in `pro_*` flags (cleared by New Game), `pro_stage` picks the beat a reused room plays. `StoryProp`, `StoryZone`, `HandTruck` (`src/world/`) are the building blocks. Details: [PROLOGUE.md](PROLOGUE.md). |
| Exploration framework | `src/neighborhood/`, `src/quests/`, `src/world/` | Data-driven neighborhoods (`Neighborhood` tables), the map, `WorldValidator` (`tools/validate_world.gd`), story access, side-story prerequisites, `Patrol`, `WorldInspector` (F7, debug). ADRs 0027 and 0031. The six areas outside Whitestone: `tools/build_queens_streets.gd`, `QueensStreet`, `QueensGround` (ADR 0038). |
| Test runner | `tests/` | Headless runner and unit/integration tests, no addon. |
| Input map | `tools/setup_input_map.gd` | Generates the input actions in `project.godot`. |

### Level scene layout

Every level follows this tree, so systems added later know where things go:

```
TestStreet (Node2D)               level root; owns wiring, no gameplay logic
├── Ground (TileMapLayer, z -10)  floor tiles, no collision
├── Bounds (StaticBody2D)         invisible world edges
├── World (Node2D, y_sort)        everything that stands up and y-sorts
│   ├── Buildings (TileMapLayer, y_sort)  solid building tiles
│   ├── ParkedCar1, Pole1 … (PlaceholderBlock)
│   └── Player
├── GameCamera                    target = World/Player, limit_* = level size
└── DebugOverlay (CanvasLayer)    development only
```

Anything that stands up has its origin at its feet or base, so `y_sort_enabled` on
`World` draws it in the right order.

### Movement model

- Input comes from `Input.get_vector()` over four actions, so keyboard, d-pad and the
  left stick all feed the same path, with per-action deadzones (0.25 for the stick).
- The vector is snapped to the nearest of 8 directions, then multiplied by
  `move_speed` (160 px/s = 5 tiles/s). Diagonals are unit length, so speed is the same
  on every heading.
- Analog input past the deadzone moves at full speed. This matches a d-pad and suits
  a 16-bit feel; walk/run can be added later as a separate action.
- `CharacterBody2D` uses floating motion mode (no floor or gravity) and
  `move_and_slide()`, so the player slides along walls when moving diagonally.
- The collision shape is a 10 px radius circle at the feet, so the player rounds corners
  instead of snagging and can stand in front of a building's facade.

### Interaction

Polling `Input.is_action_just_pressed(&"interact")` in `_physics_process` fires once
per press, also when several physics ticks run in one frame. The probe ignores bodies
and does not hit from inside, so standing on an interactable while facing away does
nothing. Interactables don't monitor anything themselves (`monitoring = false`); only
the probe looks for them. Facing matters, as in FFVI: you talk to what you face.

### Rendering and camera

- Base resolution 640×360 with 32 px tiles and 32×48 characters, scaled by whole
  numbers to the window (1280×720 by default). Stretch mode `canvas_items`, so text
  and UI render at window resolution (ADR 0004), nearest-neighbour filtering, transforms snapped to pixels (ADR 0004).
- 2D physics interpolation is on. The camera moves on the physics tick with the
  player, and the engine interpolates both, so the picture stays smooth on 120 Hz+
  displays.
- Camera smoothing is on (speed 8). Camera2D `limit_*` clamps the view to the level.

## Planned boundaries (not built)

These are listed so 0.1 tasks don't paint us into a corner. Each gets its own design
note when it's picked up.

- **Dialogue**: a runner that plays a dialogue Resource and emits signals the UI
  listens to. Branch conditions read story flags. Tool choice (custom vs. an addon)
  is an open question, see ADR 0003.
- **Combat**: separate scene, entered with an encounter Resource; returns win, lose
  or flee plus rewards. **Built (ATB, ADR 0037):** `TurnTimeline` is the one ATB
  clock (work remaining = inverse gauge, SPD = fill rate, quick/standard/heavy =
  ATB cost; `advance`, `hold`, `start_charge`, recovery). `Battle` owns the rules and
  the events: enemies act when their gauge fills, party members wait in
  `ready_party` (`select` switches), charged actions are queued commands that go off
  by themselves, `interrupt` delays charges and held telegraphs with diminishing
  returns. `realtime` off (tests, sims) = Wait mode with instant decisions;
  `CombatScene` turns it on and feeds `advance()` fixed 1/60 s steps scaled by battle
  speed, frozen during presentations and (Wait mode) open menus. `CombatSettings`
  (`src/combat/atb/`) keeps mode and speed in `user://settings.cfg`. Balance
  measurements: `docs/ATB_BALANCE.md`.
- **Progression and equipment**: stats and items as Resources; derived stats computed
  by plain functions, so they are unit-testable without scenes.
- **Substories**: a substory is a `QuestData` (id, start condition, stages, reward),
  driven by the same flag store as the main story.
- **Saving**: a single `GameState` autoload serialises flags, party and inventory.

## Testing approach

- Pure logic (direction snapping, later damage formulas and stat math) gets unit tests.
- Scenes get integration tests that instance the real scene, press real input actions
  with `Input.action_press()` and step real physics frames.
- Every level gets a smoke test that it loads and is wired correctly.
- The runner is a ~60-line `SceneTree` script; see ADR 0005 for why no addon.

## Map button everywhere (playtest 03)

`Level` gives every walkable scene the map button (M, pad Y). Scenes a street table knows
(`data/neighborhoods/*.tres`, found automatically) get `NeighborhoodMap`: streets, or a
shop's front door on the parent map with the interior's name. Every other walkable scene
gets `AreaMap`, a page with its name and no streets, from one line in
`src/neighborhood/map_areas.gd`. A new neighborhood needs its own table and `.tres`
(tools/build_neighborhood.gd currently reads and writes Whitestone's only). A test fails if a
level scene has neither.

## Development build, Flushing services (FL01)

`src/core/dev_build.gd` gates everything in `src/dev/` (ADR 0047). `BusService`,
`PedestrianDirector`, `AudioZone`, `StorefrontAnchor` and `ArcadeRoom` are described in
ADR 0048; Flushing is built by `tools/build_flushing.gd`.
