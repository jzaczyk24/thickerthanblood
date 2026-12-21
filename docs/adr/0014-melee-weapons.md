# ADR 0014: Melee weapons are families, weapons and passives as data; His Father's Hands is a flag

## Status

Accepted (Milestone 0.2, James, 2026-12-19).

## Context

docs/COMBAT_DESIGN.md ("Melee weapons") makes the weapon slot set the rhythm of a fight:
seven families with damage, speed and stagger grades and a specialty, ordinary finds with a
reason to keep each, eight neighborhood grails (two with skills: BAH GAWD and Cuando
Lleguemos a Casa), and four personal ultimate weapons. Sergio's, His Father's Hands, is not
an item: it is what his empty weapon slot becomes, permanently, once earned. Bare hands must
carry Sergio through Gantry. Grails and personal weapons need persistent acquisition flags,
and development needs a way to unlock them without playing the stories.

## Decision

- **Families** are `FamilyData` resources (`data/weapons/families/`): the basic attack's
  power (damage grade), recovery (speed grade: bare hands quick, nightstick standard,
  sledgehammer heavy) and stagger chance, a guard percent (Fist weapons let 65% through
  Guard instead of 50%: "at the cost of defensive options"), and proficiency passives
  (`group = proficiency`). Grades: power S130 A115 B100 C85 D70; recovery S70 A85 B100
  C120 D140; stagger S30 A20 B10 C0 D0. `Family.UNARMED` was appended to the enum so saved
  values keep their meaning.
- **Proficiency** applies when the character favors the family
  (`CharacterData.favored_families`: Alex one-handed blunt and handguns; Darius unarmed, fist
  and blades; Tina defensive, one-handed blunt, improvised and the Taser) or has mastered it
  (`CharacterState.masteries`, Sergio, who can learn every family).
- **Weapons** are `EquipmentData` of kind `WEAPON` with optional basic-attack overrides
  (`basic_power_percent`, `basic_recovery`, `basic_stagger_chance`), `grants_skills`,
  `inscription` (Fold the World's FTW · 5/14/98) and `tracks_acquisition`. Their effects are
  `PassiveData` read by `GearKit` and `Battle` (list below). The strongest duplicate applies.
- **The basic attack** comes from the weapon in use: `Battle._basic_attack` takes power and
  stagger from `CharacterState.get_basic_power/stagger`, adds the family's tag (blunt,
  blade) and finishes with `Battle.attack_recovery`. Enemies keep standard recovery.
- **His Father's Hands** is `data/equipment/weapons/personal/his_fathers_hands.tres`, tagged
  `mastery`, never carried (`Party.acquire` refuses it). `CharacterState.get_weapon()`
  returns it when `fathers_hands` is set, the weapon slot is empty and the wearer is Sergio.
  Equipping a weapon suspends it; unequipping restores it. It inherits every mastered
  family's proficiency, damage capped at +20% (`GearKit.strike_percent`) and defense bypass
  at 30%, keeps bare-hand speed, and is immune to disarming.
- **Persistent progress** lives in GameState flags: `unlocked_his_fathers_hands`,
  `weapon_mastery_<family>` (copied onto Sergio whenever one changes) and
  `acquired_<item id>` for every grail and personal weapon, set by `Party.acquired`
  whatever the source: an encounter or quest reward, a shop, a developer unlock.
- **Developer unlocks** (`src/debug/dev_unlocks.gd`, debug builds only) set the same flags
  and use the same `Party.acquire`. The combat lab's "Saved game" rows drive them, and the
  lab's Sergio uses the saved game's masteries and His Father's Hands.
- **Kit hooks** for the personal weapons: Darius's `spend_for_tab` (Put It on My Tab: exactly
  three Heat, no Heat from the handoff, the lost bonuses in `skill_note`), Sergio's second
  Made in Queens mark, Alex's I'm Here award and named contact, Tina's Triage charge on an
  incapacitation and SP on a disarm. `CombatKit.victory_note` and
  `CombatKit.story_flag/set_story_flag` (looked up at run time so tools still compile).

## Effects

`family_damage`, `combo_damage`, `counter_damage`, `area_damage`, `single_damage`,
`vs_light_armor` (limit = VIT), `vs_protected`, `vs_bleeding`, `vs_incapacitated` (stunned;
a staggered boss spends its finisher window), `crit_points`, `crit_damage`, `accuracy`,
`evasion_points`, `counter_points`, `stagger_points`, `bypass`, `inflict` (tags[0] = status
id in `data/statuses/weapons/`), `disarm`, `guard_damage`, `recovery_flex`,
`intercept_reduction`, `guard_cover`, `never_miss`, `reach_any`, `immune`, `streak_damage`,
`str_streak`, `fourth_crit`, `crit_ignores_guard`, `ko_callout`, `crit_callout`,
`boss_stagger_double`, `splash_on_break`, `crit_bleed_evasion`, `advance_vs_bleeding`,
`item_heal`, `threat_on_hit`, `low_ally_hunter`, `sp_on_guard_break`, `sp_on_contact`,
`counter_after_cover`, `site_clearance_marks`, `counter_sp`, `interception_double_mark`,
`advance_on_ally_low`, `incap_charge`, `sp_on_disarm`, `ultimate_note`.

## Consequences

- Bare hands now recover quickly (70 work), so unarmed characters act more often than
  before. Two old tests were updated for the new turn counts.
- Approximations, flagged for playtest: The Kid's "+5% STR per connection" is applied as
  damage; Confused has stat penalties only (no confusion behavior yet); BAH GAWD's crash and
  The Kid's crack are callouts until sound effects exist.
- No quest content exists yet, so no real reward is wired: the flags fire from any
  `EncounterData.reward_items` or `QuestData.reward_items` once those stories are written.
  The design's dialogue for La Chancla, the Golden Gloves exhibition, the Walking Stick and
  Paid in Full is not placed anywhere.
- Ordinary weapons have PLACEHOLDER descriptions; grail and personal descriptions are the
  design's, verbatim. Numbers and prices are first-pass.
