# Combat lab: encounter simulation report

Development only. Nothing here changed a combat rule or number. Everything under
**Proposed** is a suggestion for James to decide, and none of it has been applied.

## Running it

```sh
tools/ttb.sh sim run <scenario> [out_dir] [runs]   # or tools/sim/run.sh
```

Writes `runs.csv` (one row per fight, with per-member columns), `runs.json` and
`summary.md`; the default folder is `$TMPDIR/ttb_sim/<scenario>` (outside the project, so
Godot does not import the CSV). The same scenario gives the same results: run i of every
policy uses seed + i.

A scenario is a JSON file in `tools/sim/scenarios/`:

| Key | Meaning |
|---|---|
| `id`, `description` | name (the file name) and note |
| `encounter` or `enemies` | an `EncounterData` path, or a list of enemy `CharacterData` paths |
| `party` | up to four of `{character, level, hp_percent, sp_percent, equipment[], loadout, taser_trained}` |
| `bag` | item id to count |
| `atb` | `{"mode": "wait", "starting_work": {"party": [], "enemies": []}}`, work 0-160 (0 is a full gauge) |
| `policies` | `attack`, `skills`, `careful`, `gantry:basic`, `gantry:competent` |
| `seed`, `runs`, `max_turns` | first seed, runs per policy, turn cap (`timeout`) |
| `progression` | `new_game` (default: a fresh save's kits and contacts) or `none` (authored kits) |
| `escalation`, `allow_escape`, `escape_below_percent` | override the encounter's lean; let the policy flee below that party HP |

Headless fights are Wait mode with instant decisions, so Active mode and battle speed cannot
be simulated. Starting gauges are the only ATB condition a scenario can set.

Policies reuse the existing sims' players. `attack` and `skills` are
`tests/sim/brothers_sim_driver.gd` (first living enemy; the hardest affordable skill).
`careful` adds `GantryPolicy`'s revive and heal lines. `gantry:*` is `GantryPolicy` itself,
for a boss scenario (none is shipped; Gantry has its own sim).

In the interactive lab (title menu, DEV: COMBAT LAB) there are new rows for party level,
starting HP and SP percent, and the random seed.

## Results (200 runs per policy, seed 1000)

Means per fight. "Clock" is the battle clock (a SPD 10 standard refill is 10). "HP restored"
counts every source. "HP missing" is what the party would still have to heal afterwards.
The CSV also splits damage, healing and SP by member.

| Scenario | Policy | Win | Clock | Turns | Enemy turns | Dealt | Taken | SP spent | HP restored | HP missing |
|---|---|---|---|---|---|---|---|---|---|---|
| ai_tier_1 | attack | 100% | 17.8 | 12.2 | 4.0 | 81 | 20 | 0 | 0 | 20 |
| ai_tier_1 | skills | 100% | 14.2 | 8.9 | 3.2 | 82 | 16 | 64 | 0 | 16 |
| ai_tier_1 | careful | 100% | 14.2 | 8.9 | 3.2 | 82 | 16 | 64 | 0 | 16 |
| ai_tier_2 | attack | 100% | 30.2 | 20.6 | 5.4 | 152 | 30 | 0 | 0 | 30 |
| ai_tier_2 | skills | 100% | 22.1 | 12.6 | 3.1 | 153 | 16 | 83 | 0 | 16 |
| ai_tier_2 | careful | 100% | 22.1 | 12.6 | 3.1 | 153 | 16 | 83 | 0 | 16 |
| ai_tier_3 | attack | 100% | 28.1 | 20.7 | 6.6 | 132 | 30 | 0 | 0 | 30 |
| ai_tier_3 | skills | 100% | 21.1 | 12.9 | 3.8 | 127 | 15 | 83 | 0 | 15 |
| ai_tier_3 | careful | 100% | 21.1 | 12.9 | 3.8 | 127 | 15 | 83 | 0 | 15 |
| ai_tier_4 | attack | 100% | 30.2 | 22.0 | 7.1 | 133 | 70 | 0 | 17 | 53 |
| ai_tier_4 | skills | 100% | 27.4 | 18.1 | 5.7 | 183 | 30 | 93 | 4 | 27 |
| ai_tier_4 | careful | 100% | 28.2 | 18.3 | 5.8 | 183 | 31 | 96 | 13 | 18 |
| ai_tier_5 | attack | 100% | 43.7 | 30.2 | 6.9 | 210 | 59 | 0 | 1 | 58 |
| ai_tier_5 | skills | 100% | 36.4 | 23.3 | 5.9 | 210 | 52 | 108 | 2 | 50 |
| ai_tier_5 | careful | 100% | 36.9 | 23.5 | 5.9 | 210 | 52 | 109 | 6 | 46 |
| ai_tier_6 | attack | 100% | 73.7 | 53.7 | 14.5 | 320 | 176 | 0 | 32 | 145 |
| ai_tier_6 | skills | 100% | 56.6 | 38.9 | 9.7 | 320 | 107 | 132 | 7 | 100 |
| ai_tier_6 | careful | 100% | 57.6 | 39.2 | 9.8 | 320 | 108 | 137 | 23 | 85 |
| pinche_gato_tough_guys | attack | 100% | 46.5 | 16.7 | 7.0 | 100 | 56 | 0 | 0 | 56 |
| pinche_gato_tough_guys | skills | 100% | 35.1 | 9.9 | 4.5 | 100 | 36 | 64 | 0 | 36 |
| pinche_gato_tough_guys_worn | skills | 100% | 42.1 | 14.0 | 5.9 | 100 | 47 | 29 | 0 | 127 |
| pinche_gato_tough_guys_worn | careful | 100% | 44.9 | 14.9 | 6.3 | 100 | 50 | 31 | 15 | 115 |
| pizzeria_street | attack | 100% | 30.7 | 8.0 | 1.9 | 60 | 14 | 0 | 0 | 14 |
| pizzeria_street | skills | 100% | 22.1 | 3.5 | 0.8 | 60 | 6 | 56 | 0 | 6 |

No run of any scenario ended in defeat, escape or timeout.

## Observed problems

1. **Nothing is lost.** 100% wins everywhere, including attack-only play and the tough guys
   entered at 60% HP / 50% SP. Knockouts happen only in attack-only play (tier VI 0.24 per
   fight, tier IV 0.01).
2. **`pizzeria_street` can end before the enemy acts.** With skills, 48 of 200 fights
   (24%) had no enemy turn; the mean is 0.8 enemy turns and 6 damage against 200 party HP.
3. **The tough guys cost little.** 36 damage (18% of party HP) with skills, 56 (28%)
   attack-only.
4. **SP is nearly all spent in one fight.** Sergio ends the story fights with 2-3 of 30 SP
   under `skills`, Alex with 6-8 of 36. A second fight without drinks starts almost dry.
5. **Dev tiers I-III are alike.** Damage taken with skills is 16, 16, 15, then 30 (IV),
   52 (V), 107 (VI). Each tier also has different enemies, so this does not isolate the
   enemy mind.
6. **Darius carries the four-person fights and takes the hits.** He deals about half the
   damage in most tiers; with 65 max HP he takes 51 of 70 damage in tier IV attack-only and
   30 of 30 with skills, ending that fight on 31-48 HP.
7. **Tina contributes little under these policies** (7-42 damage, SP barely used). This is
   mostly the policy, which only picks damage skills and First Aid.
8. **The bag barely matters.** From full HP no policy ever eats. In the worn scenario
   `careful` uses half a slice per fight.

## Limits of these numbers

The players are simple: always the first living enemy, no weaknesses on purpose, no
Signature, Ultimate, Guard (except as a fallback), pair attacks, Holster or Taser, and no
equipment. A real player will differ in both directions. Read the figures as comparisons
between scenarios and changes, not as difficulty as felt. The dev enemies are PLACEHOLDER.

## Proposed (not applied; James decides)

- **If the two 2002 street fights are meant to be tutorials, change nothing.** The design
  intent for them is not something these numbers can settle.
- If the pizzeria man should get to act: more HP (he has 60), or a higher starting gauge
  for him. The lab's `starting_work` can try the second without touching the game.
- If the tough guys should be felt: try attack or HP up, one step at a time, against the 18%
  and 28% baselines above.
- If SP should carry between fights: decide whether the walk between them should offer
  drinks, or skills should cost less. Play-test before changing either.
- Before tuning the dev tiers, add a lab scenario pair with identical enemies and only the
  tier changed.
- Lab improvements first: a player that spreads targets or aims at weaknesses and uses
  Guard, Signature and Ultimate, so balance changes are not judged on the weakest play.

## Check against the ADRs

Read against ADR 0010-0016, 0021-0023 and 0037. The lab drives `Battle` through its public
commands, and no behaviour it showed contradicts them. Notes:

- ADR 0037 is still marked **Proposed** although the ATB scheduler is what the game runs.
- ADR 0021 and 0023 (bosses, Volkov) are not exercised by these scenarios.
- Healing from Tina's Stabilize and from regeneration reports no `Hit`, so it is visible
  only in `healing_received` (worked out from HP), not in the caster's `healing_done`.
  Not an ADR conflict, but anything reading `BattleAction.hits` for healing misses it.
