# 0044: An existing save is never silently discarded

## Status

Accepted (James, 2026-12-25). Changes the "bad files" rule of 0025; the file format (version 2) is unchanged.

## Context

A corrupt or newer-version file read as "no save", and the next write replaced it. A save
whose level had since been moved or removed was treated the same way.

## Decision

- Each write first copies the newest good save to `save.json.prev`.
- `read()` tries `save.json`, `.tmp`, `.prev`, then `.bak` (left by an interrupted aside move).
- Before a write, any of those files this build cannot read is copied to
  `save.json.unreadable-N`; an existing copy is never overwritten, identical ones are not
  repeated. If the copy fails, the write fails.
- A newer-version save is never loaded, nor passed over for an older backup.
- A missing level is no longer invalid: progress loads at Whitestone's first arrival point.
- The title screen says so when save files exist but none can be loaded.

## Consequences

- Up to one extra save-sized file, plus one per distinct unreadable file.
- Recovering an unreadable copy is manual (rename it back).
