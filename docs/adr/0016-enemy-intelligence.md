# 0016: Enemy intelligence is a scoring mind owned by Battle

## Status

Accepted (Milestone 0.2, James's request of 2026-12-19).

## Context

COMBAT_DESIGN.md ("How enemies make decisions") separates an enemy's job (its moveset) from its
experience (how well it chooses), in six tiers, and forbids cheating: enemies use only visible
conditions and resolved actions. Patterns raise the priority of an existing response, are shown
before they land and fade. Morale reacts once per visible turning point. One authored difficulty.

## Decision

- `EnemyMind` (src/combat/enemy_mind.gd) is created by `Battle.start()`. Tier I keeps Battle's
  existing weighted pick, so earlier fights and their random sequences are unchanged.
- Tiers II-VI score every legal move (basic attack, each affordable skill off cooldown, Guard)
  against every legal target and take the best; ties keep a fixed order. Scoring reads no RNG.
  Inputs: health bars, statuses, guard, exposed/staggered, drawn guns, covers, the actor's own SP
  and cooldowns, and a per-observer history of resolved actions. Never the party's bag, a
  highlighted command, unused abilities or future rolls.
- Tier gates: II finishes and goes after the vulnerable, guards when hurt; III protects partners,
  exploits openings, interrupts visible setups, punishes healers; IV saves SP for openings, stacks
  statuses, avoids counters, coordinates buffs; V recognizes repeated dodging, cover, calls, revives,
  heals and guarding within the last 6 party actions and varies its own repeats; VI reads the crew
  (the medic) and fear narrows it to attacks below a third of its HP.
- `CharacterData.archetype` (the job) adds small move preferences; `traits` drive morale.
- Dangerous moves (heavy, 200%+, guard breaks, area attacks) are announced with a quick WINDUP turn
  and land only after the party has made another decision; the target stays locked. The target
  panel, the enemy's "!" tag and the message show it. Cooldowns live on `AbilityData.cooldown_turns`.
- Morale: when an enemy is knocked out or leaves, each standing enemy resolves that event once.
  Coward: may surrender, else wavers (terms become possible when every foe wavers). Hired: runs
  when the leader falls. Loyal: Enraged, angrier per fallen ally. Professional: covers a hurt
  ally's retreat. never_surrenders / ignores_morale: nothing. A win where every foe left is
  peaceful, with full progression.
- Development inspector: F6 in the combat scene (debug builds), opened by the lab's row, shows each
  enemy's tier, job, traits, recognized patterns and the top scored moves with every reason.

## Consequences

- Representative encounters data/encounters/dev/ai_tier_1..6.tres (tools/build_ai_data.gd) and a
  lab "AI test encounter" row. All content is PLACEHOLDER; no real bosses or Volkov data yet.
- Not built: boss phases (fear uses HP), Alex's terms as a morale event beyond the existing Sit-Down,
  posture art for wavering, per-boss tells.
