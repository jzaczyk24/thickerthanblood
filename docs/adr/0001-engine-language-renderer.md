# 0001: Godot 4.8, typed GDScript, Compatibility renderer

Status: Accepted (2026-12-16)

## Context
The brief fixes Godot 4 and GDScript. There was no existing project. Godot 4.8 is the
current stable release. The game is 2D pixel art with no need for advanced lighting.

## Decision
- Target Godot **4.8 stable**. `config/features` declares 4.8.
- GDScript only, statically typed. Untyped declarations are a compile error; unsafe
  access is a warning (set in `project.godot`).
- Use the **GL Compatibility** renderer: lowest hardware requirements, fine for 2D,
  and the same renderer on desktop, web and mobile if we ever export there.

## Consequences
- Opening the project in an older 4.x editor shows a version warning and may fail on
  newer APIs. Everyone should use 4.8.
- Typing errors surface in the editor before runtime. Some dynamic patterns
  (untyped Dictionaries from JSON) need explicit casts.
- Switching to Forward+ later is a one-line change if we need its 2D features.
