# Standardized Engineering Handoff Template

Use this format when transferring an assignment between **Claude Code**, **Google Antigravity**, and **ChatGPT** (or checkpointing an interrupted / resource-constrained session).

**Where to put it:**
- If a PR exists: paste it into the PR description or a PR comment titled `Handoff: <assignment-id>`.
- If no PR exists yet (or for longer multi-session transfers): commit it to `docs/handoffs/<assignment-id>.md` on the assignment branch.

**What to exclude:** Do not paste full chat transcripts, raw command dumps, or unchanged documentation. Link to file paths, headings, commits, and PR numbers instead.

---

```yaml
---
assignment_id: "assign-000" # Issue #, task #, or assignment slug
objective: "One-sentence goal of the assignment"
current_owner: "claude | antigravity | chatgpt | james"
next_owner: "claude | antigravity | chatgpt | james"
status: "in-progress | handoff | review | blocked | resource-constrained | done"
spec_refs:
  - "docs/PATH_TO_SPEC.md"
  - "docs/adr/0000-example.md"
branch: "provider/short-topic"
commit: "<full-or-short-sha>"
pr: "#00 or none"
updated_at: "YYYY-MM-DD"
---
```

## Files Modified

- `path/to/file.gd` — brief summary of change

## Architectural Decisions Made

- Record any design choice made during this assignment (link new ADRs in `docs/adr/` if lasting). Write `None` if no new decisions were made.

## Tests Executed and Results

- Command run: `godot --headless --path . -s res://tests/run_tests.gd`
- Result: `<X passed, Y failed>` (exact counts; note `Not run` if skipped and why)
- Manual / visual checks: `<verified | not tested>`

## Outstanding Work

- [ ] Concrete remaining step 1
- [ ] Concrete remaining step 2

## Known Defects and Blockers

- List real defects (`path:line` + symptom), failing tests, or decisions waiting on James. Write `None` if clear.

## Next Recommended Action

One direct, actionable instruction for the incoming agent (e.g., "Run `test_save_game.gd`, fix the flag-roundtrip mismatch at `src/core/save_game.gd:88`, then run the full suite and request review.").

## Acceptance Criteria

- [ ] Criterion 1 (from spec/assignment)
- [ ] Criterion 2
