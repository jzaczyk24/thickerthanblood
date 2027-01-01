# Gantry Plaza: Viktor Volkov

The final encounter, built from COMBAT_DESIGN.md (the Volkov section and the playtest checklist)
and STORY_BIBLE.md (the Gantry exchange). ADR 0021 records the engine decisions. Every number here
is a first-pass playtest value and lives in data written by `tools/build_gantry_data.gd` (run it
last in the tool order, after `build_challenges_data.gd`).

## How to play it

- **Story path:** the transfer bridge in the park (below) starts
  `src/levels/gantry/gantry_finale.tscn` (`GantryFinale`). Across the River plays,
  the bible's exchange runs in the dialogue box (`data/dialogue/gantry_finale.txt`, verbatim), the
  game keeps a pre-fight snapshot, then the fight starts. Victory plays
  `data/dialogue/gantry_after.txt` (PLACEHOLDER). Nothing sets the free-night flags yet, so normal play
  cannot reach it.
- **Development build:** title screen, Development Slices, **Gantry Plaza (GP01)**: day, sunset,
  midnight, before the confrontation, each movement, the full fight, the shot-by-shot review and
  the whole finale. Each has its own save slot. Pause menu, Development, cycles the light.
- **Debug lab:** title screen, `DEV: GANTRY PLAZA` (debug builds only) opens the Gantry lab
  (`src/debug/gantry_lab.tscn`): preset, starting movement, bar HP, seed, conversation on or off.
  Same preset + same seed = the same Volkov decisions.

### Presets (`data/gantry/presets/`)

| Preset | What it is |
|---|---|
| main_story | Four members, ordinary gear from shops and main-story rewards, no bonds past the story, no firearms, no grails, Sergio rank 1 |
| main_story_watch | Same, Alex wears Ettore's Watch |
| all_bonds | Same level and gear, every bond at its top rank |
| underleveled | Sergio and Tina at 60% stats, for the stall report |
| tina_alone_iii | Tina by herself in III, for the counter finish |
| phase_ii / phase_iii | main_story starting in II or III |
| endgame | Rank 3 Sergio, six neighborhoods, His Father's Hands |

## The park (GP01)

Eight 640x360 screens in `src/levels/queens/gantry/` (the approach keeps the path
`src/levels/queens/gantry_plaza.tscn`), entered from LIC's 49th Avenue. Geometry and doorway pairs
are in `src/levels/gantry_park/park_plan.gd`; rebuild with `tools/build_gantry_park.gd`. Art is
James's, in `assets/environment/gantry/` (source package `docs/production/GP01/`). ADR 0052.

| Screen | Connects to |
|---|---|
| Approach (49th Avenue) | LIC street, entrance |
| Entrance | approach, promenade |
| Promenade | entrance, overlook, pier, plaza |
| Pier, Overlook, Tracks | one side route each |
| Plaza (twin gantries) | promenade, tracks, arena |
| Arena (transfer bridge) | plaza |

- **Hours:** day, sunset, midnight, each with its own plates and crowd (lunch and jogging crowd by
  day, couples and viewers at sunset, a few at midnight). No story beat sets sunset yet
  (`gantry_time` is reserved for one).
- **Point of no return:** with all four `free_night_*_done` flags set it is midnight, the bridge is
  empty of civilians, and "Across the River" asks before starting. It saves first, plus a copy at
  `<save>.before_gantry`. After a win it does not ask again.

## The finale's staging (GP01)

`GantryStage` holds the 13 shots: the establishing plate, the settlement (the four on the left,
Volkov on the right, portraits Sergio left and Volkov right), the three movements' 640x260 battle
plates, the cut to Alex on the left before Sergio smiles, the aftermath with whoever really landed
the last hit, and His Father's Son. Volkov's fate is left open: he is not shown afterwards. The
weather across the plates and the two-brother last composition are provisional.

## The three movements

Each movement is its own `BossPhaseData` with its own `CharacterData` (stats, HP bar), music cue,
beats, lines and rules. A knockout blow on a bar is held (`hold_knockout`) and becomes the handoff:
new data, full bar, commitments, plans, bonuses, cooldowns and his buffs cleared, Volkov pushed back
one full turn, phase lines played. Party HP, SP, statuses, knockouts and items carry over.

| | I. Just Business | II. Collateral Damage | III. His Father's Son |
|---|---|---|---|
| HP | 240 | 200 | 300 |
| ATK / DEF / SPD / TEC | 9 / 17 / 12 / 20 | 18 / 12 / 20 / 17 | 28 / 12 / 17 / 15 |
| Music | I (loops bars 5-12, leaves through 13-16 into II) | II | III (loops 17-24, cadence from 25 on victory) |
| Lethal | Never: party HP floors at 1 against him | Yes | Yes |

Since ADR 0023 every choice about the party comes from what he has seen (docs/VOLKOV_MIND.md);
the lists below are what each movement values, scored as utilities, not a fixed order.

### I. Just Business: targeting priorities

Contingency Plan every third action once he's hurt, always announced one action ahead
("Next: Contingency Plan.", intent "Contingency Plan next"). Otherwise, in order:

1. Courtesy (cleanse), never twice in a row.
2. Posture (defense up).
3. Second Opinion (slow regen, 2 a turn).
4. Suppression on the threat he believes strongest (SP drain 12).
5. Divide and Conquer.
6. Assessment.
7. Calculated Risk, after two or more single physical hits on him (drops his guard: punish it).
8. Dismissal.

Contingency Plan restores 15% of the bar, less 5% for each disruption the party landed on him
since the last one (a buff taken, a fresh slow, a stagger, a stun), never below 5%; the HUD shows
"plan disrupted xN" and the plan says what it bought him. Suppression can be covered (I Got You
takes the drain). A fresh slow costs him 10 work once between his turns ("loses his footing").
Balance pass 2026-12-20, docs/GANTRY_BALANCE.md.

**Counterplay:** strip or outlast Posture, disrupt the plan before it comes round (steal a buff,
slow him), keep SP topped up against Suppression, spread damage so Calculated Risk opens. **Stall:** an underleveled party that goes 10 cycles without real progress
gets the stall report (keep fighting / retry from the pre-fight save / return to Queens).

### II. Collateral Damage

- **Initiative** (+120% SPD for 6 turns), telegraphed with "If it lands: <names>" so the queue
  preview shows the streak. Stealing or removing it changes the preview.
- **Disorientation** (-20 accuracy, -35% SPD, 3 turns), then **Interruption** on the next party actor.
- **Field Dressing** once, below 50% (his only heal of the fight, 8%).
- **Isolation** every fourth action while the party has bonds (turns off duos).
- **No Time** only while more than one member stands.
- **Exploit** (220) a target with two or more harmful statuses (+25% per status).
- **Follow Through** (200) on anyone with a harmful status; sets a bonus action; a miss clears it.
- **Disorientation** 140, **Interruption** 120. While his Initiative runs he values striking an
  opening higher (he presses the tempo he has).
- **Pressure** on frequent guarders (halves SP gained from Guard and attacks).
- Untreated, he runs three or four actions in a row, never five: at `max_streak` the bonus is cleared
  and the soonest party member gets a turn in ("X gets a turn in.").

**Counterplay:** cleanse Initiative or slow him, keep harmful statuses off one target, guard less
when Pressured, revive fast (his staged line on Tina's first revive).

### III. His Father's Son

- His first mark is whoever he has seen keeping them going (healing, reviving, stepping in), else his
  biggest believed threat; when that person is back up he notices and marks them again. Usually
  that's Tina, because he watched her do it, never because of who she is (ADR 0023,
  docs/VOLKOV_MIND.md).
- Targets by believed value (keeper, threat, caller, looks badly hurt, exposed) less respect for
  believed evasion. A locked target that falls before the blow lands turns him on another ("turns on X").
- **Neutralize** (420, heavy, telegraphed, two party decisions to answer it): the big lethal one.
  Answer with I Got You, guard, a dodge, or kill him first.
- **Kill Zone** (230, all) on even actions, never two area moves back to back.
- **Last Resort** 330.
- **Commitment and consequences** (balance pass): an announced blow nobody answered lands clean and
  he presses on (a bonus action, never after Last Resort); one that's answered (missed, dodged,
  guarded, covered, or the party was already shielded against a wide one) overextends him: he's
  open and his next turn comes 35 work later. He learns who braces (the BRACES belief) and marks
  someone else.
- **Last Resort** below 34%: waits until every living member has acted (it's a full party telegraph).
- **Follow-Up** on someone who went critical earlier; **Crossfire** after two covers (hits through
  the protector); **Breakthrough** against guarders (bypasses 50% of guard).
- Never heals. Every telegraph leaves at least one recovery window.
- **Survival Instinct**: takes less damage as he gets desperate.

**Counterplay:** cover Tina, keep her alive or ready to be revived, don't sit in guard, spread out
covers, save a burst for Last Resort.

### Sergio's composure (III only)

`his_fathers_son` (permanent while III lasts): +15 accuracy, immune to fear and intimidation, SP 8
when he steadies after a committed style change (once a turn), 35% less damage when he intercepts.
If Sergio draws a handgun first: "VOLKOV: Are you going to use it?"

### Volkov's deterioration

Eight beats across the fight follow his health, each with a portrait frame (neutral, smile, anger,
veal) and staging lines played as cut-ins. III ends with the PLACEHOLDER Russian shout. The HUD cuts
to Alex's portrait for 1.2 s before the smile beat.

## Every movement: openings (balance pass, 2026-12-20)

- Stepping in front of his blow leaves him open (the next hit on him gets the exposed bonus).
- A hit on someone Tina already protected (Scene Safe, I've Seen Worse, Second Wind) brings her next
  turn 15 work forward ("Tina was ready for it"); her preventive care also takes 25% off his
  offensive moves on that person.
- All of it is in VolkovKit and follows from what happened on the field. His decisions never read it.

## The boss HUD

Three bars (independent, labelled I/II/III), movement title, intent in words with when it lands
("lands after 2 more party moves"), what's on him (his statuses, "plan disrupted xN" in I), OPEN on
his name while he's exposed, a floating word where a counter worked (Open, Off balance, Ready, Plan
off, Presses), full status names under each party row, two portraits
(Sergio left, Volkov right), staging line, party marks as "TARGET" / "ALL" in words (no color
needed), stall panel. Music follows the phase: section loops hold a long movement, I jumps to its
last four bars to lead into II, victory jumps to III's bar 25 cadence, defeat cancels transitions.

## Playtest checklist mapping

Gantry rows of COMBAT_DESIGN.md's checklist, and the test in `tests/unit/test_gantry.gd` that covers
them. Rows about other systems are covered by those passes' tests (firearms, equipment, kits).

| Checklist row | Test |
|---|---|
| Clear Gantry bare-handed; Golden Gloves; one bypass; watch on either brother | test_golden_gloves_clear_and_give_one_defense_bypass, test_watch_on_either_brother_still_wins |
| Change Gantry phases with a handgun out; one escalation | test_escalation_state_persists_across_movements |
| Clear unarmed with an empty holster; Gentleman's .45 gives nothing | test_main_story_party_with_ordinary_gear_wins, test_gentlemans_45_in_the_holster_gives_no_passive_benefit |
| Both brothers against Neutralize | test_iii_marks_tina_first_and_i_got_you_takes_it, test_watch_on_either_brother_still_wins |
| Main-story gear vs all bonds, same boss parameters | test_main_story_party_with_ordinary_gear_wins, test_all_bonds_party_wins_and_has_more_ways_to_answer, test_bonds_change_the_party_never_volkov |
| Same seed, vary hovers and unseen inventory | test_same_seed_same_decisions_whatever_the_cursor_or_bag |
| Retries clear history, keep tuning | test_retry_starts_fresh, test_retry_restores_the_pre_fight_state |
| Volkov refuses terms | test_volkov_refuses_terms_and_never_surrenders |
| Legitimate three-turn boss win | test_legitimate_short_win_stays_possible |
| Working pre-boss save | test_retry_restores_the_pre_fight_state, test_stall_report_offers_a_way_out |
| Clear I with Darius, Alex and Sergio | test_darius_alex_and_sergio_can_each_clear_i, test_i_never_knocks_anyone_out |
| Stall an underleveled party ten cycles; explanation and exit | test_underleveled_party_stalls_ten_cycles_without_a_knockout, test_stall_report_offers_a_way_out |
| II untreated three to four, never five; preview changes | test_ii_untreated_runs_three_or_four_never_five, test_initiative_shows_its_queue_and_stealing_it_changes_the_preview |
| III: intercept for Tina, revive, next target, defend a telegraph | test_iii_marks_who_he_saw_keeping_them_going_and_i_got_you_takes_it, test_iii_notices_tina_back_up, test_iii_targets_follow_beliefs_and_leave_out_the_fallen, test_last_resort_waits_for_every_living_member |
| Win with each final hitter | test_every_member_can_land_the_last_hit, test_tina_alone_can_end_it_on_a_counter |
| Cross every bar with multi-hit, counter, team ultimate; one transition, portraits, music | test_multi_hit_crosses_one_bar_only, test_a_counter_can_cross_a_bar_once, test_ultimate_crosses_a_bar_once, test_breaking_a_bar_hands_off_once_and_keeps_the_party, test_eight_beats_in_order_with_the_right_frames, test_hud_music_follows_the_phases_and_defeat_cancels |
| Record phase duration, damage per heal cycle, streak, KOs, unused skills | test_report_has_everything_the_checklist_records (`BossKit.report()`, shown in the lab) |

Not automated: "player understanding after each loss", remapped controls, adjustable text and
skipped animations (no settings menu exists yet). The duo and four-person finish rows wait on duos.

## Simulation results

See docs/GANTRY_BALANCE.md (five play policies, 500 paired seeds, before and after the balance
pass). GantryBot is kept for the older tests that drive single turns; winnability tests use the
sim policies (tests/support/gantry_policy.gd).

## Placeholders

- Volkov's Russian shout in III (beat 6).
- Sergio's after-fight moment (`gantry_after.txt`).
- Ability and status names that the docs describe but don't name exactly are in data, marked in
  their descriptions.
- ~~Volkov has no battle sprite~~ (2026-12-20: James's three phase sheets, baked to 48x64).

## Questions for James

Answered 2026-12-19: the Russian shout stays a placeholder until James's script; after I he
straightens his **tie** (the jacket is folded on a bench); he's the final boss and the last enemy,
and his handgun goes through the escalation roll (ADR 0022) like everyone else's, never automatic.

Still open:
1. "His eyes stay on her." is trimmed from a longer direction at II's close. OK?
2. The score notes put holds before I's last four bars and before III's bar 25; the renders don't
   have them, so the game loops rendered bars (I 5-12, III 17-24). Want dedicated hold stems?
3. Who speaks at the end, and what?

## Battlefield art (polish pass, 2026-12-20)

- **Backdrop:** James's GP01 plates, one per movement
  (`assets/environment/gantry/battle/`), set in the boss data by `tools/build_gantry_data.gd`.
- **Volkov:** `tools/bake_volkov_battle.gd` box-averages James's three 1536x1024 sheets
  (art/enemy-palettes, `assets/combat/enemies/source/`, .gdignored) to 192x128 sheets of 48x64 cells
  in `assets/combat/enemies/volkov/`, one SpriteFrames per movement on `volkov_i/ii/iii.tres`. The
  scene swaps the sheet on `BossKit.phase_changed`: composed (I), roughed up (II), torn shirt and
  sweat (III). Poses: idle, guard, strike, hit, then I tie / beckon / sleeves / blood, II crouch /
  lunge / winded / point, III shout / lunge / winded / down. Only idle, guard, strike, hit, winded
  and down are triggered by the combat scene; the rest are baked and named for staging later.
- **Sergio settles** (`CombatScene.set_calm`): I holds his guard at rest with quick breaths, II his
  ordinary stance, III slow breaths. This rides on the portrait progression that was already there
  (rage, grief, breath, smile, focus, resolve). My reading of "progressively calmer" with the poses
  that exist; a dedicated calm stance would say it better.

## Missing art

- A calm, settled Sergio battle stance for Movement III (the sheet has idle, guard, strike, hit,
  watch, intercept, winded, down).
- Volkov windup and knockout poses as such: III's kneeling "down" stands in for the knockout;
  there is no windup cell, so telegraphs show his idle.
- The bottom-row moments (tie, beckon, sleeves, blood, point, shout) aren't staged to beats yet.
