# Gantry Plaza balance pass (2026-12-20)

James's brief: Volkov should be extraordinarily difficult, adapt to what he can see, and punish poor
decisions, and a party that understands itself should beat him. One difficulty, no rubber-banding,
no HP inflation, nothing hidden read by him, no required ability, and Tina carrying three drunks
("The Busiest Woman in Queens") must stay possible.

**Not merged until James has played it.**

Full reports: `docs/sim/gantry_baseline.txt` (original encounter) and `docs/sim/gantry_revised.txt`
(this pass), each with a `.json` beside it. Reproduce:

```
godot --headless --path . -s res://tests/sim/gantry_sim.gd -- <out dir> 500 \
    basic,aggressive,competent,coordinated,optimized,busiest,bot_on,bot_off <label>
```

## 1. The harness (fixed first, commit "Gantry sims")

The old GantryBot leaked answers into its "answers off" runs: it still guarded against announced
area attacks and picked Ankle Breaker as plain damage, so "untreated" fights were partly treated.
Now:

- **GantryBot** guards against area moves only with answers on, and with answers off it never picks
  a skill for its rider. It stays for tests that drive single turns.
- **GantryPolicy** (`tests/support/gantry_policy.gd`) plays five distinct styles, reading only what
  the player sees (HUD intent, marks, statuses, bars):

| Policy | Plays like |
|---|---|
| basic | Attack, heal when someone is low, revive. |
| aggressive | Best damage skill every turn, emergency heals only. |
| competent | Answers what he announces (cover a marked ally, guard, shield an area), otherwise damage, catches its breath when out of SP. |
| coordinated | Competent plus the documented counters: steal his plan (Initiative, Posture, Second Opinion), slow him, cleanse, feed SP, play around Calculated Risk. |
| optimized | Coordinated with all bonds: ultimates, duos, team moves. |
| busiest | Tina plays coordinated, the other three only mash Attack. The closest the sims get to the achievement (it isn't defined anywhere in the repo yet). |

- **500 paired seeds** (20000-20499): every policy fights the same seeds, so paired comparisons show
  what decisions changed.
- **Deliberate vs incidental counters:** a counter only counts as deliberate when the policy chose
  it as an answer; the same effect from a damage pick is incidental. Announced moves are classed as
  answered, incidental or unanswered when they land.
- Recorded per fight: outcome, movement lengths, knockouts and revives by member, SP spent, turns
  short of SP, counters, landings, Volkov's moves by movement, his longest streak.

## 2. Results

Win rate, main-story gear (optimized: all bonds). 95% confidence intervals are about ±4 points.

| Policy | Target | Before | After |
|---|---|---|---|
| basic | 5-15% | 90.4% | **20.0%** |
| aggressive | 20-35% | 97.6% | **20.0%** |
| competent | 45-65% | 96.6% | **51.4%** |
| coordinated | 75-90% | 97.4% | **75.4%** |
| optimized | 90-98% | 100% | **98.0%** |
| busiest (Tina carries) | "extraordinarily difficult" | 92.6% | **32.8%** |
| old bot, answers on / off | - | 95.2 / 90.6% | 23.8 / 14.2% |

Paired seeds after: coordinated won 296 seeds basic lost; basic won 19 that coordinated lost.

Median length in actor turns (every turn by anyone), movement cleared:

| Policy | I before → after | II | III | Whole win |
|---|---|---|---|---|
| basic | 79 → 74 | 38 → 40 | 44 → 33 | 164 → 146 |
| aggressive | 68 → 56 | 38 → 39 | 46 → 38 | 150 → 131 |
| competent | 87 → 71 | 46 → 46 | 54 → 50 | 188 → 167 |
| coordinated (target I 50-65, II 40-55, III 30-45, whole 120-165) | 49 → **40** | 42 → **42** | 50 → **46** | 142 → **128** |
| optimized | 14 → 14 | 15 → 14 | 24 → 23 | 53 → 52 |

Percentiles (p10/p25/median/p75/p90) for every policy and movement are in the reports.

Knockouts per fight (share of fights with none / four or more):

| Policy | Before | After |
|---|---|---|
| basic | 42% / 16% | 2% / 82% |
| competent | 53% / 7% | 15% / 52% |
| coordinated | 71% / 3% | 34% / 26% |
| optimized | 96% / 0% | 89% / 2% |

Revives: coordinated needs none in 73% of fights (91% before), basic needs one or more in 44%.
Darius goes down most for everyone (highest evasion, lowest HP; he soaks Neutralize).

SP: coordinated spends Darius 229 / Sergio 104 / Alex 102 / Tina 86 per fight and is short of SP for
its cheapest skill on 20% of turns (Take Five fed 6.3 times a fight). Aggressive is short on 33%.

Counters per fight, coordinated (deliberate / incidental): guarding an announced move 4.5 / 1.5,
Take Five 6.3, slow 6.1 / 5.1, steal Posture 1.2, steal Initiative 1.0, shield 0.75, intercept 0.2.
Effectiveness when they land on the party: Neutralize answered averages 42 damage and 0.21
knockouts, unanswered 64 and 0.21 (competent: 0.35 vs 0.31 KO; basic, never answering, 0.50 KO);
Kill Zone answered 0.20 KO vs unanswered 0.49; Last Resort answered 0.75 KO vs basic's 2.2.

Volkov's moves by movement (coordinated, after): I Courtesy 39%, Posture 34%, Contingency Plan 27%;
II Disorientation 28%, Initiative 43% (announce + land), Interruption 17%, Field Dressing 8%,
Follow Through 3%; III Neutralize 55%, Breakthrough 12%, Last Resort 22%, Kill Zone 10%. Against
basic his III streak is two (he presses unanswered blows); against coordinated it's one or two.

## 3. What changed (commit "Gantry balance", then the Contingency Plan correction)

Nothing changes his HP, and every new rule follows from what happened on the field; his decisions
never read it (all of it lives in `VolkovKit`, the engine side; the mind only gained a belief).

**Movement I, Just Business.** Contingency Plan stays COMBAT_DESIGN's 15% every third action, but
each disruption since the last one (a buff taken, a fresh slow, a stagger, a stun) takes 5% off,
floor 5%. A fresh slow costs him 10 work once between his turns (refreshing one doesn't chain, so
no crowd-control lock). Suppression can be covered. The steal, the slow and the cover now each buy
something visible.

**Movement II, Collateral Damage.** ATK 12 → 18; Follow Through 110 → 200 and now on anyone with a
harmful status; Exploit 110 → 220; Disorientation 70 → 140; Interruption 60 → 120. While his
Initiative runs he values hitting an opening higher. Ignoring the statuses he stacks now costs HP
and people.

**Movement III, His Father's Son.** ATK 22 → 28; Neutralize 380 → 420; Kill Zone 190 → 230; Last
Resort 280 → 330. Marked blows give the party two decisions to answer them. An announced blow
nobody answered lands clean and he presses on (a bonus action, never after Last Resort). One that
was answered overextends him: he's open and his next turn comes 35 work later. He learns who braces
(new BRACES belief from blocks) and marks someone else, so the same wall doesn't work forever.

**Every movement.** Stepping in front of his blow leaves him open. A hit on someone Tina already
protected brings her turn 15 work forward and her preventive care takes 25% off his offensive moves
on them.

## 4. Readability (commit "Gantry readability")

- Party rows show statuses by full name on a second line (the four-letter cuts are gone).
- The HUD shows what's on him and "plan disrupted xN" in I, and when an announced move lands,
  counted in party moves.
- OPEN on his name while he's exposed; a floating word where a counter worked (Open, Off balance,
  Ready, Plan off, Presses); the message line says what moved in the turn order.
- Nothing tells the player what to do. Screens: `gantry_smoke` writes `*_readability.png`.

## 5. Deviations from the targets, and why

1. **basic 20% (target 5-15).** Tina's standing orders (Emergency Response, Stabilize, Keep Moving)
   act without being chosen, and Darius's evasion makes Neutralize miss on its own. Pushing basic
   lower means making him hit harder still, which drops competent below 45% first (I tried II at ATK 22
   and Last Resort at 400; both pulled competent under its range and I reverted them). It sits
   about one error band above the target, so I stopped here.
2. **aggressive 20% (target 20-35), no better than basic.** Damage skills cost SP that aggressive
   doesn't manage (short on 33% of turns), and it never answers his announced moves, which now
   punish hard. It clears I fastest of the main-story policies, then loses III. That seems to be the
   point of the brief, but it's on the edge.
3. **Coordinated movement I is 40 turns (target 50-65).** The counters the brief asked to reward
   (steal, slow, disrupt) are what shorten it: Volkov acts only about 4 times in a coordinated I.
   Making it longer means more HP (ruled out) or weaker counters. Competent, which doesn't use them,
   now takes 71 (was 87). I'd rather James feels it before trading those away.
4. **Coordinated III is 46 (target 30-45)**, one over, because answered blows push his turns back,
   so III lasts longer when it's played well.
5. **Busiest 33%.** Far easier than "extraordinarily difficult", but my proxy plays the other three
   as basic attackers, which is kinder than three drunks. The achievement has no rules in the repo
   yet; once James defines it (who's drunk, what they can do), the sims can measure it properly.
   It's guarded by `test_the_busiest_woman_in_queens_stays_possible`.
6. **Losses are almost all in III.** I can't kill anyone (by design) and II rarely does.

## 6. Tests

- `tests/unit/test_gantry_balance.gd` (18): disruption and its floor, the plan's note, a plain hit
  isn't a disruption, a fresh slow costs ground once and doesn't chain, stepping in leaves him open,
  an answered announced blow pushes him back without a press, an unanswered one in III presses,
  never after Last Resort, unannounced blows neither press nor overextend, Tina's anticipation and
  preparation, the two-decision window, BRACES from blocks and its effect on III's marks, hidden bag
  and SP never change his fight, paired seeds separate coordinated from basic, Busiest stays
  possible.
- `tests/unit/test_gantry_readability.gd` (6): full status names, the longest names fit, the HUD's
  window and state without advice words, the disrupted plan, OPEN, the floating word.
- `tests/unit/test_gantry.gd`: winnability now uses the sim policies (the old bot loses now).
- `test_volkov_mind.gd` still scans the mind's code for engine names and checks hidden-state
  invariance; BRACES passed both unchanged.

## 7. Open for James

- Play it (DEV: GANTRY PLAZA on the title). The numbers above are policies, not people.
- Is coordinated I at ~40 turns acceptable, given that the counters are what shorten it?
- What exactly is "The Busiest Woman in Queens"?
- The HUD now counts an announced move's window in party moves. VOLKOV_MIND.md said "no numbers"
  (about his beliefs); I read the count as a field fact. Keep it?
