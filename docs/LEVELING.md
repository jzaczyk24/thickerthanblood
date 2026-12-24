# XP, levels and growth

Tuning defaults, open to James's review (ADR 0039). Nothing here approves a level cap or an
endgame curve: the thresholds simply stop at level 50. Print these tables from the live data
with `godot --headless --path . -s res://tests/sim/leveling_sim.gd`.

Where the numbers live:

| What | File |
|---|---|
| XP for each level | `data/progression/level_curve.tres` |
| Growth and joining level | `data/progression/growth/<character>.tres` |
| XP for a story fight | `xp_reward` in `data/encounters/*.tres` |
| XP for a challenge's first counted win | `reward_xp` in `data/challenges/*.tres` (0 for now) |

## Awards

| Fight | XP for each fighter |
|---|---|
| Outside Jimmy's (`pizzeria_street`), first win | 40 |
| The driveway (`pinche_gato_tough_guys`), first win | 60 |
| Challenges, first counted win | 0 until set |
| Rematches, replays, losses, escapes, lessons, meals | none |

Both story fights together reach level 2, in either order.

## The curve

The step from level L to the next is 100 + 40(L - 1) + 5(L - 1)^2, written out as totals.

| Level | Total XP | To next |
|---|---|---|
| 1 | 0 | 100 |
| 2 | 100 | 145 |
| 3 | 245 | 200 |
| 4 | 445 | 265 |
| 5 | 710 | 340 |
| 6 | 1050 | 425 |
| 7 | 1475 | 520 |
| 8 | 1995 | 625 |
| 9 | 2620 | 740 |
| 10 | 3360 | 865 |
| 15 | 9135 | 1640 |
| 20 | 19285 | 2665 |
| 30 | 57710 | 5465 |
| 40 | 128635 | 9265 |
| 50 | 242060 | 0 |

## Growth per level

In points; the running total rounds to the nearest whole point.

| Character | HP | SP | STR | VIT | SPD | TEC | LCK | Joins at |
|---|---|---|---|---|---|---|---|---|
| Sergio: hits hard, holds up | 7 | 1 | 1 | 0.75 | 0.10 | 0.4 | 0.2 | 1 |
| Alex: stamina and technique | 6 | 2 | 0.45 | 0.45 | 0.08 | 0.8 | 0.2 | 1 |
| Tina: technique and sustain | 4.5 | 2.5 | 0.4 | 0.45 | 0.10 | 1 | 0.2 | 1 |
| Darius: speed, luck, burst | 3 | 1 | 0.8 | 0.2 | 0.15 | 0.4 | 0.5 | 1 |

Stats by level, without gear, as HP/SP/STR/VIT/SPD/TEC/LCK:

| Level | Sergio | Alex | Tina | Darius |
|---|---|---|---|---|
| 1 | 100/30/12/8/10/10/10 | 100/36/10/7/8/10/10 | 90/45/8/7/10/14/8 | 65/28/12/4/14/12/14 |
| 2 | 107/31/13/9/10/10/10 | 106/38/10/7/8/11/10 | 95/48/8/7/10/15/8 | 68/29/13/4/14/12/15 |
| 3 | 114/32/14/10/10/11/10 | 112/40/11/8/8/12/10 | 99/50/9/8/10/16/8 | 71/30/14/4/14/13/15 |
| 4 | 121/33/15/10/10/11/11 | 118/42/11/8/8/12/11 | 104/53/9/8/10/17/9 | 74/31/14/5/14/13/16 |
| 5 | 128/34/16/11/10/12/11 | 124/44/12/9/8/13/11 | 108/55/10/9/10/18/9 | 77/32/15/5/15/14/16 |
| 6 | 135/35/17/12/11/12/11 | 130/46/12/9/8/14/11 | 113/58/10/9/11/19/9 | 80/33/16/5/15/14/17 |
| 7 | 142/36/18/13/11/12/11 | 136/48/13/10/8/15/11 | 117/60/10/10/11/20/9 | 83/34/17/5/15/14/17 |
| 8 | 149/37/19/13/11/13/11 | 142/50/13/10/9/16/11 | 122/63/11/10/11/21/9 | 86/35/18/5/15/15/18 |
| 9 | 156/38/20/14/11/13/12 | 148/52/14/11/9/16/12 | 126/65/11/11/11/22/10 | 89/36/18/6/15/15/18 |
| 10 | 163/39/21/15/11/14/12 | 154/54/14/11/9/17/12 | 131/68/12/11/11/23/10 | 92/37/19/6/15/16/19 |
| 15 | 198/44/26/19/11/16/13 | 184/64/16/13/9/21/13 | 153/80/14/13/11/28/11 | 107/42/23/7/16/18/21 |
| 20 | 233/49/31/22/12/18/14 | 214/74/19/16/10/25/14 | 176/93/16/16/12/33/12 | 122/47/27/8/17/20/24 |
| 30 | 303/59/41/30/13/22/16 | 274/94/23/20/10/33/16 | 221/118/20/20/13/43/14 | 152/57/35/10/18/24/29 |
| 40 | 373/69/51/37/14/26/18 | 334/114/28/25/11/41/18 | 266/143/24/25/14/53/16 | 182/67/43/12/20/28/34 |
| 50 | 443/79/61/45/15/30/20 | 394/134/32/29/12/49/20 | 311/168/28/29/15/63/18 | 212/77/51/14/21/32/39 |

Alex stays the slowest, Darius the most fragile, Tina and Alex light hitters.

## Damage and turns

Basic attacks between the crew and the driveway's first tough guy (STR 13), before the 10%
variance, no gear. Turns are counted on the ATB scheduler, everyone acting when ready.

| Level | Who | Deals | Takes | Hits to fall | Turns per 10 of level 1 Sergio's |
|---|---|---|---|---|---|
| 1 | Sergio | 11 | 9 | 12 | 10.0 |
| 1 | Alex | 9 | 10 | 10 | 8.0 |
| 1 | Tina | 7 | 10 | 9 | 10.0 |
| 1 | Darius | 11 | 11 | 6 | 14.0 |
| 2 | Sergio | 12 | 9 | 12 | 10.0 |
| 2 | Alex | 9 | 10 | 11 | 8.0 |
| 2 | Tina | 7 | 10 | 10 | 10.0 |
| 2 | Darius | 12 | 11 | 7 | 14.0 |
| 5 | Sergio | 15 | 8 | 16 | 10.0 |
| 5 | Alex | 11 | 9 | 14 | 8.0 |
| 5 | Tina | 9 | 9 | 12 | 10.0 |
| 5 | Darius | 14 | 11 | 7 | 15.0 |
| 10 | Sergio | 20 | 6 | 28 | 11.0 |
| 10 | Alex | 13 | 8 | 20 | 9.0 |
| 10 | Tina | 11 | 8 | 17 | 11.0 |
| 10 | Darius | 18 | 10 | 10 | 15.0 |
| 20 | Sergio | 30 | 2 | 117 | 12.0 |
| 20 | Alex | 18 | 5 | 43 | 10.0 |
| 20 | Tina | 15 | 5 | 36 | 12.0 |
| 20 | Darius | 26 | 9 | 14 | 17.0 |
| 50 | Sergio | 60 | 1 | 443 | 15.0 |
| 50 | Alex | 31 | 1 | 394 | 12.0 |
| 50 | Tina | 27 | 1 | 311 | 15.0 |
| 50 | Darius | 50 | 6 | 36 | 21.0 |

SPD fills the gauge, so growth in it is rare: the first extra point comes at level 5 for
Darius, 6 for Sergio and Tina, 8 for Alex. Darius takes 1.4 turns for each of Sergio's at
level 1 and never more than 1.5 at any level.

The two story fights at level 1 and at level 2 (both brothers at full health, 400 seeds):

| Fight, basic attacks only | Level | Wins of 400 | Party turns | Enemy turns | HP lost |
|---|---|---|---|---|---|
| pizzeria_street | 1 | 400 | 6.1 | 1.9 | 14 |
| pizzeria_street | 2 | 400 | 5.7 | 1.8 | 13 |
| pinche_gato_tough_guys | 1 | 400 | 9.7 | 7.0 | 57 |
| pinche_gato_tough_guys | 2 | 400 | 9.4 | 6.8 | 56 |

Everything past the slice is untuned: enemies are still built for level 1 stats, which is
why late levels barely notice this one.
