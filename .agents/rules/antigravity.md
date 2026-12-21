---
description: Antigravity-specific workspace rules for Thicker Than Blood. Defers shared project canon, safety rules, and engineering standards to AGENTS.md.
---

# Antigravity Workspace Rules

Follow root `AGENTS.md` for all project facts, non-negotiable rules, commands, and definitions of completion. This file contains only Antigravity-specific configuration.

## Resource & Model Routing

Apply James's standing resource policy (`.claude/rules/resource-management.md`) using Antigravity capabilities. Optimize for completed, validated engineering work rather than model sophistication.

**Helium Medium is the default engineering workhorse for Thicker Than Blood.** Use it for:
- Coordination
- Implementation
- Testing
- Documentation
- Repository maintenance
- Routine debugging

**Escalate to a more capable model only when:**
- A task presents significant architectural complexity.
- A defect remains unresolved after focused investigation.
- Implementation involves substantial cross-system dependencies.
- A change carries significant regression risk.
- The current model demonstrates a concrete capability limitation.

**Escalation & efficiency rules:**
- Do not escalate merely because an assignment is lengthy.
- Decompose complex assignments into independently verifiable units before escalating.
- Delegate deterministic operations to scripts and existing tooling wherever possible.
- Once an escalated problem is resolved, return subsequent routine work to Helium Medium.
- Document the reason for significant model escalations (e.g., in the PR body or handoff note).
- Do not require James to manually approve routine model selection unless additional financial expenditure is involved.
- Use a lighter/faster model when clearly sufficient for simple read-only discovery or trivial mechanical edits.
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
