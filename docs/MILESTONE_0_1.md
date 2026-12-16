# Milestone 0.1: Whitestone street vertical slice

Goal: a small playable slice on a single street in Whitestone that proves the core
loop with placeholder assets.

**Open scope question.** The brief names exploration, turn-based combat, progression,
equipment, branching dialogue and substories as game pillars, but not which of them
0.1 must show. Tasks 1 to 8 are the exploration and dialogue core and are almost
certainly needed. Tasks 9 to 15 are candidates; please mark which are in scope.
All story content (characters, lines, what happens on the street) is written by
James, the game's writer; tasks below only build the machinery and use placeholder text.

Each task is one branch / pull request, has its own tests and can be reviewed on its
own. "Test" means an automated test in `tests/unit/` unless it says manual.

| # | Task | Depends on | Done when | Status |
|---|---|---|---|---|
| 1 | Player controller and placeholder test street: 8-direction movement, collision, keyboard + gamepad, camera follow | none | Tests cover speed on every heading, analog snapping, facing, wall blocking and sliding, world edges, camera wiring. Manual: walk the street with keyboard and a controller. | **Done, in review** |
| 2 | Tile-based street blockout: `TileMapLayer` with a placeholder 16 px tileset and a physics layer, replacing the ColorRect ground and block buildings where it makes sense | 1 | Test: player is blocked by a solid tile. Manual: street reads the same as before. | |
| 3 | Directional walk animation: `AnimatedSprite2D` driven by `facing` and moving/idle, placeholder frames | 1 | Test: animation name matches facing and state for all 8 directions. Needs a decision: 4- or 8-direction sprites. | |
| 4 | Interaction: `interact` action, a facing probe on the player, an `Interactable` Area2D on layer 4 that emits `interacted` | 1 | Tests: interacting while facing an interactable fires once; facing away does not. | |
| 5 | `GameState` autoload with in-memory story flags (get, set, has, `flag_changed` signal) | none | Unit tests for flag operations. | |
| 6 | Dialogue data and runner (no UI): Resources per DATA_SCHEMAS, a runner that advances lines, offers choices, checks and sets flags | 5 | Headless tests walk a placeholder dialogue through each branch. Needs the tooling decision in ADR 0003 first, chosen to fit how James writes. | |
| 7 | Dialogue box UI: shows speaker and text, advances on input, lists choices, locks player movement while open | 4, 6 | Test: player can't move while dialogue is open. Manual: read a placeholder conversation with keyboard and gamepad. | |
| 8 | NPC actor: static body on layer 3 with an Interactable that starts a dialogue Resource and turns to face the player | 4, 7 | Test: NPC blocks movement; interacting starts its dialogue. | |
| 9 | Stats and equipment data: `StatBlock`, `CharacterData`, `EquipmentData`, derived-stat functions | none | Unit tests for stat totals; a test validates every `.tres` in `data/`. | candidate |
| 10 | Turn-based combat scene, minimal: one party member vs one placeholder enemy, attack only, win/lose | 9 | Headless test runs a scripted battle to a result. | candidate |
| 11 | Exploration ↔ combat transition: trigger an `EncounterData`, return to the same spot with the result | 10 | Test: player position and flags survive the round trip. | candidate |
| 12 | Equipment menu: equip/unequip changes derived stats | 9 | Test: equipping changes totals; UI manual check. | candidate |
| 13 | Substory hook: `SubstoryData`, availability from flags, stage tracking in `GameState` | 5 | Unit tests with a placeholder substory. | candidate |
| 14 | Save and load of `GameState` and player position | 5 | Round-trip test. | candidate |
| 15 | Desktop export presets and a smoke-tested build | any | Build launches and reaches the street. | candidate |

Suggested order: 1, 2, 4, 5, 6, 7, 8, then the chosen candidates. Task 3 can happen
whenever placeholder sprites exist.
