# Combat lab: encounter simulation report

Development only. James approved this round's work on 2026-12-26. One thing changed in the
game: one of the two driveway tough guys now announces a heavy swing. All stats, SP costs,
heals, food, drinks and prices are as they were.

**Held until there is more evidence:** global damage, enemy HP, equipment, consumable prices,
boss balance.

## The tough guys' telegraph

Tough Guy B has a new move, `data/abilities/street/big_swing.tres`: 170% power, 4 SP, heavy
recovery, 2-turn cooldown. It uses the existing windup (ADR 0016). That windup belongs to enemy
minds of tier II and up, so B is now tier II. Tough Guy A is unchanged (tier I, attack or Jab),
which keeps it to one warning at a time.

- **It always shows.** B opens with it: every one of the 200 runs of every policy had at least one.
- **There is time to answer.** Of the swings that landed, the target had a turn first in at least
  95% (fresh) or 91% (worn).
- **It is modest.** Unguarded it does about 17 HP of 100 (a plain hit does about 8.5); guarded,
  about 8. The windup costs B a turn, so ignoring it costs no more than the old fight did.
- **Guarding pays.** `player`, who guards it, loses 43 HP; before, 50.

Two alternatives were measured and dropped. At 200% power the policies that ignore it lost more
than in the old fight (58 against 56). With both men swinging (also at 200%), their windups
overlapped on one target and `masher` lost someone in 1% of fresh fights.

| 200 runs, mean HP lost (p10 / median / p90) | Before | After |
|---|---|---|
| Fresh, `player` | 50 (38/50/59) | **43 (33/42/50)** |
| Fresh, `skilled` | 50 (38/50/59) | 48 (37/48/57) |
| Fresh, `masher` | 64 (45/63/84) | 63 (46/62/86) |
| Fresh, `cautious_newcomer` | 56 (44/56/68) | 53 (40/55/63) |
| Worn, `player` | 61 (42/61/83) | 58 (39/58/79) |
| Worn, `skilled` | 81 (63/83/96) | 81 (59/84/101) |
| Worn, `masher` | 72 (49/69/95) | 71 (46/67/101) |
| Worn, `cautious_newcomer` | 62 (44/62/78) | 55 (42/55/67) |

Fresh: every run won, nobody knocked out, before and after. The fight is about 5 clock longer
for a player who guards (43 to 48), and SP spent is 27 before and 28 after.

**One side effect.** A tier II mind picks its target instead of rolling for it, and goes for
whoever is hurt, so damage bunches on one brother. It only matters in the worn scenario (60% HP,
50% SP) when nobody is paying attention: for `masher`, Sergio's knockout rate went from 7.0% to
25.5% (Alex 6.5% to 9.0%) and wins from 98.5% to 97.0%. No one else's rate moved except the
`skills` bound (Sergio 0.5%).

| Lowest HP reached (p10 / median / p90) | Sergio before | Sergio after | Alex before | Alex after |
|---|---|---|---|---|
| Fresh, `player` | 61/76/91 | 78/87/92 | 57/73/90 | 61/72/81 |
| Fresh, `masher` | 48/68/82 | 47/66/82 | 48/71/85 | 59/71/87 |
| Worn, `player` | 33/36/45 | 33/40/47 | 30/36/44 | 29/33/41 |
| Worn, `masher` | 6/28/45 | 0/15/42 | 5/26/44 | 3/40/60 |

## Enemy intelligence on its own

`mind_tier_1` to `mind_tier_6` are the same three PLACEHOLDER enemies (Lieutenant, Enforcer,
Thug), party, bag and seeds; only the mind changes. Tier I picks skills by chance, so it gets a
50% skill chance. Every run was won.

| Mind | HP lost: `player` | `skilled` | `masher` | `cautious_newcomer` | Who is hit | Knocked out (`masher`) |
|---|---|---|---|---|---|---|
| I | 47 | 39 | 66 | 55 | everyone evenly | 0% |
| II | 70 | 46 | 98 | 74 | Darius | Darius 5.5% |
| III | 68 | 33 | 92 | 68 | Darius | Darius 3.5% |
| IV | 65 | 31 | 93 | 69 | Darius | Darius 3.5% |
| V | 65 | 33 | 85 | 68 | Darius | Darius 0.5% |
| VI | 57 | 24 | 79 | 77 | Tina | 0% |

- **The real step is I to II**: choosing a target and announcing heavy moves. Damage lands on one
  person instead of four.
- **II to V are nearly the same fight** with this group (`player` and `cautious_newcomer` within a
  few HP). What III to V add needs openings, buffs and habits these policies rarely show, and moves
  this group mostly lacks.
- **VI changes the victim more than the difficulty.** It goes for the medic, who has more HP than
  Darius, and the fight ends sooner.
- The jump in the old `ai_tier_*` table came mostly from the enemies, not the minds.

## Longer chains

HP and SP carry over; nothing is restored unless a meal is listed. Solo fights use Sergio alone,
as in the game. Percentiles are p10 / median / p90 of the lowest HP Sergio reached.

| Chain | Policy | Finished | HP lost | SP | Sergio's lowest | Knocked out |
|---|---|---|---|---|---|---|
| `chain_pizzeria_first` | `player` | 100% | 56 | 28 | 68/80/91 | none |
| | `skilled` | 100% | 64 | 30 | 58/68/82 | none |
| | `masher` | 100% | 80 | 43 | 35/60/74 | none |
| | `cautious_newcomer` | 100% | 68 | 0 | 55/68/81 | none |
| `chain_gato_first` | `player` | 100% | 57 | 29 | 66/80/91 | none |
| | `masher` | 100% | 79 | 42 | 34/58/75 | Sergio 0.5% |
| `chain_fresh_full` | `player` | 4% | 253 | 170 | 0/0/0 | Sergio 96% |
| | `skilled` | 0% | 258 | 174 | 0/0/0 | Sergio 100% |
| | `masher`, `cautious_newcomer` | 0% | 205, 264 | 86, 0 | 0/0/0 | Sergio 100% |
| `chain_developed_full` | `player` | 100% | 176 | 344 | 41/57/73 | none |
| | `skilled` | 100% | 215 | 353 | 45/56/61 | none |
| | `masher` | 61% | 315 | 187 | 0/7/38 | Sergio 39% |
| | `cautious_newcomer` | 93% | 317 | 0 | 2/14/37 | Sergio 7% |
| `chain_dev_gauntlet` | `player` | 100% | 183 | 291 | 95/102/110 | none |
| | `skilled` | 100% | 192 | 285 | 96/104/110 | none |
| | `masher` | 100% | 269 | 227 | 78/101/113 | Darius 15.5%, Tina 0.5% |
| | `cautious_newcomer` | 100% | 243 | 0 | 92/101/111 | Darius 20% |

- `chain_fresh_full`: both street fights, Mrs. Russo's lunch, then the wrestling ladder at level 2.
  `player` and `skilled` usually fall at the championship, `cautious_newcomer` at bout 3, `masher`
  at bout 2 or 3. The ladder is optional, losing a bout is not game over, and exported builds keep
  Queens closed.
- `chain_developed_full`: level 5 with the Street Brawler clothes through all eleven challenges, a
  meal between neighborhoods. It checks survival, not each challenge's rule. Story fights give 100
  XP and challenges none, so **level 2 is the highest a player can reach today**; level 5 is an
  assumption.
- `chain_dev_gauntlet`: all four at level 5 through the six development encounters. Nearly
  every knockout there is Darius.

## Healing counts

Two heals reported nothing to count: Tina's Stabilize and regeneration at the end of a turn. Both
now add an entry to `BattleAction.other_healing` (who gave it, who got it, how much), in
`battle.gd` and `tina_kit.gd`. This is reporting only: `hits`, `amount`, the message box and every
number are unchanged, and nothing in the game reads it. In all 21 scenarios, healing by caster now
equals healing received (worked out from HP) in every fight. The same audit found no other
unreported heal in `src/combat/`.

## Running it

```sh
tools/ttb.sh sim run <scenario> [out_dir] [runs]   # or tools/sim/run.sh
```

Writes `runs.csv`, `runs.json` and `summary.md` (default folder `$TMPDIR/ttb_sim/<scenario>`).
Run i of every policy uses seed + i, so results repeat. `summary.md` gives mean, p10, median and
p90 for the party and for each member, each member's knockout rate, and the lowest HP reached
(`hp_min`; `party_hp_min` is everyone's total at its lowest, whoever sat the fight out included).
`telegraphs*` count announced moves: shown, landed, landed after the target had a turn
(`answerable`), landed on a guard, and their damage.

Scenario files (`tools/sim/scenarios/`):

| Key | Meaning |
|---|---|
| `id`, `description` | name (the file name) and note |
| `encounter` or `enemies` | an `EncounterData` path, or a list of enemy `CharacterData` paths |
| `enemy_mind` | `{tier, special_chance}`: the same enemies with another mind; `special_chance` matters only to tier I |
| `party` | up to four of `{character, level, hp_percent, sp_percent, equipment[], loadout, taser_trained}` |
| `chain` | instead of `encounter`: `{encounter, meal_after}` steps fought in order by one party and bag |
| `bag` | item id to count |
| `atb` | `{"mode": "wait", "starting_work": {"party": [], "enemies": []}}`, work 0-160 (0 is a full gauge) |
| `policies`, `seed`, `runs`, `max_turns` | who plays, first seed, runs per policy, turn cap |
| `progression` | `new_game` (default) or `none` (authored kits) |
| `escalation`, `allow_escape`, `escape_below_percent` | override the encounter's lean; let the policy flee |

Policies (`tools/sim/player_policy.gd`; all read only what the battle screen shows):

- **`player`**, the headline: attacks, spends SP only when a fight is serious (3+ enemies,
  outnumbered, someone under half HP, a hard hit taken, a strong enemy), heals under 40% HP, guards
  announced moves of 150%+ aimed at them.
- **`skilled`**: the same knowledge used faster. Drops whoever is winding up if one blow does it,
  else guards; heals under 50%; uses pair attacks; picks the move that does most per unit of time.
- **`masher`**: Attack on the first enemy, with a 20% chance of a random skill, 5% Guard, 5% random
  item. Reads nothing, heals nobody on purpose.
- `cautious_newcomer`: attacks the first enemy, eats under 25% HP.
- `attack`, `skills`, `careful`, `gantry:*`: the older bounds.

This round also fixed `player` counting a move's cosmetic hits as extra damage. The "before" column
above was re-run with that fix.

## Limits

- Headless fights are Wait mode with instant decisions: no Active mode, battle speed or reaction time.
- Nobody uses Read the Room, weaknesses, Sergio's styles, I Got You, support skills beyond healing,
  Holster or Taser on purpose. `skilled` is quicker than `player` but not safer: it ends fights
  sooner or takes an extra hit doing it, so read it as another style, not an upper bound.
- The thresholds are reasonable guesses. Watching one new player through both street fights would
  check them.

## ADR check

ADR 0037 is Accepted (James, 2026-12-26). It is the only ATB decision: every reference in docs and
code already used that number. ADR 0010's status line now says which part 0037 replaced.

## Next milestone: a full Gantry Plaza simulation

Not built. It will need:

- a scenario that runs the real Gantry setup: Volkov's three movements, the entry state James
  approves, a realistic bag and gear (`GantryPreset`, `GantrySetup`, `tests/sim/gantry_sim_driver.gd`);
- `player`, `skilled`, `masher` and `cautious_newcomer` taught the four-person tools that fight
  assumes: Tina's orders and Triage, Darius's Heat, Alex's calls, covering, answering marks;
- results per movement (length, knockouts, lowest HP, revives, items), not only per fight, and
  telegraph counts that understand marks and multi-turn windups;
- James's target win rates for each competency level, and the level a player really has by then.

What it is judged against (James, 2026-12-25): Viktor is an "I hope you've been paying attention"
moment. "Someone who invested in the systems should find a challenging but enjoyable final boss.
Someone who hasn't is gonna be in for a rough time." So the result to look for is a wide gap
between the skilled and careless policies, not one win rate. Boss numbers stay as they are until
the simulation has been run and James has read it.
