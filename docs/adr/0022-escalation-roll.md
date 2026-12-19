# 0022: Whether an enemy draws is a roll of fear, aggression and morale

## Status

Accepted (James, 2026-12-19: "don't make drawing automatic when down to one. We need to implement
a system that incorporates fear, aggression, morale, and some RNG to decide WHETHER an encounter
turns into a shootout, not EVERY encounter turns into a shootout" and "A firearm draw is a decision
made by a character, not an event triggered by the combat system."). Amends ADR 0015.

## Context

ADR 0015 made each armed enemy's "Who draws first" trigger a draw: the moment a punk was losing,
a thug outnumbered or Volkov facing one foe, the gun came out. Every losing fight with a carrier
became a shootout.

## Decision

- **The character decides, on its own turn.** `Firearms.enemy_turn` no longer draws for anyone
  (it only handles Panic, reloading and firing a gun already out). Drawing is one of the
  character's own options: a kit calls `CombatKit.consider_draw()` where that character would
  think about the gun (Volkov: between moves, never in the middle of a telegraph); a thinking
  enemy (tier II-VI) weighs it at the top of `EnemyMind.take_turn` and reports "Draw handgun" as
  its choice; a tier I enemy weighs it before its simple pick. All of them go through
  `Firearms.decide_to_draw()`, which only says whether this character, as it is right now, goes
  for the gun.
- **A trigger is what makes them think about it, not a draw.** `Firearms.is_prompted()` keeps the triggers from
  COMBAT_DESIGN.md (losing, hurt or outnumbered, protect, vulnerable, decisive).
- **The escalation roll** (`Firearms.draw_odds()`, numbers in FirearmRules' Escalation group):
  `draw_base + aggression x 40% + fear x 40% - morale x 30% + encounter escalation`, within 0..75.
  - Aggression and morale are `CharacterData` fields; `base_fear` is fear they start with.
  - Fear = base_fear + half the HP lost (current bar for bosses) + 15 per ally down + 15 when
    outnumbered + 20 when a party member has a handgun out.
  - Morale = their morale - 15 per ally down - 20 while wavering + 10 per rage; Panic -40;
    Resolve (enemy side) sets 100; fixed when `ignores_morale` (Volkov).
  - `EncounterData.escalation` leans a whole encounter either way.
- **Rolled once per fear band**, not every turn: once when first prompted, again only when fear
  climbs into a higher 25-point band. So a fight produces one to three rolls per carrier.
- **Volkov uses the same roll** (aggression 10 / 25 / 45 and base fear 0 / 10 / 30 across the
  movements, morale 90). He can leave the gun holstered even with one foe left.
- `&"always"` and `&"never"` stay as scripted triggers for tests and the lab. `forced_draw` fixes
  the roll for tests. The F6 inspector shows each carrier's last roll with its reasons.
- The 50/50 morale coin on the first draw (ADR 0015) is unchanged.

## Consequences

- With the placeholder punk (aggression 35, morale 40), well under three quarters of losing fights
  turn into a shootout (tests/unit/test_escalation_roll.gd). All numbers are first-pass.
