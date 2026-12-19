# 0015: Firearm escalation lives in one Firearms object owned by Battle

## Status

Accepted (Milestone 0.2, James's request of 2026-12-19). Amended by ADR 0022: enemies no longer
draw on a trigger; each character decides on its own turn through the escalation roll.

## Context

COMBAT_DESIGN.md describes handguns as an escalation, not a weapon family: a shared encounter state
(Unarmed, Threatened, Shots Fired), one morale roll per encounter, full-turn draws, fires and
reloads, reciprocal free draws on the first discharge, and a guaranteed party response to a newly
readied enemy gun. Tina's Taser is separate and never escalates.

## Decision

- `Firearms` (src/combat/firearms.gd) is created by `Battle.start()` and holds the encounter state,
  the one morale result (`Morale.PANIC` / `RESOLVE`, `forced_morale` for tests and the lab), who drew
  first and the party decision counter.
- Every handgun shares `FirearmRules` (data/weapons/firearm_rules.tres): accuracy, six rounds,
  100 recovery for draw, fire, reload and holster. Models differ only in name and description.
  The Gentleman's .45 is unique, unsellable and tagged `completion`; acquiring it sets
  `completion_the_gentlemans_45`.
- Handguns and the Taser sit in the HOLSTER equipment slot. Party ammunition is the shared bag's
  `handgun_rounds`; rounds in a gun persist on `CharacterState.loaded_rounds`.
- The morale roll happens on the first draw by either side and never again (holstering, disarming
  and later draws do not reroll). Panic hits the side that did not draw first; Resolve strips
  intimidation and hands the other side the Rattled status.
- The first shot, hit or miss, moves the encounter to Shots Fired and readies every holstered
  handgun for free. Free draws never act, and the turn queue is not changed.
- An enemy gun readied at party decision N cannot fire until the party has made decision N+1, so
  the party always gets an actionable turn first. The combat screen shows the state, `GUN` on
  readied enemies, "Can fire" names and a warning on Fire about known holstered carriers.
- Taser moves use their own cartridges and abilities, need Tina or the `learned_taser_basics` flag,
  never change escalation, stun ordinary foes for turns and only interrupt and delay bosses.

## Consequences

- Not built yet: music cut on Shots Fired, party dialogue beats, relationship-based Panic recovery,
  boss phase boundaries, Volkov's data. Morale statuses last nine turns as a stand-in for "the
  encounter". Loaded rounds and cartridges are not yet in the save file.
