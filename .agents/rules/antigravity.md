---
description: Antigravity-specific workspace rules for Thicker Than Blood. Defers shared project canon, safety rules, and engineering standards to AGENTS.md.
---

# Antigravity Workspace Rules

Follow root `AGENTS.md` for all project facts, non-negotiable rules, commands, and definitions of completion. This file contains only Antigravity-specific configuration.

## Resource & Model Routing

Apply James's standing resource policy (`.claude/rules/resource-management.md`) using Antigravity capabilities. Use the least expensive capable model and escalate only when justified:

| Policy tier (from `.claude/rules/resource-management.md`) | Work | Antigravity guidance |
|---|---|---|
| Fast / low-cost (`Haiku` equivalent) | Read-only discovery, mechanical doc edits | Lightest/fastest model; keep responses concise |
| Default balanced (`Sonnet` equivalent) | Routine implementation, UI, data integration, QA/review | Default model for standard assignments |
| High reasoning (`Opus` equivalent) | ATB/timeline, combat scheduling, Volkov mind, boss architecture, save-state integrity, hard systemic debugging | Escalate only when justified; de-escalate once design is settled |

- Do not retry a failing approach on a lower-capability model more than once; escalate instead.
- No telemetry is assumed across providers. Follow explicit resource-constrained modes (`status:resource-constrained`) when James reports usage pressure.

## Subagents & Context

- Perform small, isolated tasks directly; avoid subagent cold-start overhead.
- Use the read-only `research` subagent only for broad multi-file discovery that would clutter the main context.
- Do not create redundant review loops or unnecessary nested subagents.
- Never read `docs/COMBAT_DESIGN.md` or `docs/STORY_BIBLE.md` whole; search/grep targeted sections.

## Antigravity Boundaries

- Do not modify `.claude/` or `CLAUDE.md` unless explicitly assigned.
- Do not push directly to `main`, force-push shared branches, or merge PRs without James's approval.
- On macOS, invoke `/Applications/Godot.app/Contents/MacOS/Godot` when `godot` is not on `PATH`.
- Check open PRs (`gh pr list --state open`) before starting an assignment to avoid conflicting edits.
