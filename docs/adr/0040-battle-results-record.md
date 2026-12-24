# 0040: One record of what a fight paid, written by the payment itself

## Status

Proposed (2026-12-24, James's Playtest 05 brief, sections 2 and 3).

## Context

A results screen has to show XP, levels, money, items and unlocks. If it worked them out
itself, or paid them from its own animation, skipping it, changing scene or pressing
Continue could pay twice or show something that didn't happen.

## Decision

- `GameState.finish_encounter` and `leave_encounter` open a `BattleResults`, and every
  award in that call passes through `award_xp`, `add_money`, `award_item` or
  `record_unlocks`, which write down what was really given. Challenge rewards go through the
  same functions, so there is one record for the fight and the challenge.
- The fight in progress is cleared before anything is paid. A second call has no fight: it
  pays nothing and leaves the record alone.
- The record holds the outcome (won, won on terms, lost, got away), whether the one-time
  reward was closed, money, items with counts, unlock lines, and for each fighter their
  XP, level and permanent stats before and after.
- `GameState.last_results` survives the scene change; `take_results()` returns it once. A
  new game, a load and the next fight clear it. It is never saved, so Continue shows nothing
  and pays nothing.

## Consequences

- A results screen only reads. Skipping or never showing it changes nothing.
- A new kind of reward for winning must go through one of those four functions to appear.
- Challenge lines still play in the level through `Challenges.pending`; a results screen
  that also lists `unlocks` will repeat them unless it takes those lines over.
- The combat screen calls `finish_encounter` or `leave_encounter` the moment the fight has
  ended, takes the record and shows it (`ResultsScreen`). Confirming only leaves. A loss or
  escape that earned nothing keeps its one-line message and shows no screen.
