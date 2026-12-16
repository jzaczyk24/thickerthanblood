# 0003: Authored content as custom Resources; dialogue tooling open

Status: Proposed (2026-12-16). Not needed until task 6 or 9.

## Context
Equipment, characters, encounters, dialogue and substories must be data-driven. Options
are JSON/CSV files with our own loader, or Godot custom Resources (`.tres`).

## Decision
- Use custom Resources with `class_name` for equipment, characters, encounters and
  substories (schemas in DATA_SCHEMAS.md). Typed fields, inspector editing, direct
  references between assets, text files that diff well.
- Resources are read-only at runtime; mutable state lives elsewhere.
- **Dialogue tooling is undecided.** Options: (a) our own `DialogueData` Resources as
  in DATA_SCHEMAS.md, edited in the inspector, simple but clumsy for long branching
  scenes; (b) a writer-friendly text format (an existing addon such as Dialogue
  Manager, or our own small parser) that compiles to data. This depends on how the
  narrative team writes, so it is a question for the team before task 6.

## Consequences
- No custom loaders or schema validation code for most data.
- Bulk editing many items is slower in the inspector than in a spreadsheet; an import
  script can be added if that becomes a pain.
- A test that loads every `.tres` under `data/` will guard against broken references.
