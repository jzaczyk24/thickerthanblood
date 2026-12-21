# ADR 0012: Character kits are data plus a small per-fight object

Status: Accepted (2026-12-19)

## Context

James asked for all four kits from `docs/COMBAT_DESIGN.md`: Sergio's styles and Made in
Queens, Alex's Influence and phonebook, Darius's Heat, Tina's Triage and standing orders,
and their ultimates. The design says to keep every number in data. ADR 0011 already put
the shared rules in `Battle` with moves as `AbilityData`.

## Decision

- A **kit** is a `KitData` resource (`SergioKitData`, `AlexKitData`, `DariusKitData`,
  `TinaKitData`, with `StyleData` and `ContactData`) attached to a `CharacterData`. It holds
  the tuning and the documented lines. `tools/build_kits_data.gd` writes them.
- When a fight starts, `Battle` asks each kit for a `CombatKit`, the object that tracks
  one fight: the meter, cooldowns, standing orders. `Combatant.kit` points at it.
- `Battle` calls the kit at fixed points, in the design's order: stats and points
  (crit, evasion, counter), damage, recovery, threat, item potency and SP cost while
  resolving; `fatal_guard` during a hit (after survive-fatal statuses); `on_action` for
  meters once per action; then `react` for reactions, once per action. A fighter with no
  kit behaves as before.
- The Signature command lists the kit's `KitOption`s. A free option (style change, orders,
  Heat check) returns a `FREE` action and the turn goes on. Calls run as skills with no SP
  cost. The Ultimate command shows the kit's missing condition until it's ready.
- Skills stay `AbilityData`. New fields cover what the kits need (tags, defense bypass,
  steal, execute, opening power, remove foe...). The few moves data can't describe are
  named by `AbilityData.effect` and handled in `Battle` or the kit: Read the Room, Take It
  Outside, Hostile Takeover, The Sit-Down, Double or Nothing, Final Sale, Run It Back.
- Shared mechanics the kits need live in `Battle` and `Combatant`, so enemies can use
  them later: counters (no counters of counters), weaknesses, taunts counted in enemy
  actions, duels, seals (bosses exempt), immunities by tag, bonus actions and lost turns,
  departures (towed, surrendered), revealed enemy intent that the enemy then follows.
- An ultimate's damage is worked out once per target and split into cosmetic hits, so a
  long routine never pays defense per hit.

## Consequences

- Tuning a kit means editing the tool's tables and rerunning it; no code changes.
- The combat lab duplicates kit data per fight to apply its settings, so lab choices never
  touch the real resources.
- New kits (duos, Volkov's phases) can use the same hooks. Things the hooks don't cover yet:
  delayed calls with a preparation window, morale, firearms and the escalation state.
