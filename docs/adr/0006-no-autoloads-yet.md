# 0006: No autoloads until a system needs one; call down, signal up

Status: Accepted (2026-12-16)

## Context
Autoload singletons are convenient but make scenes depend on global state, which hurts
testing scenes in isolation.

## Decision
- No autoloads in task 1. The first expected one is `GameState` (story flags, party,
  save data) in task 5.
- Parents call methods on children and wire references; children emit signals or
  expose properties and never reach up the tree.
- Avoid an event bus until two unrelated systems actually need to talk.

Update 2026-12-16 (task 5): `GameState` is now an autoload, as planned. Its script
has `class_name GameStateNode` (an autoload can't share its name with a class), so tests
create a fresh instance instead of touching the global one. It holds money, story flags
and location; inventory, party and quest progress join it in later tasks.

Update 2026-12-17: a second autoload, `MusicManager`, plays the soundtrack across scene
changes. See ADR 0009.

## Consequences
- Every scene built so far runs on its own (F6) and in tests.
- Some wiring lives in level scenes. That's intended: the level is where pieces meet.
