# 0021: Multi-phase bosses are a BossKit over per-phase character data

## Status

Accepted (Milestone 0.2, James's request of 2026-12-19: "Implement the complete Viktor Volkov
final encounter at Gantry Plaza using COMBAT_DESIGN.md and STORY_BIBLE.md ... Volkov must obey the
established combat rules.").

## Context

COMBAT_DESIGN.md gives Volkov three movements with independent bars, phase-specific behavior and
escalation that persists across them. The Battle engine had one HP bar per combatant, a kit hook per
turn and no notion of a phase. Volkov also has to obey the same rules as everyone else: the queue,
recovery costs, telegraphs, statuses, interception, firearms.

## Decision

- **BossKit** (src/combat/boss/boss_kit.gd) is a CombatKit. A boss's `KitData` is a `BossKitData`
  holding a list of `BossPhaseData` (character data, music cue and loop bars, beats, lines, streak
  cap, stall rules). The combatant swaps `state.data` per phase, so each movement has its own stats
  and bar without a second combatant.
- **The handoff** is a held knockout: Battle asks the kit (`hold_knockout`) before a knockout is
  collected. The boss kit refuses it on every bar but the last, closes the phase, enters the next
  one (full bar, cleared commitments, plans, bonuses, cooldowns and buffs, pushed back one turn) and
  plays the phase lines. Because it runs inside `_collect_knockouts`, a multi-hit, counter or
  ultimate crosses exactly one bar.
- **Decisions** come from the kit's `take_turn` (after the firearms check), using ordinary actions,
  WINDUP telegraphs (`telegraph()` / `follow_through()`) and `Battle.pick_weighted` with the battle
  RNG, so a seed reproduces a fight. `intent_text` feeds the existing intent line.
- **New generic hooks** used by Volkov but open to any kit: `strike_percent`, `stamina_gain` (the
  `pressured` tag), `StatusData.accuracy_points` and `permanent`.
- **Escalation and the report** live on the kit (`phase_log`, knockouts, used skills, streaks) and
  survive the handoffs; `report()` gives the checklist's numbers.
- **Presentation** is a `BossHud` the combat scene adds when the enemy's kit is a BossKit: bars,
  portraits, staging, marks in words, stall panel, music. MusicManager gained section loops and
  bar jumps for it.
- **Development**: `GantryPreset` resources and the Gantry lab (debug builds only).

## Consequences

- A future boss is data plus a BossKit subclass; no Battle changes.
- Party state carries across bars; only the boss resets.
- Balance numbers are first-pass and in data (docs/GANTRY.md).
