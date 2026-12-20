# 0023: Volkov decides from what he has seen, through a one-way gateway

## Status

Accepted (James, 2026-12-20: "Viktor Volkov: Observation, Inference and Belief Model"). Amends
ADR 0021 (his targeting) and ADR 0016 (the intelligence tiers, for Volkov only).

## Context

ADR 0021 gave Volkov fixed priorities with direct reads of the fight: Tina marked first in III by
name, fixed target weights, "can finish" checks against exact HP. James wants him "fighting the
party, not reading a Grafana dashboard of the party": bounded, partially observable, learning only
from what he sees, and the restriction enforced by the architecture rather than by discipline.

## Decision

- **One gateway.** `VolkovPerception` is the only part of his intelligence that touches the engine.
  It turns each resolved action into `VolkovObservation`s (a closed vocabulary of plain values,
  handles instead of fighters, bands instead of numbers) and the present into a `VolkovScene`.
  It never reads action notes, the bag, the holster, SP, meters, cooldowns, passives, ids of party
  moves or the RNG.
- **A mind with no engine references.** `VolkovMind` = `VolkovMemory` (bounded, 64) +
  `VolkovInference` + `VolkovBeliefModel` + `VolkovDecision`. It holds only its own objects and plain
  values, has its own generator seeded from the fight's seed, and no static state. Tests walk the
  object graph and scan the source to keep it that way.
- **Beliefs, not facts.** Evidence for and against per person and hypothesis; strength and confidence
  never reach certainty; one sighting is never understood; evidence fades; nothing is believed from
  absence.
- **Utility decisions.** The movement's fixed shape from COMBAT_DESIGN.md reads only his own condition;
  every choice about the party is scored from beliefs and the scene, with a seeded pick among
  near-equal options. No difficulty modifiers, no rule changes.
- **The kit executes.** `VolkovKit` maps intents to ordinary combat actions and may refuse an illegal
  one; the mind learns only that it couldn't be done.
- **Rules stay rules.** Juke (a turn and one Heat) is a `sure_dodge` status checked first in
  `Battle._strike`; Tina's reactions are untouched; Crack Shot never misses, hits lightly and
  `Battle.disable_gear()` takes the piece out until the fight ends, unless a kit's usual work denies
  it (`CombatKit.denies_gear_disable()`: Tina's preventive care).
- **Instrumentation only reads.** The trace, F6, the Gantry lab and `report()` never feed back.

## Consequences

- III's first mark follows what he saw: a Tina who keeps people up gets marked; a party where he
  never saw her do it gets its biggest threat marked instead.
- The same seed and the same play give the same fight; different hidden state with the same visible
  history gives the same decisions (the acceptance test).
- Crack Shot only fires once he believes a piece matters (in practice, a ChirpTec on Alex while he
  calls his contacts).
- Other enemies keep EnemyMind (ADR 0016), which still reads the fight directly.
