# Project state

Short, current snapshot for anyone (human or agent) starting work. Update at milestones:
a PR opened or merged, a blocker found or cleared, a decision made. History lives in git,
the ADRs and the milestone docs, not here.

_Last updated: 2026-12-23._

## Production toolchain sprint (2026-12-23)

Entry point `docs/production/README.md`; `tools/ttb.sh check` before committing. Merge #63
first, the others are stacked on it.

| PR | What |
|---|---|
| #63 | Entry point, OBS, Logic, contributor docs (ADR 0033) |
| #61 | Aseprite pipeline and Sergio walk proposal (ADR 0034). Waiting on James: the walk (`docs/images/sergio_walk_comparison.gif`); diagonals need a second painted stride |
| #60 | QGIS reference: `source/geo/`, `tools/data/geo/` (ADR 0035). Streets are Census 2002, land use is today's parcels |
| #62 | LDtk evaluation (ADR 0036, proposed). No playable map moved; the map screen's ground is now drawn from the LDtk layout (James). Recommends hybrid for new neighborhoods. Waiting on James |

## Active work

| PR | What | State |
|---|---|---|
| #50 | Combat on an ATB clock (Wait/Active) | Open. **Do not merge until James has played it.** |
| #51 | Multi-agent engineering integration (Antigravity, Claude, ChatGPT) | Open |
| #57 | World's Borough: exploration framework, world checker (ADR 0031), graybox shells of the six other areas (ADR 0032, map button on the title screen, debug builds) | Open. **Do not merge until James approves.** |
| #58 | Fit & Finish: polish and QA pass, pause menu; register and asset list in `docs/polish/FIT_AND_FINISH.md`; stacked on #57 | Open. **Do not merge until James approves.** |

Recently merged: #56 (with #49 save/load, #52 Pinche Gato, #54 playtest 01; Whitestone
playtests 02 to 04), #55 (macOS release script), #53, #45 to #48.

## Waiting on James

- World's Borough: James approved the boundaries (docs/STORY_BIBLE.md, "Established map") 2026-12-23; grayboxes built. Next: James walks them and says which area to build first. Also answered that day: arrive at the corner of 150th and 12th Rd; "Enter" door prompts stay.
- Play the ATB build (#50).
- Whitestone: flagged narration in `pinche_gato_pippo.txt`; art in `docs/ART_REQUEST.md` and
  `docs/MISSING_ASSETS.md`; sidestory scripts; bus route numbers.
- Substory #01 naming: the script says "12th Avenue" (built as 12th Road), "Jimmy's Pizza" and
  "Corpodega" (built on the existing pizzeria and bodega).
- Gantry balance (merged in #45): Movement I length for coordinated play, what exactly
  "Busiest Woman in Queens" requires, HUD window count.
- Combat evaluation (`docs/COMBAT_EVALUATION.md`): Movement I length, counterplay barely
  moving win rate, status abbreviations clipping. Findings only; no rebalancing without him.
- macOS release: `tools/macos/release.sh` exports, signs and notarizes. Needs a Developer ID
  Application certificate, the Godot 4.8 export templates and the `ttb-notary` keychain profile.

## Important decisions (pointers)

- Playtest 04 (James): marked front door, Alex can be talked to before a tape, drawer line on entry, Ettore asks for the plates, walk-off played at Jimmy's, plates line and tape hint approved, portraits per conversation (ADR 0030). Sitting frames are derived stopgaps (`tools/make_sit.gd`).
- Playtest 03 (James): Alex fights beside Sergio in the street and driveway fights; driveway
  enemies retuned halfway between the solo and two-brother fight (attack 13, HP 50). The
  Adler B32 is Alex's car (2002 driving), the Majima RZ-180 S is Sergio's.
- A new game starts at full HP (James, playtest 02).
- Map scale (James, playtest 02): characters 1.25x, vehicles 1.6x, ADR 0028. Derived N/S walks approved.
- Playtest 03 (same branch): title drum opening (revert: clear `title_render`), house cue in the 2002 kitchen, 1990 N/S walks, hockey ball outline and ring, map button in every walkable scene. Replayed and merged.
- Engine, rendering, structure: ADRs 0001-0009. Combat: ADRs 0010-0016, 0021-0023,
  authority `docs/COMBAT_DESIGN.md`. Progression, economy, side stories, challenges:
  ADRs 0017-0020. Interact prompt: ADR 0024.
- Losing a fight is game over, back to the title.
- James writes all dialogue; placeholders elsewhere. "Dee" is now "Darius".

## Next steps

- Milestone 0.1: tasks 19-21 are merged. Without a status in `docs/MILESTONE_0_1.md`:
  13 pause menu, 18 quests, 22 desktop export, 23 slice polish. Some table statuses there
  still say "in review" for work that has since merged.
- Milestone 0.2 combat foundation steps 1-7 are done (`docs/MILESTONE_0_2.md`).

## Known gotchas

- The full suite takes well over 15 minutes serially; use `tools/run_tests_parallel.sh`. The walked prologue files are timed and run alone.
- `tools/validate_world.gd` checks every neighborhood's exits, spawns and reachability.

- Godot is not preinstalled in cloud containers; export templates must be downloaded per
  container.
- `test_encounter`'s loss test can flake when a long simulation runs at the same time.
- A local `origin/main` can be stale: `git fetch origin main` before branching.
- CI (`.github/workflows/tests.yml`): draft PRs get the script check only; ready PRs run the full suite. The test runner exits 0 when a test file fails to load, so CI also greps the log.
