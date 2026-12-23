# Project state

Short, current snapshot for anyone (human or agent) starting work. Update at milestones:
a PR opened or merged, a blocker found or cleared, a decision made. History lives in git,
the ADRs and the milestone docs, not here.

_Last updated: 2026-12-23._

## Active work

| PR | What | State |
|---|---|---|
| #49, #52, #54, #56 | Save/load, Pinche Gato, playtests 01-04; stacked in that order | Open. **Do not merge until James has played them.** |
| World's Borough (branch `claude/project-thread-yztb0d`) | Exploration framework, world checker, gamepad end-to-end tests (ADR 0031); stacked on #56 | Open. **Do not merge until James approves.** |
| Fit & Finish (branch `claude/project-thread-ovy0wa`) | Polish sprint over all current content; register and asset list in `docs/polish/FIT_AND_FINISH.md`; stacked on World's Borough | Open. **Do not merge until James approves.** |
| #50 | Combat on an ATB clock (Wait/Active) | Open. **Do not merge until James has played it.** |
| #51 | Multi-agent engineering integration (Antigravity, Claude, ChatGPT) | Open |

Recently merged: #45 (Gantry balance), #46 (Dee renamed Darius), #47, #48, #53, #55 (macOS release script).

## Waiting on James

- World's Borough: approve the neighborhood boundaries (docs/STORY_BIBLE.md, "Established map") before grayboxes. Answered 2026-12-23: arrival moved to the corner of 150th and 12th Rd; "Enter" door prompts stay.
- Playtest 04 (PR 56): replay the signed build; flagged narration in `pinche_gato_pippo.txt`; art in `docs/ART_REQUEST.md`.
- Play the ATB build (#50).
- Playtest 02: sidestory scripts; art in `docs/MISSING_ASSETS.md`; bus route numbers.
- Gantry balance (merged in #45): Movement I length for coordinated play, what exactly
  "Busiest Woman in Queens" requires, HUD window count.
- Combat evaluation (`docs/COMBAT_EVALUATION.md`): Movement I length, counterplay barely
  moving win rate, status abbreviations clipping. Findings only; no rebalancing without him.
- Substory #01 review: play it start to finish. Open naming questions: script says "12th Avenue" (built as 12th Road), "Jimmy's Pizza" and "Corpodega" (built on the existing pizzeria and bodega).
- macOS release: `tools/macos/release.sh` exports, signs and notarizes. Needs a Developer ID
  Application certificate, the Godot 4.8 export templates and the `ttb-notary` keychain profile.
  First full run passed Gatekeeper on 2026-12-21.

## Important decisions (pointers)

- Playtest 04 (James): marked front door, Alex can be talked to before a tape, drawer line on entry, Ettore asks for the plates, walk-off played at Jimmy's, plates line and tape hint approved, portraits per conversation (ADR 0030). Sitting frames are derived stopgaps (`tools/make_sit.gd`).
- Playtest 03 (James): Alex fights beside Sergio in the street and driveway fights; driveway
  enemies retuned halfway between the solo and two-brother fight (attack 13, HP 50). The
  Adler B32 is Alex's car (2002 driving), the Takeda RZ-180 S is Sergio's.
- A new game starts at full HP (James, playtest 02).
- Map scale (James, playtest 02): characters 1.25x, vehicles 1.6x, ADR 0028. Derived N/S walks approved.
- Playtest 03 (same branch): title drum opening (revert: clear `title_render`), house cue in the 2002 kitchen, 1990 N/S walks, hockey ball outline and ring, map button in every walkable scene. Awaiting James's replay.
- Engine, rendering, structure: ADRs 0001-0009. Combat: ADRs 0010-0016, 0021-0023,
  authority `docs/COMBAT_DESIGN.md`. Progression, economy, side stories, challenges:
  ADRs 0017-0020. Interact prompt: ADR 0024.
- Losing a fight is game over, back to the title.
- James writes all dialogue; placeholders elsewhere. "Dee" is now "Darius".

## Next steps

- Milestone 0.1 tasks without a status in `docs/MILESTONE_0_1.md`: 13 pause menu and
  18 quests (the item menu already shows stats, gear, quests, challenges and relationships;
  only a formal close-out is left), 19 substory (needs James), 22 desktop export, 23 slice
  polish. 20 save/load and 21 title Continue are in review (ADR 0025). Some table statuses there still say "in review" for work that
  has since merged.
- Milestone 0.2 combat foundation steps 1-7 are done (`docs/MILESTONE_0_2.md`).

## Known gotchas

- The full suite takes well over 15 minutes serially; use `tools/run_tests_parallel.sh`. The walked prologue files are timed and run alone.
- `tools/validate_world.gd` checks every neighborhood's exits, spawns and reachability.

- Godot is not preinstalled in cloud containers; export templates must be downloaded per
  container.
- `test_encounter`'s loss test can flake when a long simulation runs at the same time.
- A local `origin/main` can be stale: `git fetch origin main` before branching.
