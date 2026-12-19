# 0011: Shared combat rules live in Battle; moves are data

Status: Accepted (2026-12-19, Milestone 0.2 foundation)

## Context
James asked for the whole combat foundation from `docs/COMBAT_DESIGN.md` before any
character kit: four playable party members, several enemies, quick/standard/heavy
recovery, an eight-action queue with portraits and live previews, every shared command,
targeting, SP recovery, Guard, statuses, stagger, interception, knockouts and revival,
seven stats, deterministic headless tests, and a development combat lab. Kits (Heat,
Triage, Connections, styles), morale and firearms come later and must slot in.

## Decision
- `Battle` (`src/combat/battle.gd`) owns the rules and a `TurnTimeline` (ADR 0010).
  Commands act for whoever's turn it is: `attack`, `use_skill`, `guard`, `use_item`,
  `escape`; enemies use `run_enemy_turn` (tier I: random living target, a skill by
  chance). Signature and Ultimate are listed in the menu, disabled with a reason, until
  kits exist.
- One incoming action resolves in the design's order: protection (a fighter
  `covering` the target takes one single-target attack), hit or dodge, damage
  (crit, exposed, stagger finisher, guard), fatal protection (`fatal_guards`
  callables), on-hit effects, end of the actor's turn (damage over time, status
  ticks), knockouts, then `reactions` callables once each. Kits register into those two
  hook lists rather than editing the pipeline.
- Moves are `AbilityData`: target kind, weight (recovery), power and cosmetic hits,
  crit bonus, guard break, stagger chance, heal/revive percent, SP, cleanse, dispel,
  intercept, queue shift or immediate turn, statuses with a chance. Statuses are
  `StatusData` (percent stat changes, stun, ticks), carried as `StatusEffect` with
  source and turns left for inspection.
- Previews never read the RNG. `preview_turn_order` passes queue shifts, revivals and
  a speed schedule into `TurnTimeline.forecast`, so a status that runs out partway
  through is forecast correctly. Chance effects are previewed as if they land.
- Stats keep their 0.1 field names (`attack` = STR, `defense` = VIT) and add `technique`
  and `luck`, so existing resources and saves load. Party stats come from the design's
  aptitude letters through `tools/build_combat_lab_data.gd`, anchored on Sergio's 0.1
  numbers. TEC 0 and LCK 0 never miss or crit, which keeps old seeded tests stable.
- Everything the lab needs to exercise the rules is PLACEHOLDER data under
  `data/abilities/dev/`, `data/statuses/dev/`, `data/enemies/dev/` and
  `data/items/dev_revive.tres`, written by that tool. None of it is a character kit.

## Consequences
- The 0.1 street fight runs on the new rules: Sergio is "Sergio", his special sits under
  Skills, he has TEC 10 and LCK 10, the placeholder enemy TEC 8 and LCK 6.
- Not built yet: ghost markers for delayed turns, enemy observation and morale,
  firearms and escalation, duo attacks, meters, bonus actions, Gantry phases.
