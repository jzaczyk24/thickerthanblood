# ADR 0013: Equipment is eight slots, a shared bag and passives as data

## Status

Accepted (Milestone 0.2, James, 2026-12-19).

## Context

docs/COMBAT_DESIGN.md replaces the prototype's three slots (clothing, weapon, accessory)
with seven regular slots and a separate holster, restrictions by character, a shared party
inventory, unique and unsellable heirlooms, cosmetic looks, passives on accessories and
neighborhood finds, and Ettore's Watch, whose automatic interception sits between
deliberate cover and Tina's medical reactions. No durability, random rolls or required
sets. Firearms come later.

## Decision

- `EquipmentData.Slot` is the character's eight slots (Headgear, Top, Bottom, Footwear,
  Accessory 1, Accessory 2, Weapon, Holster). `EquipmentData.Kind` is what a piece is; an
  accessory fits either accessory slot. Weapons and holster pieces carry a `Family`.
- Restrictions are data: `EquipmentData.allowed_characters` (the watch: Sergio or Alex;
  personal pieces: their owner) and `CharacterData.refused_families` (Tina: blades and
  handguns). `CharacterState.why_cannot_wear` explains a refusal.
- `Party` (members, one shared `Inventory`, the wardrobe of looks) is the only way gear
  moves. It enforces uniqueness (a unique piece exists once: carried or worn), hands a
  unique piece from one wearer to another (the watch between the brothers), refuses
  changes while `locked` (during a fight), applies sample loadouts and saves equipment.
  `GameState.party` shares `GameState.inventory`.
- Passives are `PassiveData` resources on the piece: an `effect` name and numbers. The
  strongest duplicate applies. `dormant_reason` marks a passive with no system to act on
  yet: it shows in menus and never applies.
- In combat a `GearKit` (a `CombatKit`) carries a fighter's passives. `Battle.get_kits()`
  lists gear before character kits, so the Rosary resolves before Emergency Response.
  Passives that change a character kit's rules (Signet Ring, The International, Darius's
  First Chain, Jamaica Avenue Exclusive, First Responder Badge) are read by that kit
  through `Combatant.passive_amount`.
- Ettore's Watch: `base_stat_percent` raises base stats by 10% before other equipment
  (no free healing). `Battle` keeps one pending mark per ally. `_resolve_after` marks an
  ally who crossed from at least 25% HP to below it this turn, after knockouts and fatal
  protection and before kits' meters and reactions (so before Stabilize). `_intercept`
  resolves deliberate cover first and leaves the mark; otherwise it spends the mark on the
  next damaging single-target attack, even if the wearer then dodges. Group moves and
  damage over time don't pass through `_intercept`. Knockouts and the end of the fight
  clear marks. The party panel shows the wearer's face beside the protected ally;
  revealed intent names who will take the hit.
- Comparison (`EquipmentComparison`) works out stat changes, passives gained and lost
  (with who benefits and which actions they touch) and the party's next eight turns with
  and without the change, from a fresh timeline.
- Saves: `Party.save_equipment` writes version 2 (slots by name, looks, wardrobe).
  `load_equipment` migrates version 1, the prototype's `{clothing, weapon, accessory}`:
  clothing to Top, the accessory to Accessory 1, the weapon kept, new slots empty. The
  prototype's four pieces keep their ids and numbers in their new kinds.

## Consequences

- Every documented accessory, heirloom and neighborhood piece is a data file written by
  `tools/build_equipment_data.gd` (run after the lab and kit tools). Stats and prices are
  PLACEHOLDER first-pass values.
- Dormant for now: Two-Way Pager (every call is instant), 100% Genuine's false appraisals
  and bluffing, Anti-Skip's interruption guard (no preparation moves), the Signet Ring's
  terms odds (The Sit-Down has no odds).
- Weapon families exist for restrictions, but family damage, speed and stagger, ordinary
  weapon finds, the neighborhood grail weapons, personal ultimate weapons, collectibles
  and all firearm behavior are later work.
