# Project state

Short, current snapshot for anyone (human or agent) starting work. Update at milestones:
a PR opened or merged, a blocker found or cleared, a decision made. History lives in git,
the ADRs and the milestone docs, not here.

_Last updated: 2026-12-21._

## Active work

| PR | What | State |
|---|---|---|
| #49 | Save and load, one slot, Continue on the title (tasks 20, 21) | Open |
| #50 | Combat on an ATB clock (Wait/Active) | Open. **Do not merge until James has played it.** |
| #51 | Multi-agent engineering integration (Antigravity, Claude, ChatGPT) | Open |
| #52 | Substory #01, Pinche Gato (task 19); stacked on #49 | Open |
| this PR | Agent docs for Sonnet 5.6 and Opus 5.6 | Open, operational only |

Recently merged: #45 (Gantry balance), #46 (Dee renamed Darius), #47 (resource policy), #48.

## Waiting on James

- Play the ATB build (#50).
- Gantry balance (merged in #45): Movement I length for coordinated play, what exactly
  "Busiest Woman in Queens" requires, HUD window count.
- Combat evaluation (`docs/COMBAT_EVALUATION.md`): Movement I length, counterplay barely
  moving win rate, status abbreviations clipping. Findings only; no rebalancing without him.
- macOS release: `tools/macos/release.sh` exports, signs and notarizes. Needs a Developer ID
  Application certificate, the Godot 4.8 export templates and the `ttb-notary` keychain profile.
  First full run passed Gatekeeper on 2026-12-21.

## Important decisions (pointers)

- Engine, rendering, structure: ADRs 0001-0009. Combat: ADRs 0010-0016, 0021-0023,
  authority `docs/COMBAT_DESIGN.md`. Progression, economy, side stories, challenges:
  ADRs 0017-0020. Interact prompt: ADR 0024.
- Losing a fight is game over, back to the title.
- James writes all dialogue; placeholders elsewhere. "Dee" is now "Darius".

## Next steps

- Milestone 0.1: tasks 19-21 are in open PRs (#49, #52). Without a status in
  `docs/MILESTONE_0_1.md`: 13 pause menu, 18 quests, 22 desktop export, 23 slice polish.
  Some table statuses there still say "in review" for work that has since merged.
- Milestone 0.2 combat foundation steps 1-7 are done (`docs/MILESTONE_0_2.md`).

## Known gotchas

- Godot is not preinstalled in cloud containers; export templates must be downloaded per
  container.
- `test_encounter`'s loss test can flake when a long simulation runs at the same time.
- A local `origin/main` can be stale: `git fetch origin main` before branching.
