# ATB balance measurement: Gantry Plaza (Volkov), before and after the ATB migration

Measurement only: no balance changes, no recommendations. Figures are from the sims, not from play.

## How it was run

| | BEFORE | AFTER |
|---|---|---|
| Code | origin/main `b66bc6f` (pre-ATB) plus the Darius id fix (below) | branch `claude/project-thread-lomiw6`, HEAD `94036d7` (ADR 0025), plus the extended driver |
| Label | `pre_atb` | `atb` |
| Report | `docs/sim/gantry_pre_atb.txt` / `.json` | `docs/sim/gantry_atb.txt` / `.json` |
| Wall time | 798 s | 828 s |

Both: 500 paired seeds (20000-20499), policies `basic,aggressive,competent,coordinated,optimized,busiest,bot_on,bot_off`, run one after the other, no SCRIPT ERROR lines in either log.

```
godot --headless --path . -s res://tests/sim/gantry_sim.gd -- /home/user/thickerthanblood/docs/sim 500 \
    basic,aggressive,competent,coordinated,optimized,busiest,bot_on,bot_off <pre_atb|atb>
```

BEFORE id fix (sims still said `dee` on main), applied in `/tmp/base` only:
`sed -i 's/&"dee"/\&"darius"/g; s/&"dee_/\&"darius_/g; s/"dee_you_missed"/"darius_you_missed"/; s/"dee_ankle_breaker"/"darius_ankle_breaker"/' tests/sim/gantry_sim_driver.gd tests/support/gantry_policy.gd`

AFTER driver (`tests/sim/gantry_sim_driver.gd`) gained ATB metrics: clock time (total and per movement, snapshotted whenever the movement changes), actions / damage to Volkov / healing / revives / charges per member, party interruptions and the work shift they caused. Existing metrics and format are unchanged; policies are unchanged. BEFORE ran with the old driver (no ATB metrics; there is no clock there). Movement party turns and Volkov actions were added in a second pass and run for coordinated, bot_on and bot_off only (`docs/sim/atb_extra_turns.txt` / `.json`, 333 s); its results are identical to the main run where they overlap (deterministic).

Definitions. "Actor turns" is the existing metric (every turn by anyone) and is the only length measured in BEFORE. "Volkov actions" is the driver's existing count (normal actions, holds excluded, windup announces not counted separately). Real seconds = clock / 2.9 (battle speed 3), clock only, excludes presentation pauses. Per-member figures are per fight, averaged over all 500 fights (losses included); healing excludes revives, which are counted separately. Win-rate 95% CI is about plus or minus 4 points. Sergio's id is `player`.

## Win rate (500 fights each)

| Policy | Target | Before | After | Change |
|---|---|---|---|---|
| basic | 5-15% | 20.0 | 22.8 | +2.8 |
| aggressive | 20-35% | 20.0 | 25.4 | +5.4 |
| competent | 45-65% | 51.4 | 67.0 | +15.6 |
| coordinated | 75-90% | 75.4 | 83.8 | +8.4 |
| optimized (all bonds) | 90-98% | 98.0 | 99.4 | +1.4 |
| busiest (Tina carries) | possible | 32.8 | 44.2 | +11.4 |
| bot_on | - | 23.8 | 41.2 | +17.4 |
| bot_off | - | 14.2 | 13.4 | -0.8 |

Busiest Woman in Queens: possible in both (164 and 221 wins of 500).

## Movement length, actor turns (median, movement cleared)

| Policy | I before / after | II | III | Whole win |
|---|---|---|---|---|
| basic | 74 / 85 | 40 / 38 | 33 / 33 | 146 / 156 |
| aggressive | 56 / 63 | 39 / 37 | 38 / 34 | 131 / 136 |
| competent | 71 / 76 | 46 / 43 | 50 / 45 | 167 / 167 |
| coordinated | 40 / 38 | 42 / 39 | 46 / 42 | 128 / 120 |
| optimized | 14 / 13 | 14 / 13 | 23 / 22 | 52 / 48 |
| Target (coordinated) | 50-65 | 40-55 | 30-45 | 120-165 |

## Coordinated, AFTER: party turns, Volkov actions, clock

| | I | II | III | Whole (wins) |
|---|---|---|---|---|
| Party turns, median (mean) | 33 (34.2) | 29 (28.9) | 35 (35.6) | - |
| Volkov actions, median (mean) | 4 (4.1) | 10 (10.5) | 5 (5.7) | - |
| Actor turns, median | 38 | 39 | 42 | 120 |
| Clock units, median (mean) | 56 (56.7) | 44 (45.5) | 54 (55.9) | 157 (157.3) |
| Real seconds, median (clock only) | 19 | 15 | 19 | 54 |

Clock median by policy, wins (units / real seconds): basic 171 / 59, aggressive 161 / 56, competent 207 / 71, coordinated 157 / 54, optimized 73 / 25, busiest 175 / 60, bot_on 187 / 64, bot_off 207 / 71.

## Who does what, AFTER (per fight, share of party total)

Coordinated:

| Member | Actions | Damage to Volkov | Healing | Revives | Charges started |
|---|---|---|---|---|---|
| Sergio (`player`) | 15.2 (15.5%) | 243.4 (32.7%) | 4.6 (6.0%) | 0 | 0 |
| Alex | 17.1 (17.4%) | 65.4 (8.8%) | 2.7 (3.4%) | 0 | 0 |
| Darius | 45.3 (46.2%) | 418.7 (56.3%) | 3.2 (4.2%) | 0 | 0 |
| Tina | 20.5 (20.9%) | 16.3 (2.2%) | 66.7 (86.3%) | 0.26 | 0.27 |

Optimized:

| Member | Actions | Damage to Volkov | Healing | Revives | Charges started |
|---|---|---|---|---|---|
| Sergio | 6.5 (15.5%) | 151.6 (20.4%) | 0.4 (1.9%) | 0 | 0 |
| Alex | 6.5 (15.4%) | 50.9 (6.8%) | 10.8 (56.2%) | 0 | 0 |
| Darius | 20.4 (48.3%) | 533.8 (71.8%) | 1.0 (5.0%) | 0 | 0 |
| Tina | 8.8 (20.8%) | 7.6 (1.0%) | 7.1 (37.0%) | 0.01 | 0.01 |

Other policies are in `docs/sim/gantry_atb.txt`. The only charges started by the party are Tina's revives (charges equal revives to within rounding in every policy).

## Telegraph landings: answered vs unanswered (n, mean party damage, KOs per landing)

All announced offensive moves, summed over movements. "Answered" is what the policy chose as an answer; "incidental" was protected by something chosen for another reason.

| Policy | | Answered | Incidental | Unanswered |
|---|---|---|---|---|
| competent | before | 1377, 80.9, 0.53 | 51, 120.9, 0.18 | 268, 92.6, 0.41 |
| competent | after | 1204, 85.6, 0.45 | 40, 110.2, 0.25 | 240, 90.9, 0.31 |
| coordinated | before | 1407, 84.7, 0.36 | 51, 182.5, 0.10 | 126, 116.3, 0.33 |
| coordinated | after | 1230, 87.9, 0.30 | 51, 174.2, 0.06 | 92, 133.0, 0.18 |

By move, coordinated, answered vs unanswered mean damage / KO: kill_zone before 170.1 / 0.20 vs 188.4 / 0.49, after 173.3 / 0.18 vs 203.5 / 0.18; last_resort answered only, before 164.7 / 0.75, after 166.2 / 0.61; neutralize before 42.2 / 0.21 vs 64.0 / 0.21, after 43.8 / 0.16 vs 68.4 / 0.19. (bot_on / bot_off never register as "answered"; the driver classes only policy answers.)

## Does answering telegraphs matter: bot_on vs bot_off (paired, same seeds)

| | Before | After |
|---|---|---|
| bot_on win | 23.8% | 41.2% |
| bot_off win | 14.2% | 13.4% |
| On minus off | **+9.6 points** | **+27.8 points** |
| Seeds only on won / only off won | 103 / 55 | 175 / 36 |
| Median actor turns, wins, on / off | 157 / 161 | 151 / 168 |
| Median clock, wins, on / off | - | 187 / 207 |
| Median KOs per fight, on / off | 4 / 4 | 4 / 4 |

Competent vs bot_off, paired: before 225 / 39, after 290 / 22. Coordinated vs bot_off: before 321 / 15, after 365 / 13.

## Interruptions (party hits flagged `interrupted`), AFTER

| Policy | Per fight (mean) | Work shift per interruption |
|---|---|---|
| basic / busiest / bot_off | 0.00 | - |
| aggressive | 0.19 | 15.9 |
| competent | 0.78 | 16.6 |
| coordinated | 1.87 (median 2, p90 4) | 13.7 |
| optimized | 0.64 | 17.3 |
| bot_on | 2.31 (median 2, p90 4) | 12.5 |

## SP, revives, knockouts

| Policy | SP spent per fight before -> after | Starved party turns before -> after | Revives, share of fights with 0, before -> after | Median KOs before -> after |
|---|---|---|---|---|
| basic | Tina 16 -> 24 | 0.0 -> 0.0% | 56% -> 55% | 4 -> 4 |
| aggressive | Darius 194, Sergio 69, Alex 81, Tina 18 -> 202, 72, 83, 27 | 33.4 -> 33.5% | 35% -> 35% | 5 -> 5 |
| competent | Darius 257, Sergio 88, Alex 102, Tina 30 -> 263, 92, 103, 35 | 29.1 -> 29.3% | 52% -> 59% | 4 -> 2 |
| coordinated | Darius 229, Sergio 104, Tina 86, Alex 102 -> 221, 103, 85, 96 | 20.4 -> 20.4% | 73% -> 80% | 1 -> 0 |
| optimized | Darius 94, Sergio 59, Tina 39, Alex 43 -> 89, 57, 35, 41 | 11.9 -> 11.7% | 98% -> 99% | 0 -> 0 |

Coordinated knockouts by member, before -> after (500 fights): Darius 286 -> 201, Tina 255 -> 181, Sergio 201 -> 131, Alex 178 -> 112. Fights with no knockout: coordinated 34% -> 51%, competent 15% -> 26%, basic 2% -> 2%, optimized 89% -> 93%.

## Observations

- Win rates rose for every policy except bot_off (-0.8, within noise). Largest rises are the policies that answer: competent +15.6, bot_on +17.4, busiest +11.4, coordinated +8.4; basic +2.8, aggressive +5.4.
- Against James's targets: basic 22.8 is above 5-15 (before 20.0, also above); aggressive 25.4 inside 20-35 (before inside); competent 67.0 is above 45-65 (before 51.4, inside); coordinated 83.8 inside 75-90 (before 75.4, at the edge); optimized 99.4 above 90-98 (before 98.0, at the edge).
- Coordinated movement lengths in actor turns, after: I 38 (target 50-65), II 39 (40-55), III 42 (30-45), whole 120 (120-165). Before: 40, 42, 46, 128. Movement I is below target both before and after; II is 1 below the range after; whole fight is at the lower bound.
- Coordinated fight length after is 157 clock units (about 54 s of clock only); movement I 56, II 44, III 54 units.
- Bot_on minus bot_off grew from +9.6 to +27.8 points: the whole change comes from bot_on rising (23.8 to 41.2); bot_off is flat (14.2 to 13.4).
- Bot_off movement I is much longer after (median clock 111 units, actor turns 73 before vs 85 after) while bot_on's movement I is about equal in actor turns (61 / 61).
- Coordinated landings that were unanswered fell from 126 to 92 per 500 fights, and the knockouts per landing fell for both answered (0.36 to 0.30) and unanswered (0.33 to 0.18). Unanswered mean damage rose (116.3 to 133.0).
- Median knockouts per fight fell for competent (4 to 2) and coordinated (1 to 0); fights with no knockout rose for coordinated (34% to 51%) and competent (15% to 26%). Revive-free fights rose for coordinated (73% to 80%) and competent (52% to 59%).
- Coordinated party interrupts Volkov 1.87 times per fight, each shifting his work by 13.7 on average; basic, busiest and bot_off never interrupt. Tina's charges are her revives (0.27 per fight in coordinated).
- Damage share to Volkov in coordinated: Darius 56.3%, Sergio 32.7%, Alex 8.8%, Tina 2.2%; Darius takes 46.2% of party actions. Tina does 86.3% of the healing.
- Busiest (Tina plays coordinated, the others attack) wins 221 of 500 after (164 before).
- Optimized wins 497 of 500 (3 losses, all in movement III); its whole fight is 73 clock units (about 25 s clock only).
