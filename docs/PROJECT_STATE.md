# Project state

Short, current snapshot for anyone (human or agent) starting work. Update at milestones:
a PR opened or merged, a blocker found or cleared, a decision made. History lives in git,
the ADRs and the milestone docs, not here.

_Last updated: 2026-12-21 (ATB migration)._

## Active work

| PR | What | State |
|---|---|---|
| #45 | Gantry Plaza balance pass (Volkov), report in `docs/GANTRY_BALANCE.md` on its branch | Open. **Do not merge until James has played the encounter.** |
| #46 | Rename Dee to Darius everywhere | Open, ready for James's review |
| ATB PR (`claude/project-thread-lomiw6`) | Combat moves to an ATB clock (ADR 0025): Wait/Active, gauges, charges, interruptions, Darius/Alex/Tina/Sergio ATB mechanics, Volkov reads interruptions; sims in `docs/ATB_BALANCE.md` | Open. **Do not merge until James has played it** (build `builds/2026-12-21-atb/`). |

## Waiting on James

- ATB PR: play Wait and Active; options screen for mode/speed (none exists yet); the
  open design list in the PR (Darius 56% of Gantry damage, competent/basic above
  target, Movement I still short, which moves charge, Busiest Woman conditions).

- Gantry balance (PR 45): Movement I length for coordinated play, what exactly "Busiest
  Woman in Queens" requires, HUD window count.
- Combat evaluation (`docs/COMBAT_EVALUATION.md`): Movement I length, counterplay barely
  moving win rate, status abbreviations clipping. Findings only; no rebalancing without him.
- Milestone 0.1 task 19 (the substory) needs his NPCs and dialogue.
- macOS distribution/signing (before 0.1 task 22).

## Important decisions (pointers)

- Engine, rendering, structure: ADRs 0001-0009. Combat: ADRs 0010-0016, 0021-0023,
  authority `docs/COMBAT_DESIGN.md`. Progression, economy, side stories, challenges:
  ADRs 0017-0020. Interact prompt: ADR 0024.
- Losing a fight is game over, back to the title.
- James writes all dialogue; placeholders elsewhere. "Dee" is now "Darius".

## Next steps

- Milestone 0.1 tasks without a status in `docs/MILESTONE_0_1.md`: 13 pause menu,
  18 quests, 19 substory (needs James), 20 save/load, 21 title Continue, 22 desktop
  export, 23 slice polish. Some table statuses there still say "in review" for work that
  has since merged.
- Milestone 0.2 combat foundation steps 1-7 are done (`docs/MILESTONE_0_2.md`).
- Combat is ATB (ADR 0025): tests and sims run Wait mode with instant decisions
  (`Battle.realtime` off); a charged move lands later, so a test that needs its result
  must step the fight (see `_landed` in `tests/unit/test_kits.gd`).

## Known gotchas

- Godot is not preinstalled in cloud containers; export templates must be downloaded per
  container.
- `test_encounter`'s loss test can flake when a long simulation runs at the same time.
- The test runner counts assertion failures only: grep the log for `SCRIPT ERROR` too.
- A local `origin/main` can be stale: `git fetch origin main` before branching.
