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
  Manager, or our own small parser) that compiles to data.
- Update 2026-12-16: James writes all dialogue himself. The tooling choice should fit
  his writing workflow; to be settled with him before task 6.

Update 2026-12-16 (task 7): **James chose plain-text script files.** Conversations are
`.txt` files in `data/dialogue/` in a small screenplay-like format of our own
(docs/DIALOGUE_FORMAT.md), parsed at run time by `DialogueScript` and played by
`DialogueRunner`. No addon. Parse errors carry file and line numbers. Exports must
include `data/dialogue/*.txt` (non-resource files), set in the export presets.

## Consequences
- No custom loaders or schema validation code for most data.
- Bulk editing many items is slower in the inspector than in a spreadsheet; an import
  script can be added if that becomes a pain.
- A test that loads every `.tres` under `data/` will guard against broken references.
