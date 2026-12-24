# 0038: XP is stored, levels and growth are derived

## Status

Proposed (2026-12-24, James's Playtest 05 brief, section 2). The numbers are tuning
defaults, open to review. No permanent level cap or endgame curve has been approved.

## Context

James asked for XP and leveling as persistent character systems on top of the existing
stats, party, encounters and save. Relationships, training and masteries (ADR 0017) stay
what they are: a level must never stand in for knowing the right person, training with a
teacher or finishing a personal story. SPD is the ATB fill rate (ADR 0037), so a point of
it is worth more than a point of anything else.

## Decision

- **One stored number.** `CharacterState.xp` is the member's total XP, saved under their
  character id. Level, XP to next and growth are worked out from it each time; nothing is
  added to stored stats, so nothing can stack twice or drift from the data.
- **One curve** (`LevelCurve`, `data/progression/level_curve.tres`): ordered total XP
  thresholds. A threshold out of order ends the usable list with a warning. The list ends
  at level 50 because that is where the authored numbers end; XP keeps counting past it,
  so adding thresholds later gives the levels already earned.
- **One growth profile per character** (`GrowthData`, `CharacterData.growth`): hundredths
  of a point per level, rounded on the running total. Level 1 is exactly the authored base
  stats. Enemies have no profile and never grow.
- **Order of effects:** base stats, level growth, Ettore's Watch's percentage, worn
  modifiers, then statuses and kits. Disabled equipment leaves the growth.
- **Condition:** a level up heals nothing. Whoever is standing is missing the same HP and
  SP as before; whoever is knocked out stays out and gets up with 1 HP as always. Setting
  XP or changing gear never refills.
- **Who earns:** every fighter on the winning side gets the encounter's `xp_reward` in
  full, fallen or not. It isn't split. Members who weren't in the fight get nothing. It is
  paid inside the won-flag guard with the money and items, so it is paid once. Fleeing and
  losing pay nothing. A win on terms is a win and pays the same.
- **Recruits** join at `GrowthData.join_level`, 1 for everybody until James decides where
  Tina and Darius come in. Someone already in the party is never touched.
- **Challenges are separate.** Their encounters carry no XP. `ChallengeData.reward_xp` is
  paid with the first win that meets the rules (a win that breaks one doesn't use it up)
  and is 0 everywhere for now: they give training, money, gear and flags. A rematch never
  gives XP, whatever its money. Lessons, meals and other progression events give none.
- **Levels unlock nothing.** No skill, contact, style, mastery, bond or door reads a level.
- **Save version 2** adds `xp` per member and `playtime` in seconds. Version 1 files load
  through `SaveGame.migrate`, in memory: playtime starts at 0, and each member who was in
  one of the two fights that existed before XP (`SaveGame.BEFORE_XP`), going by its won flag
  and its fighters, is awarded that fight's XP the way a win awards it. Money, items, drops,
  flags and location load as saved. The file only changes at the next save, so any number of
  Continues gives the same state.

## Consequences

- Retuning the curve or growth changes existing saves' levels the next time they load, up
  or down. XP itself never changes.
- A version 1 save from before Alex fought alongside Sergio is credited as if he had: the
  flags don't record who was there.
- A game older than this one reads a version 2 file as no save.
- New one-time fights set `xp_reward`; they do not belong in `BEFORE_XP`.
- Enemies, Gantry and the challenges are tuned for level 1 stats. Gantry's lab presets use
  their own fighters and are unaffected; the story fight will need its own look once it is
  known what level the party arrives at.
