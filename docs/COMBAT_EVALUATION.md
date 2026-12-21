# Combat evaluation (polish pass, 2026-12-20)

> The Gantry numbers here predate the balance pass and came from GantryBot, which the balance
> pass found contaminated (it answered threats even with answers off). For Gantry, read
> docs/GANTRY_BALANCE.md instead. The street-fight numbers still stand.

Report only. Nothing was rebalanced. Every number below comes from the real `Battle` rules and
enemy AI, run by `tests/smoke/combat_eval.gd` (seeded, repeatable) or from the walked playthrough
(`tests/smoke/qa_playthrough.gd`), which plays the first street fight through the actual combat
menus with button presses.

```
godot --headless --path . -s res://tests/smoke/combat_eval.gd -- <out dir> 40
```

Each finding is marked **Verified** (seen in a run or a screenshot), **Simulated** (bot or policy
sims through the real rules, not a person) or **Not tested**.

## Numbers

### First street fight (0.1: Sergio alone vs the placeholder enemy outside Freddy's), 200 seeds

| Policy | Win | Turns (min / median / max) | Sergio HP left (of 100) |
|---|---|---|---|
| Attack every turn | 100% | 6 / 8 / 11 | 19 / 38 / 54 |
| Attack, eat the slice under 50% HP | 100% | 7 / 10 / 14 | 48 / 61 / 73 |

Enemy actions: plain attack about 70%, its one special about 30%.
Walked run (real inputs): won in 10 turns, 6 commands, ate the slice at 48 HP.

### Gantry Plaza, 40 seeds per row (GantryBot, a heuristic party, not a person)

| Preset | Documented answers | Win | Turns (all actors) | I / II / III median turns |
|---|---|---|---|---|
| main_story | on | 87.5% | 136 / 181 / 246 | 79 / 51 / 52 |
| main_story | off | 90.0% | 150 / 193 / 240 | 95 / 47 / 52 |
| underleveled (Sergio + Tina at 60%) | on | 0% (by design) | hits the 2000-turn cap | stays in I |

Longest Volkov streak: median 2, max 3 answered and 4 unanswered (the cap is 4).
Knockouts per fight: median 0 answered, 1 unanswered; up to 7. No main_story fight hit the stall
report; every underleveled fight did (40 of 40), which is what that preset exists to show.

## Findings

1. **The finale is long, and Movement I is most of it.** *Simulated.* Median 181 to 193 actor turns,
   about 40 rounds of four party decisions. Movement I alone takes about 79 to 95 turns, longer
   than II and III together. With the 0.9 s pacing per action plus menu time this is likely 15 to 25
   minutes. Not measured with a person playing. Worth a decision from James on whether I should
   be that long (Posture, Contingency Plan and Second Opinion are what stretch it).

2. **The documented counterplay doesn't pay off yet.** *Simulated.* Answering Volkov's telegraphs
   (steal, slow, intercept, shield) wins 87.5% vs 90% without, and the fights are only about
   12 turns shorter. Answers do cut his streaks (max 3 vs 4) and the knockouts (median 0 vs 1), so
   they protect the party; they just don't make the fight end sooner or more surely. Caveat: the bot
   answers crudely. A person playing well would need to confirm this before any change. This
   bears on "meaningful party composition and cooperation".

3. **One difficulty holds.** *Simulated.* No preset needs grinding to win: main_story wins about
   9 in 10 with ordinary play, and losses are real (about 1 in 10) without HP inflation. The
   underleveled party never loses and never wins; the stall report gives the way out, as designed
   (test_underleveled_party_stalls_ten_cycles_without_a_knockout).

4. **Volkov reads the field, not the menu.** *Simulated + tested.* His picks spread over his whole
   kit (top moves in main_story: Initiative, Disorientation, Neutralize, Defensive Posture,
   Contingency Plan). He uses Interruption far more when the party doesn't answer (143 vs 60 uses),
   which is what an observer reacting to what he sees should do. The isolation rule (his mind
   can't see hidden state) is enforced by test_volkov_mind; this pass changed nothing there.

5. **The first street fight is safe and short.** *Simulated + verified.* 100% wins, 3 to 5 of
   Sergio's actions. Without food he ends at 19 to 54 HP; with the slice, 48 to 73, so buying it
   at Freddy's visibly matters, which is the 0.1 loop's point. The enemy is still the red
   placeholder with two moves, so enemy decision-making can't be judged here.

6. **Character differentiation shows in what each member does.** *Simulated.* Across the Gantry
   sims Darius's skills are the most-used non-attacks (Catch a Brick, Ankle Breaker, Check Your
   Pockets), Tina spends her turns on First Aid and shields, Alex on Non-Negotiable and steals,
   Sergio on One-Two and Bell Ringer. Plain Attack is still about half of all party commands,
   which suggests SP runs short often. Not judged by a person.

7. **Status visibility is thin.** *Verified (screenshots).* Party statuses show as four-letter
   abbreviations at the end of each row ("Brawl 0/4 His"), which gets cut off when a member has
   several. Enemy statuses only show when you inspect a target. There are no status icons.
   Suggestion only, no change made: icons or a second line per row.

8. **Turn order reads well.** *Verified (screenshots).* The eight-slot portrait strip with the
   current actor outlined is clear at 640x360, including Volkov's portrait in Gantry. In the
   first street fight the placeholder enemy has no portrait, only initials.

9. **Command selection and targeting work with buttons.** *Verified.* The walked run picks Attack,
   a target and an item (the slice) with move/interact presses only. Skills, Guard, Holster and the
   Team menu use the same cursor code but weren't pressed through in this pass.

10. **Damage and healing feedback.** *Partly verified.* Numbers pop over the target and the sprite
    flashes red or green (code and the earlier combat screenshots). Not reviewed in motion this pass.

11. **Controller coverage is complete.** *Verified (input map), Not tested (hardware).* Every action
    combat and the menus read has a pad binding: D-pad and left stick to move, button 0 (A /
    Cross) to confirm, button 1 (B / Circle) to back out, button 6 (Start) for the menu. No physical
    controller was available here. Escape is bound to both Cancel and Menu; inside a menu it backs
    out and outside it opens the menu, which looked right in the code but wasn't pressed on a pad.

## Not tested this pass

- A person playing the Gantry finale end to end (all Gantry numbers are bot sims).
- Real-time length of any fight.
- Physical controllers (input map only).
- Skills, Guard, Holster and Team menus driven by presses (they're driven by API calls in tests).
