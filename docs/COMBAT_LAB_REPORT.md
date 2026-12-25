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
| `chain` | instead of `encounter`: a list of `{encounter, meal_after}` steps fought in order by one party and bag |
| `bag` | item id to count |
| `atb` | `{"mode": "wait", "starting_work": {"party": [], "enemies": []}}`, work 0-160 (0 is a full gauge) |
| `policies` | `player`, `cautious_newcomer`, `attack`, `skills`, `careful`, `gantry:basic`, `gantry:competent` |
| `seed`, `runs`, `max_turns` | first seed, runs per policy, turn cap (`timeout`) |
| `progression` | `new_game` (default: a fresh save's kits and contacts) or `none` (authored kits) |
| `escalation`, `allow_escape`, `escape_below_percent` | override the encounter's lean; let the policy flee below that party HP |

Headless fights are Wait mode with instant decisions, so Active mode and battle speed cannot
be simulated. Starting gauges are the only ATB condition a scenario can set.

### Policies

**`player` is the headline policy** (`tools/sim/player_policy.gd`). It reads only what the
battle screen shows: enemy count and HP, party HP and SP, announced or revealed moves, the
bag and hits already taken. Each turn, in this order:

1. Revive a fallen ally; First Aid or food for the lowest ally **under 40% HP**.
2. **Guard** against an announced or revealed move of **150% power or more** aimed at the
   actor or at everyone.
3. A fight is **serious** if there are **3 or more** enemies, more enemies than standing
   party, a boss or an enemy with **90+ max HP**, any ally **under 50% HP**, or an enemy hit
   has already taken **20% or more** of a member's max HP. In a serious fight: ultimate if
   ready, else Alex's first ready damaging call, else a drink if the actor has **under 4 SP**.
4. Target the living enemy with the lowest HP. Never pay SP if a basic attack already
   finishes it. Against 2+ enemies (or in a serious fight) use the cheapest skill that
   finishes it; in a serious fight otherwise the hardest affordable skill; else attack.
   So a single ordinary enemy at full party health costs no SP.

"Would this finish him" uses the damage formula without variance or criticals, standing in
for a player remembering how hard their moves hit.

`cautious_newcomer` attacks the first enemy, eats only **under 25% HP**, and does nothing
else.

The old policies stay as bounds. `attack` and `skills` are
`tests/sim/brothers_sim_driver.gd` (first living enemy; never a skill, or the hardest
affordable one every turn). `careful` adds `GantryPolicy`'s revive and heal lines.
`gantry:*` is `GantryPolicy` itself, for a boss scenario (none is shipped).

### Chains

Between fights a chain pays what `GameState.finish_encounter` pays: XP, reward items and
drops, anyone knocked out back at 1 HP, bond points. **The game restores no HP or SP between
fights**, and a level-up only adds the maximum it gained to current HP and SP. The one refill
on this path is Mrs. Russo's lunch (`pinche_gato_russo.txt`, full HP and SP), which comes
when the substory is finished, after the tough guys. So:

- `chain_pizzeria_first`: outside Jimmy's, then the tough guys.
- `chain_gato_first`: the other order, with the substory not yet finished.
- `chain_gato_first_lunch`: tough guys, lunch, then outside Jimmy's.

Both brothers start level 1, full, in their starting clothes (no stats), with the new game's
empty bag. The $20 is not spent. The two fights give 100 XP, so level 2 arrives after the
second fight and never between them. Fight n of run i uses seed + i + 10000 (n - 1).

In the interactive lab (title menu, DEV: COMBAT LAB) there are new rows for party level,
starting HP and SP percent, and the random seed.

## Results (200 runs per policy, seed 1000)

Means per fight, party totals. "Clock" is the battle clock (a SPD 10 standard refill is 10).
"HP missing" is what the party would still have to heal afterwards. Every run of every
policy and scenario was won. `attack` and `skills` are the bounds.

### The two street fights and the chains

| Scenario, fight | Policy | Clock | Enemy turns | HP lost | SP spent | Items | HP missing |
|---|---|---|---|---|---|---|---|
| Pizzeria, fresh | **player** | 30.7 | 1.9 | 14 | **0** | 0 | 14 |
| | attack | 30.7 | 1.9 | 14 | 0 | 0 | 14 |
| | skills | 22.1 | 0.8 | 6 | 56 | 0 | 6 |
| Tough guys, fresh | **player** | 43.0 | 6.2 | 50 | **26** | 0 | 50 |
| | attack | 46.5 | 7.0 | 56 | 0 | 0 | 56 |
| | skills | 35.1 | 4.5 | 36 | 64 | 0 | 36 |
| Tough guys, worn (60% HP, 50% SP, 3 slices) | **player** | 53.6 | 8.5 | 69 | 17 | 1.83 | 94 |
| | cautious_newcomer | 50.9 | 7.6 | 62 | 0 | 0.71 | 120 |
| | skills | 42.1 | 5.9 | 47 | 29 | 0 | 127 |

| Chain (both fights added) | Policy | HP lost | SP spent | Items | Sergio ends HP/SP | Alex ends HP/SP |
|---|---|---|---|---|---|---|
| Pizzeria first | **player** | 66 | 26 | 0.07 | 69/14 | 65/35 |
| | cautious_newcomer, attack | 72 | 0 | 0 | 66/30 | 62/36 |
| | skills | 58 | 83 | 0 | 72/2 | 69/7 |
| Tough guys first | **player** | 64 | 28 | 0 | 70/25 | 66/36 |
| | cautious_newcomer, attack | 71 | 0 | 0 | 67/30 | 62/36 |
| | skills | 50 | 77 | 0 | 77/0 | 73/13 |
| Tough guys, lunch, pizzeria | **player** | 64 | 26 | 0 | 93/30 | 92/36 |
| | cautious_newcomer, attack | 71 | 0 | 0 | 93/30 | 92/36 |
| | skills | 42 | 119 | 0 | 98/2 | 96/9 |

The one item in the pizzeria-first chain is the Spark Cola won outside Jimmy's. The lowest
Sergio ever ends a `player` chain is 33 HP (pizzeria first) and 37 HP (tough guys first).

### Dev tiers (full party, PLACEHOLDER enemies)

| Scenario | Clock attack / **player** / skills | HP lost attack / **player** / skills | SP attack / **player** / skills |
|---|---|---|---|
| ai_tier_1 | 17.8 / **16.8** / 14.2 | 20 / **20** / 16 | 0 / **21** / 64 |
| ai_tier_2 | 30.2 / **37.6** / 22.1 | 30 / **32** / 16 | 0 / **40** / 83 |
| ai_tier_3 | 28.1 / **27.1** / 21.1 | 30 / **23** / 15 | 0 / **52** / 83 |
| ai_tier_4 | 30.2 / **45.2** / 27.4 | 70 / **46** / 30 | 0 / **98** / 93 |
| ai_tier_5 | 43.7 / **35.3** / 36.4 | 59 / **37** / 52 | 0 / **77** / 108 |
| ai_tier_6 | 73.7 / **51.5** / 56.6 | 176 / **78** / 107 | 0 / **108** / 132 |

## Observed problems

1. **The street fights cost a sensible player little and are never at risk.** Outside
   Jimmy's takes no SP and 14 of 200 party HP. The tough guys take 50 HP and 26 of 66 SP.
2. **SP does not run out between these two fights.** The earlier "nearly all spent in one
   fight" came from `skills`. A `player` ends the chain with 14-25 of Sergio's 30 SP and
   nearly all of Alex's.
3. **HP does carry, but not far enough to matter.** A `player` leaves both fights about a
   third down without lunch. Food is not needed and the new game's bag is empty anyway.
4. **The bag matters only when the party arrives hurt.** In the worn scenario `player` eats
   1.83 of 3 slices.
5. **Heavy moves lengthen fights.** In tiers II and IV `player` takes longer than plain
   attacking: it spends turns guarding the announced moves, and aiming at the weakest enemy
   leaves the Lieutenant alive to heal. Tier IV is also where it spends the most SP for its
   level (98).
6. **The dev tiers still do not isolate the enemy mind**: each has different enemies.
7. **The street fights show no telegraph**, so Guard has nothing to answer in them.

## Limits: what still is not human-like

- A new player tries skills and calls out of curiosity; `player` never does.
- It never uses Read the Room, weaknesses (the tough guys' kick weakness is hidden until
  then), Sergio's style changes, I Got You, Alex's support skills or non-damaging calls,
  Tina's support beyond First Aid and revives, pair attacks, Thicker Than Blood, Holster or
  Taser.
- It guards only against a visible move, never out of nerves, and never flees.
- It buys nothing and equips nothing.
- Its sense of damage is exact where a person's is a guess.
- Its thresholds are one reasonable person's, not measured from players. `skills` and
  `attack` bracket it.

## Proposed (not applied; James decides)

- **If the two 2002 street fights are meant to be tutorials, change nothing.** The design
  intent for them is not something these numbers can settle.
- If the pizzeria man should feel like a fight: he already gets about 2 turns against
  `player`, so the lever is what those turns do (attack 10) more than his HP (60). Try one
  step at a time against the 14 HP baseline.
- If the tough guys should be felt: try attack or HP up, one step at a time, against 50 HP
  and 26 SP.
- No change to SP costs or drinks is called for by these two fights. Look again once there
  is a longer run of fights to chain.
- Before tuning the dev tiers, add a scenario pair with identical enemies and only the tier
  changed.
- Play-test the thresholds above: watch one new player through both fights and compare SP
  spent and turns guarded.

## Check against the ADRs

Read against ADR 0010-0016, 0021-0023 and 0037. The lab drives `Battle` through its public
commands, and no behaviour it showed contradicts them. Notes:

- ADR 0037 is still marked **Proposed** although the ATB scheduler is what the game runs.
- ADR 0021 and 0023 (bosses, Volkov) are not exercised by these scenarios.
- Healing from Tina's Stabilize and from regeneration reports no `Hit`, so it is visible
  only in `healing_received` (worked out from HP), not in the caster's `healing_done`.
  Not an ADR conflict, but anything reading `BattleAction.hits` for healing misses it.
