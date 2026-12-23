# Multi-Agent Engineering Workflow

How **James**, **ChatGPT**, **Claude Code**, and **Google Antigravity** coordinate on *Thicker Than Blood* using GitHub as the single shared workspace. No external coordination service is used.

Shared instructions live in `AGENTS.md`. Resource policy lives in `.claude/rules/resource-management.md`. Claude-specific wiring lives in `docs/engineering/agent-operations.md`. Antigravity-specific rules live in `.agents/rules/antigravity.md`.

## 1. Roles & Interchangeability

| Role | Primary Ownership |
|---|---|
| **James** | Creative Director, Product Owner, final approval, merge authority |
| **ChatGPT** | Narrative, design, art/music production, technical specs, independent engineering review |
| **Claude Code** | Lead engineering agent, architecture, complex implementation, engineering coordination |
| **Antigravity** | Engineering implementation, automation, testing, tooling, independent review, continuity when Claude is resource-constrained |

Primary ownership is not exclusive: Antigravity and Claude Code are interchangeable engineering resources and hand off work through GitHub branches, PRs, and standardized handoff notes.

## 2. GitHub Coordination Model

GitHub is the source of truth for assignments, ownership, specs, code, and review:

- **Issues (optional/recommended):** One issue per assignment when James or an agent wants explicit tracking before a branch exists. Link specs by repo path (e.g., `docs/VOLKOV_MIND.md`).
- **Branches / Worktrees:** One assignment per branch. Use provider or task prefixes:
  - `claude/<topic>` for Claude Code assignments
  - `antigravity/<topic>` for Antigravity assignments
  - `task-<id>-<topic>` for milestone tasks
  - For concurrent local work on the same machine, use isolated Git worktrees:
    ```sh
    git worktree add ../ttb-<topic> -b antigravity/<topic> origin/main
    ```
- **Pull Requests:** Every assignment produces one PR using `.github/pull_request_template.md`. Include exact test counts and relevant screenshots when visuals change.
- **Recommended Labels (optional, created by James if desired):**
  - Owner: `owner:claude`, `owner:antigravity`, `owner:chatgpt`, `owner:james`
  - Status: `status:ready`, `status:in-progress`, `status:handoff`, `status:review`, `status:blocked`, `status:resource-constrained`

  To create these labels via GitHub CLI (one-time manual step):
  ```sh
  gh label create "owner:claude" --color 5319E7 --description "Owned by Claude Code"
  gh label create "owner:antigravity" --color 1D76DB --description "Owned by Google Antigravity"
  gh label create "owner:chatgpt" --color 0E8A16 --description "Owned by ChatGPT"
  gh label create "owner:james" --color D93F0B --description "Needs James decision or approval"
  gh label create "status:ready" --color C2E0C6 --description "Ready for agent pickup"
  gh label create "status:in-progress" --color FBCA04 --description "Actively being worked"
  gh label create "status:handoff" --color F9D0C4 --description "Ready to transfer between agents"
  gh label create "status:review" --color 0052CC --description "Ready for independent review"
  gh label create "status:blocked" --color B60205 --description "Blocked on decision, asset, or dependency"
  gh label create "status:resource-constrained" --color E99695 --description "Checkpointed due to usage/quota limit"
  ```

## 3. Lifecycle (10 Supported Workflows)

1. **Specification intake (ChatGPT):** Specs, design docs, or review findings are committed to `docs/` or posted on a GitHub issue/PR.
2. **Claiming an assignment (Claude or Antigravity):** Check `docs/PROJECT_STATE.md` and `gh pr list --state open` first. Claim ownership via issue label/comment or draft PR before editing.
3. **Concurrent work:** Independent assignments run on separate branches/worktrees touching non-overlapping files or systems. If two assignments must touch the same file, stack the second PR on the first or serialize them.
4. **Preventing duplicate work:** Never start an assignment that already has an open PR or active `status:in-progress` owner without an explicit `status:handoff` or reassignment from James.
5. **Implementation & validation:** Follow `AGENTS.md` and `docs/CONVENTIONS.md`. Run targeted tests while iterating and the full headless suite once before opening/updating the PR.
6. **Pull request evidence:** Fill out `.github/pull_request_template.md` with spec references, changed files, ADR updates, exact test pass/fail counts, and any manual/visual checks.
7. **Independent review:** ChatGPT or the other engineering provider reviews `git diff <base>...HEAD` against the spec, `docs/CONVENTIONS.md`, and acceptance criteria. Findings are posted directly on the PR.
8. **Human approval:** James approves creative, canon, architectural, and merge decisions. Agents merge only when James says "merge".
9. **Transferring incomplete work:** Commit and push current progress to the branch, post or save a handoff using `docs/engineering/handoff-template.md`, mark `status:handoff`, and name the next recommended owner/action.
10. **Recovery from interruptions or quota exhaustion:** Follow Section 4 below.

## 4. Resource-Constrained Mode & Recovery

Agents do not assume access to another provider's usage telemetry. Use explicit operating modes when James reports usage pressure or an agent approaches its limit:

- Follow the usage thresholds and efficiency rules in `.claude/rules/resource-management.md` (no duplicate policy is maintained here).
- **Checkpoint procedure when stopping mid-assignment:**
  1. Run relevant tests on current changes (do not hide failing tests; record exact failures).
  2. Commit cleanly on the assignment branch (use a clear WIP prefix if tests are incomplete, e.g., `wip: checkpoint save-load serialization`).
  3. Push the branch to `origin` so no work is trapped locally.
  4. Write a handoff following `docs/engineering/handoff-template.md` (in the PR comment/body or `docs/handoffs/<assignment-id>.md`).
  5. Apply `status:handoff` and `status:resource-constrained` (or note it clearly in the PR title/comment if labels are not yet created).
  6. Update `docs/PROJECT_STATE.md` if the blocker/transfer affects active project work.

The incoming agent resumes strictly from the pushed branch, spec references, and handoff record—never from copied conversation transcripts.

## 5. Onboarding Guide (New Agent or Session)

1. Read `AGENTS.md`, then `docs/PROJECT_STATE.md`.
2. Check active work (`gh pr list --state open`) and confirm no other agent owns the assignment.
3. Read only the target specification, its relevant ADRs (`docs/adr/README.md`), and any active handoff (`docs/engineering/handoff-template.md` format).
4. Branch from `origin/main` (after `git fetch origin main`), make scoped changes, run tests, and open a PR.

## 6. Rollback Procedure (Assignment 001)

This integration introduces only documentation and agent-configuration files; it makes no gameplay, asset, CI, or `.claude/` runtime changes.

To roll back completely:
1. Revert the merge commit on a new branch: `git revert -m 1 <merge-commit-sha>`
2. Open a PR for James to approve and merge.
3. If GitHub labels were manually created, optionally delete them with `gh label delete <name>`.
4. Claude Code's pre-existing configuration (`.claude/`, `docs/engineering/agent-operations.md`) remains intact and unaffected.
