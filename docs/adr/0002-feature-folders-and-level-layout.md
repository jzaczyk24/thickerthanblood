# 0002: Feature-based folders and a fixed level scene layout

Status: Accepted (2026-12-16)

## Context
JRPGs grow wide (many maps, actors, menus, data types). Folders by file type
(`scripts/`, `scenes/`, `sprites/`) scatter one feature across the tree.

## Decision
- Code and scenes live under `src/<feature>/`, a scene next to its script. Authored data
  lives under `data/<type>/`. Shared art under `assets/`. See CONVENTIONS.md.
- Every level uses the same top-level nodes: `Ground`, `Bounds`, `World` (y-sorted,
  holds actors and props), `GameCamera`, plus optional `DebugOverlay`.
- Standing objects put their origin at their base so y-sort works.

## Consequences
- A feature can be deleted or moved as one folder.
- Later systems (spawning NPCs, scene transitions) can rely on `World` existing.
- Godot's FileSystem dock fixes references when moving files; moving outside the
  editor breaks `res://` paths, though `.uid` files soften this in 4.4+.
