# Operation Silent Night: sprint report (2026-12-25)

Built on the friends-and-family candidate (PR 72), which was still unmerged. Merging this
brings that commit with it.

## Implemented

- **World.** Drive destinations are files in `data/travel/`; the menu builds itself from them
  (ADR 0042). Access rules are short data strings (flag, side story, party member, level) used
  by destinations, street tables, doors and side stories. Each neighborhood keeps state in
  `hood_<id>_*` flags and counts visits. A new area needs its street table, its scenes and one
  travel file, and no code.
- **Side stories** (ADR 0043). `StageZone` (discovery), optional objectives, `~ do fight_<id>`,
  `~ do meal`, data prerequisites. Two development-only test stories. Pinche Gato's scripts are
  unchanged; its meow now uses `StageZone`.
- **Saves** (ADR 0044). A backup of the previous save, fallback when the file is damaged,
  unreadable or newer files copied aside before anything overwrites them, and a save whose map
  no longer exists loads at the Whitestone arrival point. Save version stays 2.
- **Developer tools**, debug builds only: F2 (or hold both sticks in) for teleport, flags,
  side stories, party, inventory, fights, collision view and the save file (`DEV_TOOLS.md`).
- **Combat lab.** Headless simulations from scenario files (`tools/ttb.sh sim run`), plus
  level, HP, SP and seed rows in the interactive lab (`COMBAT_LAB_REPORT.md`).
- **Exploration.** Shops and the apartment are framed in black instead of engine grey.
  Audit findings are in `SPRINT_AUDIT.md`.

## Verified (automated, headless Godot 4.8, Linux)

- Full suite before the sprint: 94 files, 1077 passed, 0 failed. The two timed prologue
  walkthroughs were not part of that figure: one stalled under load.
- Full suite on the merged work: 1152 passed, 0 failed, no script errors, prologue
  walkthroughs included. `test_resource_refs.gd` was added afterwards and passes on its own.
- `tools/ttb.sh validate`: exit 0. `tools/validate_world.gd`: 0 problems in all seven areas.
- All controller input in the tests is simulated.

## Not verified, needs a person

- A physical controller, including the both-sticks chord for the tools menu.
- The macOS build launching and running on a Mac.
- Audio by ear, collision feel, whether doors read as doors.
- Active mode battles (simulations run Wait mode only).

## Still broken or rough

- The prologue back-door walkthrough test can stall when the machine is busy.
- The results screen says "LB/RB" to keyboard players.
- There is no way to bench or remove a party member (nothing like it exists yet).
- The tools menu changes the live game; saving afterwards writes those changes. Fights won
  from it count.
- `tools/build_queens_venues.gd` still fails on `ROOM_LOOKS` (older than this sprint).
- `tools/build_neighborhood.gd` and `tools/whitestone/` still assume Whitestone's file names.
  The Queens table builder does not, so use that one for the next area.

## Decisions deferred to James

1. The new title screen line for a damaged save: "Your saved game can't be read. A copy will
   be kept." Keep, reword or drop.
2. Black around small rooms: keep, or give those rooms art there.
3. Combat: every simulated story fight is a win, `pizzeria_street` often ends before the enemy
   acts, and SP is nearly spent after one fight. Proposals are in the lab report; nothing changed.
4. ADRs 0042 to 0044 are Proposed.

## Changelog

- New: developer tools menu, encounter simulator, data-driven travel, side-story pieces,
  save protection.
- Changed: small rooms have a black surround; interactive combat lab has four more rows.
- No dialogue, art, music or combat numbers changed.

## Recommended playtest route

1. New Game, play the prologue through to the 2002 street.
2. Jimmy's Pizza, both street fights, Mrs. Russo's story start to lunch.
3. Save halfway through her story, quit, Continue.
4. Press F2: teleport to Astoria, then drive home from the car.
5. Drive to "somewhere else in Queens" from 14th Avenue and check the menu.
6. F2, Side stories, load the test stories and run the errand.

## Art requirements

Nothing new was needed by this sprint's systems. Outstanding requests are unchanged and listed
in `ART_REQUEST.md` and `MISSING_ASSETS.md`; the most visible is still the red placeholder
enemy in the first street fight.

## Recommended next sprint

Build one Queens area fully (Astoria is the natural pick): its people and dialogue from James,
one shop with prices, one side story on the new pieces, and its art. That tests whether the
next neighborhood is in fact cheaper than Whitestone was.
