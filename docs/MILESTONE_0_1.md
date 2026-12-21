# Milestone 0.1: Whitestone street vertical slice

## Goal

A complete, playable **10 to 15 minute** experience on a single street in Whitestone
that shows the core identity of Thicker Than Blood, using placeholder assets. Every
pillar appears once, at vertical-slice scope:

| Pillar | In 0.1 | Deferred to later milestones |
|---|---|---|
| Exploration | A small section of one street, NPCs, interaction, doors into two small businesses | Additional neighbourhoods |
| Dialogue | Branching dialogue written by James, driven by story flags | Large dialogue tooling, voice |
| Combat | One complete turn-based encounter: basic attack, one special ability (costs stamina), consumables, victory and defeat | Advanced mechanics, status effects, party management |
| Progression and equipment | Clothing, weapon and accessory slots; data-driven stat modifiers; a handful of items | Extensive catalogues, levelling curves, relationship systems |
| Food and drink | One bodega and one pizzeria selling consumables that restore health and stamina | Business management |
| Shopping for gear | One clothing and gear shop selling equipment | Large catalogues |
| Substories | One short substory: NPC interaction, quest progression, a fight, a reward | Multiple substories |
| Saving | One save slot: player state, inventory, equipment, money, location, quest progress, flags | Multiple slots, autosave |
| Builds | Standalone Windows and macOS builds | Other platforms, store integration |

All story content (characters, dialogue, what happens on the street, the substory's
plot) is written by James. Tasks build the machinery and test it with placeholder text
and placeholder data until his content is ready to drop in.

## Definition of done (from James)

The player should be able to:

1. Walk around a small section of Whitestone.
2. Enter a bodega and purchase food.
3. Speak to an NPC who needs help.
4. Get into a fight.
5. Use food to recover health.
6. Complete the substory and receive a reward.
7. Purchase and equip better clothing.
8. Save, quit and resume playing.

## Acceptance criteria

Each item of the definition of done, made checkable. All must hold on a Windows and a
macOS build.

| DoD | Criteria | Tasks |
|---|---|---|
| 1 | From the title screen, **New Game** starts on the street. The whole street is walkable with keyboard or gamepad; collision and camera behave at every edge. | 1, 2, 3, 21 |
| 2 | A door leads into the bodega (and the pizzeria, and the clothing and gear shop). Buying food deducts money and adds the item; it can't be bought without enough money. Leaving returns the player outside the door. | 4, 5, 6, 14 |
| 3 | Interacting with the NPC opens branching dialogue (James's script); choices set story flags that change later dialogue. | 7, 8, 9 |
| 4 | The substory leads into a turn-based fight: basic attack, one special ability that spends stamina, item use, victory and defeat. | 15, 16, 17 |
| 5 | Food restores health and/or stamina, from the pause menu and during combat, and can't overheal. | 11, 13, 15 |
| 6 | The substory starts from the NPC, advances through its stages, and on completion grants its reward exactly once. | 18, 19 |
| 7 | Better clothing can be bought at the clothing and gear shop, equipped in the clothing slot, and visibly improves stats in the menu. Weapon and accessory slots work the same way. | 12, 13, 14 |
| 8 | **Save**, quit, launch again, **Continue**: location, position, health, stamina, money, inventory, equipment, flags and quest stage are restored exactly. | 20, 21 |

Overall: a playthrough takes roughly 10 to 15 minutes with no blocking bugs, and the
automated suite passes headless with each task's tests included.

## How we work

- One task at a time, in order. Each task is a branch and a pull request with its own
  automated tests, validated (full suite green, manual check where listed) and
  committed before the next starts.
- "Test" means an automated test in `tests/unit/` unless it says manual.
- Content tasks marked **needs James** wait for his writing; the machinery before them
  does not.

## Order of work: the pizzeria loop first (James, 2026-12-16)

Before the map grows, one fully interactive block has to work end to end:

1. Enter a pizzeria.
2. Talk to the guy behind the counter.
3. Buy a slice.
4. Recover HP.
5. Walk back outside.
6. Trigger a street encounter.

Task numbers below stay as they are (the acceptance criteria refer to them), but the
work runs in this order, still one task per branch and pull request:

| Step | Task | Loop step it unlocks |
|---|---|---|
| a | 4 Interaction | all |
| b | 5 `GameState` (money, flags, location) | 3, 5 |
| c | 6 Doors and the **pizzeria interior only** (bodega and clothing shop come later) | 1, 5 |
| d | 7 Dialogue runner, in the format James picks | 2 |
| e | 8 Dialogue box UI | 2 |
| f | 9 NPC actor: the counter guy, with clearly marked placeholder lines | 2 |
| g | 10 Stats and `CharacterState` (HP, stamina) | 4 |
| h | 11 Items and inventory: a slice of pizza | 3, 4 |
| i | 14 Shop, **pizzeria only**: buy a slice from the counter guy | 3 |
| j | 15 Combat rules | 6 |
| k | 16 Combat scene | 6 |
| l | 17 Encounter flow: a street encounter outside the pizzeria, returning to the same spot | 6 |

To make "recover HP" visible before any fight, the loop starts the player below full
health (a test setup, not a story choice). Eating the slice happens from a minimal
"use item" prompt until the pause menu (task 13) exists.

Resolution changed to 640×360 with 32 px tiles and 32×48 characters (James,
2026-12-16; ADR 0004), done before more placeholder art is made. Dynamic lighting,
weather and illustrated dialogue portraits are later work, after the loop.

After the loop: the bodega and clothing shop (rest of 6 and 14), equipment (12),
pause menu (13), quests and the substory (18, 19), saving (20), title screen (21),
builds (22) and polish (23).

Placeholders until James decides: (the pizzeria is Freddy's, 12-66 150th Street,
decided 2026-12-16), all dialogue lines,
the slice's price and healing, and the street encounter's enemy.


### Exploration foundation

| # | Task | Depends on | Done when | Status |
|---|---|---|---|---|
| 1 | Player controller and placeholder test street: 8-direction movement, collision, keyboard + gamepad, camera follow | | Tests: speed on every heading, analog snapping, facing, wall block and slide, world edges, camera wiring. Manual: walk with keyboard and a controller. | **Done** |
| 2 | Tile-based street: placeholder 16 px tileset, ground and building `TileMapLayer`s with collision, replacing the ColorRect ground and block buildings | 1 | Tests: building tiles block the player, ground tiles don't, every building tile has collision. Manual: street reads the same as before. | **Done** |
| 2b | 150th Street blockout: the real two blocks from 12th Road to the Cross Island Parkway, from OpenStreetMap at 1 tile = 2 m; becomes the main scene | 2 | Tests: level wiring, ground walkable, buildings and parkway railing solid, sidewalk and bridge walkable. | **Done** |
| 2c | OSM detail pass: real footprints, parking, parkway interchange, trees, walls, bus stops and bike racks; today's POIs as debug-only labels | 2b | Tests: level wiring, all map detail solid, 150th Street open end to end, walls stop the player, labels follow the debug toggle. | **Done** |
| 3 | Directional walk animation with placeholder frames for **8 directions** (decided), driven by `facing` and moving/idle | 1 | Test: animation matches facing and state in all 8 directions. | **Done** |
| 4 | Interaction: `interact` action, facing probe on the player, `Interactable` Area2D (layer 4) emitting `interacted` | 1 | Tests: interacting while facing an interactable fires once; facing away does not. | **Done, in review** |
| 5 | `GameState` autoload: story flags, money, current location; `changed` signals | | Unit tests for every operation. | **Done, in review** |
| 6 | Doors and scene transitions: a `Door` interactable that loads a level and places the player at a named spawn point; placeholder bodega and pizzeria interiors | 4, 5 | Tests: entering and leaving puts the player at the right spawn in the right level. | **Pizzeria done, in review** (walk-in doors, FFVI-style; bodega and clothing shop later) |

### Dialogue and NPCs

| # | Task | Depends on | Done when | Status |
|---|---|---|---|---|
| 7 | Dialogue data and runner (no UI): lines, choices, flag conditions and effects. Format chosen with James to suit how he writes (ADR 0003) | 5 | Headless tests walk a placeholder dialogue through every branch. | **Done, in review** (plain-text scripts, docs/DIALOGUE_FORMAT.md) |
| 8 | Dialogue box UI: speaker, text, advance, choices; locks movement while open | 4, 7 | Test: player can't move during dialogue. Manual: keyboard and gamepad. | **Done, in review** (manual check comes with the counter guy, task 9) |
| 9 | NPC actor: body on layer 3 plus an Interactable that starts a dialogue Resource and turns to face the player | 4, 8 | Tests: NPC blocks movement; interacting starts its dialogue. | **Done, in review** (the counter guy, placeholder lines) |

### Characters, items and equipment

| # | Task | Depends on | Done when | Status |
|---|---|---|---|---|
| 10 | Stats: `StatBlock` (health, stamina, attack, defense, speed), `CharacterData`, a runtime `CharacterState` with current health and stamina | | Unit tests for damage, healing and stamina clamping. | **Done, in review** |
| 11 | Items and inventory: `ItemData` (consumables restoring health and/or stamina), `Inventory` with stack counts | 10 | Unit tests: add, remove, use, can't use at full health, can't go below zero. | **Done, in review** |
| 12 | Equipment: `EquipmentData` with clothing, weapon and accessory slots and stat modifiers; equip and unequip on `CharacterState` | 10, 11 | Unit tests for totals with and without gear; a test validates every `.tres` in `data/`. | **Done, in review** (`EquipmentData` extends `ItemData`, so shops and the bag carry it; `Inventory.equip` swaps through the bag) |
| 13 | Pause menu: status (health, stamina, stats, money), inventory with item use, equipment screen | 8, 11, 12 | Test: using a consumable from the menu restores stats. Manual: navigate with keyboard and gamepad. | |
| 14 | Shops: `ShopData` (stock and prices), shop UI; three shops with placeholder stock: the bodega and pizzeria (food and drink) and a clothing and gear shop (equipment) | 6, 9, 11, 13 | Tests: buying deducts money and adds the item; can't buy without enough money. | **Done, in review** (pizzeria, bodega at the 7-Eleven's spot, clothing and gear shop at the Jumbo 99 Cent spot; the item menu also equips gear and shows stats) |

### Combat

| # | Task | Depends on | Done when | Status |
|---|---|---|---|---|
| 15 | Combat rules (no UI): turn order by speed, basic attack, one special ability costing stamina, item use, enemy AI picking actions, victory and defeat | 10, 11 | Headless tests run scripted battles to victory and to defeat. | **Done, in review** (`src/combat/`: `Battle`, `Combatant`, `BattleAction`, `AbilityData`; placeholder enemy in `data/enemies/`) |
| 16 | Combat scene: command menu, placeholder combatants, health and stamina bars, action feedback | 15 | Manual: complete a fight with keyboard and gamepad. Test: scene reports the result signal. | **Done, in review** (`src/combat/combat_scene.tscn`; run it on its own to fight the placeholder enemy) |
| 17 | Encounter flow: start from exploration with an `EncounterData`, return to the same spot; rewards (money, items) on victory; defeat leads to retry or reload | 6, 16 | Tests: position, flags and inventory survive the round trip; rewards are granted once. | **Done, in review** (placeholder enemy outside the pizzeria after talking to the counter guy; $5.00 + Spark Cola; defeat → game over → placeholder title, now the main scene) |

### Substory, saving, builds

| # | Task | Depends on | Done when | Status |
|---|---|---|---|---|
| 18 | Quests: `QuestData` (stages, start condition, reward), quest progress in `GameState`, a minimal quest log in the pause menu | 5, 13 | Unit tests: start, advance, complete, reward once. | |
| 19 | The substory: James's NPCs, dialogue and encounter wired together on the street | 9, 14, 17, 18 | Manual: play it start to finish. Test: scripted run reaches completion. **Needs James.** | In review: Substory #01 Pinche Gato (ADR 0026, `tests/unit/test_pinche_gato.gd`) |
| 20 | Save and load, one slot: location, position, health, stamina, money, inventory, equipment, flags, quest stages | 5, 12, 18 | Round-trip test compares the full state; a corrupt or missing file is handled. | **Done, in review** (`SaveGame`, ADR 0025; item menu "Save game" row) |
| 21 | Title screen: New Game, Continue (only if a save exists), Quit | 20 | Manual: both paths start correctly. | **Done, in review** (Continue row first on the title, only when a save exists) |
| 22 | Desktop export: Windows and macOS presets and a documented build command; builds launch and reach the title screen | 21 | Manual: run both builds. See limitations on macOS signing. | |
| 23 | Slice polish: full playthrough, pacing to 10 to 15 minutes, bug fixes, placeholder audio | all | Slice acceptance criteria above all pass. | |

## Decided

- **Sprites face 8 directions** (James, 2026-12-16).
- **Clothing is sold in its own clothing and gear shop** (James, 2026-12-16). Which
  storefront on 150th Street it occupies is still to be chosen.
- **2D top-down, north up, FFVI-style building fronts** (James, 2026-12-16).

## Open decisions

- **Dialogue format** (before task 7): what James finds fastest to write in.
- **Defeat handling: decided** (James, 2026-12-16): a game over screen, then back to the title. A placeholder title screen comes with task 17.
- **macOS distribution** (before task 22): unsigned builds need a right-click → Open
  on first launch; signing and notarisation need an Apple Developer account.
