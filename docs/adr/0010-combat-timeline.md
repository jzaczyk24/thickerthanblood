# 0010: Combat turns come from a work-and-speed timeline

Status: Accepted (2026-12-18, Milestone 0.2 step 1). Superseded in part by ADR 0037 (the
system stepping a queue of turns); the work-and-speed arithmetic stays.

## Context
Milestone 0.1 combat ran in rounds: everyone standing acted once, fastest first. James's
combat design (`docs/COMBAT_DESIGN.md`, "Turn order") replaces that with a speed-driven
queue: the next eight actions are always visible, faster fighters act more often, and
later systems push turns around (advance and delay, bonus actions, stuns, revives,
Volkov taking three or four actions in a row, phase changes that cancel queued turns).
James asked for a foundation that won't need a rewrite for any of those, with four party
slots from day one.

## Decision
- `TurnTimeline` (`src/combat/turn_timeline.gd`) is a pure, UI-free object that knows only
  actors, their remaining work and a speed callback. It implements the design's
  scheduling prototype: everyone starts at 100 work; time advances to the first actor at
  zero, taking elapsed time x effective SPD off everyone; ties go to the longest wait,
  then encounter order; after acting the actor refills with 70, 100 or 140.
- Speed is read through the callback whenever it's needed, never cached, so buffs and
  debuffs change the forecast immediately and keep progress already made.
- `forecast(count, recovery, costs)` simulates on a copy, so the preview and the real
  order use the same code. It takes the current action's recovery so a highlighted
  quick or heavy move can preview its effect (step 2).
- Turn manipulation is a small set of verbs: `add` (join or revive, 100 work), `remove`
  (knocked out, phase over; cancels a pending turn), `shift` (advance or delay, clamped
  0 to 160) and `finish_turn` (refill). Bonus actions, stuns and phase handoffs will be
  built from these in `Battle`, not inside the timeline.
- `Battle` owns one timeline and a `party` of up to four `Combatant`s (`party[0]` is
  Sergio, also kept as `player`). Party actions act for whoever's turn it is; defeat is
  the whole party down; the fallen leave the queue.
- Out-of-turn reactions (interception, Tina's orders, counters) are not turns: they will
  resolve inside an action in `Battle` and never touch the timeline unless they shift
  someone.

## Consequences
- `Battle.round_number` is gone (there are no rounds); `turn_count` counts turns.
  `get_turn_order()` now returns the next eight actions with repeats.
- Speed matters much more than before: SPD 10 against 8 gives the player an extra turn
  every few exchanges, SPD 30 against 9 gives three actions in a row.
- Work is a float. Times within 0.000001 count as ties.
