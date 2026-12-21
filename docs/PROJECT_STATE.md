# Project state

Short, current snapshot for anyone (human or agent) starting work. Update at milestones:
a PR opened or merged, a blocker found or cleared, a decision made. History lives in git,
the ADRs and the milestone docs, not here.

_Last updated: 2026-12-21._

## Active work

| PR | What | State |
|---|---|---|
| #49 | Save and load, one slot, with Continue on the title (tasks 20, 21) | Open (`task-20-save-load`, author: Claude Code) |
| `antigravity/multi-agent-integration` | Assignment 001: multi-agent engineering integration (`AGENTS.md`, `.agents/`, `.github/`, `docs/engineering/`) | Open, operational/docs only |

_Recently merged:_ #45 (Gantry balance), #46 (Dee → Darius rename), #47 (Claude resource-efficient agent config), #48 (Gantry sims/tests rename update).

## Waiting on James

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
- James writes all dialogue; placeholders elsewhere. "Darius" is now "Darius".

## Next steps

- Milestone 0.1 tasks without a status in `docs/MILESTONE_0_1.md`: 13 pause menu,
  18 quests, 19 substory (needs James), 20 save/load, 21 title Continue, 22 desktop
  export, 23 slice polish. Some table statuses there still say "in review" for work that
  has since merged.
- Milestone 0.2 combat foundation steps 1-7 are done (`docs/MILESTONE_0_2.md`).

## Known gotchas

- Godot is not preinstalled in cloud containers; export templates must be downloaded per
  container.
- `test_encounter`'s loss test can flake when a long simulation runs at the same time.
- A local `origin/main` can be stale: `git fetch origin main` before branching.
