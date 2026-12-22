# Project state

Short, current snapshot for anyone (human or agent) starting work. Update at milestones:
a PR opened or merged, a blocker found or cleared, a decision made. History lives in git,
the ADRs and the milestone docs, not here.

_Last updated: 2026-12-22._

## Active work

| PR | What | State |
|---|---|---|
| #45 | Gantry Plaza balance pass (Volkov), report in `docs/GANTRY_BALANCE.md` on its branch | Open. **Do not merge until James has played the encounter.** |
| #46 | Rename Darius to Darius everywhere | Open, ready for James's review |
| substory PR | Substory #01 Pinche Gato (task 19), stacked on #49, ADR 0026 | Open. **Do not merge until James has played it.** |
| playtest 01 PR | Whitestone playtest 01: the 1990 errand is legible; stacked on the substory PR | Open. **Do not merge until James has replayed it.** |
| playtest 02 (branch `claude/project-thread-88zik2`) | Whitestone playtest 02. Phase 2 (streets joined up, neighborhood map, signs, bus stops, building repair) is built, ADR 0027; input tested with simulated events only | In progress. **Do not merge until James has replayed it.** |
| this PR | Resource-efficient agent configuration (`.claude/`, this file) | Open, operational only |

## Waiting on James

- Playtest 04 (PR 56): replay the signed build; approve the suggested plates line (`prologue_7_twelve_years.txt`) and the tape hint; flagged narration in `pinche_gato_pippo.txt`; art in `docs/ART_REQUEST.md`.
- Playtest 02: sidestory scripts; art in `docs/MISSING_ASSETS.md`; bus route numbers.
- Gantry balance (PR 45): Movement I length for coordinated play, what exactly "Busiest
  Woman in Queens" requires, HUD window count.
- Combat evaluation (`docs/COMBAT_EVALUATION.md`): Movement I length, counterplay barely
  moving win rate, status abbreviations clipping. Findings only; no rebalancing without him.
- Substory #01 review: play it start to finish. Open naming questions: script says "12th Avenue" (built as 12th Road), "Jimmy's Pizza" and "Corpodega" (built on the existing pizzeria and bodega).
- macOS distribution/signing (before 0.1 task 22).

## Important decisions (pointers)

- Playtest 04 (James): marked front door, Alex can be talked to before a tape, drawer line on entry, Ettore asks for the plates, walk-off played at Jimmy's, portraits per conversation (ADR 0030). Sitting frames are derived stopgaps (`tools/make_sit.gd`).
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
- James writes all dialogue; placeholders elsewhere. "Darius" is now "Darius".

## Next steps

- Milestone 0.1 tasks without a status in `docs/MILESTONE_0_1.md`: 13 pause menu and
  18 quests (the item menu already shows stats, gear, quests, challenges and relationships;
  only a formal close-out is left), 19 substory (needs James), 22 desktop export, 23 slice
  polish. 20 save/load and 21 title Continue are in review (ADR 0025). Some table statuses there still say "in review" for work that
  has since merged.
- Milestone 0.2 combat foundation steps 1-7 are done (`docs/MILESTONE_0_2.md`).

## Known gotchas

- Godot is not preinstalled in cloud containers; export templates must be downloaded per
  container.
- `test_encounter`'s loss test can flake when a long simulation runs at the same time.
- A local `origin/main` can be stale: `git fetch origin main` before branching.
