# Resource management (standing policy, James 2026-12-21; models updated for 5.6 the same day)

Resource efficiency is an engineering requirement. Target: at least 50% less usage than
the 2026-12 baseline (about 31% of the weekly allowance in 28 hours) for comparable work,
with no loss of quality, test coverage or velocity. Optimize waste, never necessary work.
This policy is James's standing authorization: choose models and use the subagents below
without asking him.

## Model routing

Use the cheapest model that will do the task reliably. Current models: Sonnet 5.6, Opus 5.6,
Haiku 5.5 (per-token, Opus costs about twice Sonnet, and Sonnet about twenty times Haiku).

| Work | Model | Agent |
|---|---|---|
| Coordination, orchestration | Sonnet 5.6 | main session (project/thread default) |
| Architecture, systems design, critical architectural review | Opus 5.6 | `systems-architect` |
| Complex combat engineering, difficult systemic debugging | Opus 5.6 | `systems-engineer` |
| Routine implementation, content/asset integration, UI | Sonnet 5.6 | `implementer` |
| QA, regression testing, routine code review | Sonnet 5.6 | `qa-reviewer` |
| Mechanical documentation | Haiku 5.5 | `doc-writer` |
| Simple read-only discovery | Haiku 5.5 | `Explore` |

Opus is justified for: ATB/turn-timeline architecture, combat scheduling and timing,
Darius's speed/initiative identity, firearms and their systemic interactions, adaptive enemy
intelligence, Viktor Volkov's learning, telegraphs and phases, boss encounter architecture,
save-state integrity, narrative branching and persistent state, hard cross-system balance,
significant refactors.

Sonnet is enough for: implementing approved briefs, dialogue integration, shop and
restaurant inventories, item and equipment data, neighborhood building, asset placement,
sprite and portrait integration, routine UI, regression tests, established patterns,
mechanical doc updates.

Escalate to Opus when architecture is genuinely uncertain, several interconnected systems
must change together, a bug survives one reasonable attempt, a wrong answer is costly, or
deeper reasoning clearly improves the result. Do not retry a failing approach on a cheaper
model more than once; escalate instead.

De-escalate once the design is settled, requirements are clear, or the remaining work is
mechanical, testing, documentation or content integration. Typical split: Opus designs
(a short written plan with acceptance criteria), Sonnet implements and validates. Don't
keep an Opus agent running because it started the task.

Effort: Sonnet 5.6 and Opus 5.6 default to `medium`. Leave it there. Raise it to `high` for one
hard call (the Agent tool's `effort` argument) when a medium attempt fell short or a wrong
answer would be costly; don't raise it project-wide.

## Delegation

- Do small, isolated tasks directly; a subagent costs a cold start and re-reads context.
- Delegate only with a bounded brief: goal, the specific files/sections to read, constraints,
  acceptance criteria, and what to report. Never paste the whole master brief or story bible;
  point to file paths and headings.
- Subagents reply with a concise summary (what changed, files, test result, open issues),
  not transcripts. Don't forward full transcripts onward.
- Batch related mechanical changes into one assignment. Parallelize only genuinely
  independent work. No overlapping responsibilities, no supervisor agents, no agent-to-agent
  loops, one review pass per change (not several reviewers on the same diff).
- An agent is finished when its assignment is; don't keep it for unrelated work.

## Context

- The repository is the persistent memory. Keep `docs/PROJECT_STATE.md` current at
  milestones (PR opened/merged, blocker found or cleared, decision made), not per action.
- Read the files a task needs; use targeted grep/glob and line ranges for large docs
  (`COMBAT_DESIGN.md`, `STORY_BIBLE.md`). Don't re-read unchanged files or scan the repo.
- Run the full test suite once per validated change; while fixing, re-run only the failing
  tests. Prefer text logs over screenshots; take screenshots only when the visual result is
  the deliverable or a reviewer needs it.
- Long simulations and renders run once with output saved to a file; read the summary, not
  the whole log.
- One task per thread/session. Start a fresh thread for new, unrelated work instead of
  waking an idle long thread (it re-reads its whole history once its cache has expired).
  Compact at milestones; never drop context needed for correctness or canon.

## Usage awareness

Interpret weekly use relative to the time left before reset; apply the same idea to the
five-hour window.

| Weekly use | Mode |
|---|---|
| 0-50% | Normal efficient operation |
| 50-70% | Scrutinize expensive operations (Opus, big sims, renders, parallel agents) |
| 70-85% | Conservation: Opus only for the justified list above, no optional polish |
| 85-95% | Critical-path work only |
| 95-100% | Preserve state (commit, push, update PROJECT_STATE) and prepare for reset |

Sustainable target: 85% of the weekly allowance or less. Sessions here have no reliable
usage telemetry: never invent figures, never build telemetry workarounds, don't ask James to
check usage. Use figures he volunteers; otherwise apply these practices all the time and keep
state committed so work resumes cleanly after a limit.

## Guardrails

Saving resources never justifies skipping or weakening tests or acceptance criteria,
hiding incomplete work or new technical debt, removing functionality, changing approved
game design or canon, bypassing approvals, merging unverified work, or misreporting results.
Use Opus when Opus is genuinely required.
