# Viktor Volkov: observation, inference and belief

James's spec (2026-12-20), "Viktor Volkov: Observation, Inference and Belief Model". ADR 0023 records
the engine decisions. Code: `src/combat/boss/volkov_mind/`, executor `src/combat/boss/volkov_kit.gd`.
Tests: `tests/unit/test_volkov_mind.gd` (34 tests) and the III tests in `tests/unit/test_gantry.gd`.
Traces: `docs/volkov_traces/` (regenerate with
`godot --headless --path . -s res://tests/smoke/volkov_traces.gd`).

> Viktor knows what he has seen. He can infer what he has not seen. He never knows what the game knows.

## The six parts

| Part | Class | Touches the engine? | Job |
|---|---|---|---|
| Observation gateway | `VolkovPerception` | **Yes, the only one** | Turns each resolved `BattleAction` into `VolkovObservation`s and the present into a `VolkovScene`. Keeps fighters behind handles. |
| Encounter memory | `VolkovMemory` | No | The last 64 observations plus running per-person counts. Lasts all three movements. |
| Inference engine | `VolkovInference` | No | Reads one observation plus memory and adds evidence for or against hypotheses. |
| Belief model | `VolkovBeliefModel`, `VolkovBelief` | No | Revisable beliefs per person: strength, confidence, evidence both ways, recency, alternatives, unknowns. |
| Decision engine | `VolkovDecision` | No | Scores every move he could make now from beliefs and the scene, picks one (seeded choice among near-equals), returns an intent. |
| Action executor | `VolkovKit` | Yes | Turns the intent into a combat action through the ordinary rules. Can refuse an illegal intent; the mind is told only that it couldn't be done. |

`VolkovMind` ties memory, inference, beliefs and decisions together and owns the developer trace.

### Data flow

```
Battle.action_resolved ──> VolkovKit._saw ──> VolkovPerception.observe ──> [VolkovObservation]
                                                                               │
                                       VolkovMind.observe: memory, inference, beliefs
His turn: VolkovPerception.scene() ──> VolkovMind.decide(VolkovScene) ──> intent {move, target handle, ...}
                                                                               │
                                       VolkovKit._execute ──> Battle (ordinary rules)
```

## Information boundaries

**What crosses into his mind** (all plain ints, bools and strings):

- Observations: who (a line-up handle 0-3, himself, or "unseen"), what kind of thing
  (20 kinds: acted, connected, missed, evaded, blocked, resisted, covered, intervened,
  reinforcements requested/arrived, gear used/destroyed/saved, injury change, impaired,
  impairment removed, recovered, down, back up, coordinated), what the turn looked like
  (strike, technique, area, treatment, support, hinder, guard, cover, item, call, gun, all out),
  a per-encounter "same move again" number, a visible piece's name, a visible condition's look,
  apparent injury bands, a 0-3 size, a "telling hit" flag.
- The scene: each opponent's name, standing or down, injury band (unhurt, scuffed, hurt, badly hurt,
  critical), exhaustion band (fresh, winded, spent: posture, never SP), guarding, covering whom,
  exposed, staggered, weapon in hand, visible worn pieces (weapon and two accessories) by name,
  visible conditions by look, count of visible boosts, visibly set up by a teammate. His own
  health, stamina, statuses, cooldowns and moves (he knows his own body).

**What never crosses** (enforced by construction, not by ignoring fields):

- Exact HP, SP, Heat, charges, meters, Influence: the gateway reads health only to compute a band
  and never reads SP or meters at all. Action notes, which carry meter text and numbers, are
  never read.
- Inventory: the gateway never touches the bag.
- Accessory stat modifiers, passives, hidden equipment effects: only `display_name` of the weapon and
  accessory slots is read. The holster is never read, so a concealed handgun stays concealed.
- Skill trees, unused abilities, cooldowns, queued commands, menu state: never read. Free kit choices
  (Heat checks, Tina's standing orders) are `FREE` actions that never resolve, and statuses tagged
  `unseen` (Juke's readiness) are skipped.
- Selected targets before they're observable: he sees a turn only after it resolves.
- Damage calculations, RNG: blows become a 0-3 size against the victim's max; the mind has its own
  generator seeded from the fight's seed and never draws from the fight's.
- Hidden equipment identifiers and ability ids: party moves become a per-encounter form number
  ("that one again"); pieces become their visible name.
- Earlier attempts: a retry is a new `Battle`, so a new kit, mind and memory. There is no static
  state anywhere in the mind.
- Future turn order: he remembers who acted right after him (watched history, last 6), never the
  forecast. Initiative's "If it lands" names are shown to the player by the executor; the mind never
  sees them.

**How it's enforced:**

- The mind's classes hold no reference to the engine. `test_mind_holds_nothing_from_the_engine...`
  walks every object reachable from the mind after a full fight and fails on any Node, Resource,
  Battle, Combatant or other non-mind class.
- `test_mind_code_never_names_the_engine` scans every mind file except the gateway for engine and
  singleton names (`Battle`, `Combatant`, `CharacterState`, `GameState`, `Inventory`,
  `EquipmentData`, `StatusEffect`, `AbilityData`, `MusicManager`, `get_tree`, `load(`...).
- `test_observations_carry_only_plain_coarse_values` checks every observation of a full fight: only
  the documented fields, only plain types, only the vocabulary, only bands, only visible pieces.
- Rejections: when the executor can't carry out an intent, the trace records only the move and the
  target, never why (`test_rejected_options_tell_him_nothing_new`).
- Developer instrumentation (the trace, the F6 inspector, the Gantry lab, `report()`) only reads.
  `test_debug_instrumentation_never_changes_a_decision` plays the same fight with and without
  reading it after every action.

**Hidden-state invariance** (the critical acceptance test):
`test_identical_observations_different_hidden_state_same_decisions` builds two fights with
different HP and SP inside the same bands, every party skill on cooldown in one, Heat 0 against 3
with Juke readied, Tina's charges 9 against 0 and a different bag. The scenes are identical text;
fed the same history with the same seed, every decision and every belief is identical.
`test_a_hidden_bag_never_changes_his_fight` does the same over a whole guarded fight.

## Beliefs

Hypotheses about a person: threat, sturdy, healer, caller, guardian, evasive, predictable, spending,
disruptable, support role, gear help (about one visible piece), partner (about one teammate),
braces (takes his blows on the guard; balance pass 2026-12-20: in III a marked blow at someone he
believes braces is worth less, so he goes where the answers aren't; a big clean hit on them counts
against it).

- **Strength** = support / (support + against + 1). **Confidence** = w/(w+3) x |support-against|/w.
  Neither reaches 1. **Weight** (what he acts on) = strength x (0.5 + 0.5 x confidence).
- **Knowledge states:** unobserved (no belief exists: nothing can be countered before it's seen),
  observed, understood (confidence at least 0.45). One sighting is never understood
  (`test_one_evasion_is_observed_never_understood`).
- **Recency:** all evidence fades to 94% after each of his turns, so recent play outweighs old play
  (`test_a_party_that_switches_styles_shifts_his_read`).
- **Contradiction:** evidence against a belief he holds (strength 0.3+, confidence 0.2+) marks the
  observation `contradicted` and is kept as evidence against.
- **Absence proves nothing:** no belief is ever made from something not happening. A landed hit
  counts against "evasive" only once he already suspects it.
- **Alternatives and unknowns** are kept per belief for the developer view ("a trained reflex; a
  trick he pays for; he's reading my windup; luck"; "what it costs, how often").
- **Testing a hypothesis:** while a single-target belief is only observed, a cheap strike at that
  person gets +8 utility as a test. A miss adds support; a clean hit is a counterexample.
- **Gear inference** is correlation: help arriving after a piece was visibly operated credits the
  piece; help arriving without it takes credit back. He can be wrong
  (`test_wrong_gear_inference_then_revision`).

## Decisions

Utility under uncertainty, no difficulty modifiers, no rule changes. Each movement's fixed shape
from COMBAT_DESIGN.md reads only his own condition (I's Contingency Plan cadence while hurt, II's
Initiative upkeep and one Field Dressing below half, III's Last Resort below a third, never two area
moves in a row). Everything about the party comes from beliefs and the scene:

- **I:** Suppression and Dismissal weighted by believed threat; Divide and Conquer on the top two
  believed threats; Assessment worth more the less he knows; Calculated Risk after the blows he took.
- **II:** Disorientation and Interruption on whoever he's watched act right after him; Interruption
  marked down by how often that person shook hindrances off; Isolation when he believes two of them
  work together; No Time on someone visibly set up; Exploit and Follow Through on visible
  conditions, weighted by believed keepers; Pressure on someone he's watched guard; Crack Shot.
- **III:** first mark is whoever he believes keeps them going (healer or guardian), otherwise his top
  believed threat; he notices a marked person back up; Neutralize by target value (keeper, threat,
  caller, looks badly hurt, exposed) less respect for believed evasion; Follow-Up on someone he saw go
  critical; Crossfire after the covers he watched; Breakthrough on guarders; Crack Shot.
- **Phase risk appetite:** respect for a believed evasion discounts single strikes by 30 (I), 25 (II),
  12 (III) times the belief's weight.
- **Controlled variation:** options within 6 points of the best are a fair choice, picked by his own
  seeded generator. Same seed and same play give the same fight.

He never changes the rules of a player ability, only his choices about it.

## Required interactions

- **Juke** (Darius, Heat Action, James 2026-12-20): "should cost a turn and one Heat". The next attack
  aimed at Darius misses, whatever it is, by any enemy (a `sure_dodge` status checked in
  `Battle._strike` before everything else, then removed). He sees Darius spend a turn with nothing to
  show for it, then sees Darius get out of the way, and learns "evasive" from repeats. However sure he is, the next attack
  still misses (`test_juke_still_evades_however_sure_he_is`).
- **Tina's interventions:** Emergency Response and her other reactions run exactly as written. He sees
  her step in (her cut-in portrait: only the speaker is read) and builds a guardian or healer belief
  from that; nothing in his code disables or pre-empts her
  (`test_tina_still_steps_in_however_much_he_expects_it`).
- **Crack Shot** (II and III): aimed at a visible piece he believes matters (gear-help weight 0.2+).
  James: "low damage but guaranteed to disable an accessory for the rest of the battle". It never
  misses (power 30, PLACEHOLDER). Juke still takes it, because Darius's guarantee covers the next
  attack whatever it is. When it lands the piece is out until the fight ends
  (`Battle.disable_gear`), unless Tina's usual skills already deny it: James, "it's not a save. it's
  her usual skillset pre-empting and denying crack shot". Reading used: her preventive care already
  on the target (a status of hers tagged `prevent`: Scene Safe, I've Seen Worse) keeps the piece in
  play, with no charges and no reaction (`TinaKit.denies_gear_disable`). He sees it denied, and by
  whom, and that feeds his guardian belief about her.
- **ChirpTec** (Alex) and **TXTR** (Sergio) exist as accessories with the `handheld_device` tag: worn,
  they're visibly operated when the wearer calls for help.
- **Sergio and Alex:** Sergio's build isn't known to him; he reads it from what Sergio does. Playing
  against type (guarding, then bursting) moves the beliefs, so the player can mislead him.

## Phases and retries

Memory, beliefs and the generator carry through the handoffs; only the movement's priorities and its
per-movement counters change (`test_memory_and_beliefs_carry_through_the_handoffs`). Each bar is the
movement's own bar from ADR 0021, never inflated. A retry starts clean
(`test_a_retry_remembers_nothing`).

## Readability for the player

No belief numbers. The player reads him through what he does and says: "Volkov notices Tina is back up.",
the marked target on telegraphs, Crack Shot naming the piece, "If it lands: ..." for Initiative,
"Next: Contingency Plan." one action ahead, and the composure and portrait beats from ADR 0021.
Since the balance pass the HUD also counts an announced move's window in party moves and shows
what's on him; those are field facts, not his beliefs (docs/GANTRY_BALANCE.md).

## Developer instrumentation

- **F6 inspector** in combat (`EnemyMind.explain` delegates to `VolkovKit.explain_mind()`): memory size,
  observations, belief count, last and worst decision time, the top beliefs with evidence and
  alternatives, the last trace entries, the last option list, and what the gateway withheld.
- **Gantry lab** (DEV: GANTRY PLAZA): the report shows the mind summary and the top six beliefs.
- **Trace** (`VolkovMind.trace_text()`): every observation batch with the belief changes it caused, the
  movement changes, and every decision with the scored options and reasons. Reproducible: same seed,
  same play, same text (timings are optional).
- **`VolkovKit.report()["mind"]`**: beliefs, memory size, observations, decisions, average and worst
  time, the trace.

## Performance (measured 2026-12-20, this container, headless)

From `docs/volkov_traces/SUMMARY.md` (seed 1000) and `test_decisions_are_fast_and_memory_bounded`
(three all-bonds fights, 71 decisions): average decision about 0.15 ms, worst under 0.5 ms. Memory is
capped at 64 observations, beliefs stay at about 20-26 for a whole fight, the trace at 300 entries.
The test fails above 3 ms average or 50 ms worst.

## Assumptions

- Visible gear is the weapon and both accessory slots. Clothes don't identify a piece's effect; the
  holster is concealed.
- A party member's cut-in portrait during someone else's action is what an intervention looks like.
- Fear, morale and the escalation roll are unchanged (ADR 0022). His draw is prompted from what he
  sees (one opponent left, or all of them badly hurt), never from exact numbers.
- Juke applies to any attack aimed at Darius, area moves and counters included, as the spec says
  "the next attack targeting Darius".

## Blockers and unresolved balancing (for James)

Decided by James 2026-12-20: Juke costs a turn and one Heat; Crack Shot is low damage, never misses
and disables the piece for the rest of the fight; Tina's usual skills deny it, it isn't a save.

1. **Crack Shot's numbers**: power 30, cooldown 3, II and III only. PLACEHOLDER.
2. **Which of Tina's skills deny Crack Shot**: implemented as her preventive statuses (Scene Safe,
   I've Seen Worse) already on the target. If James means something else (a reaction that spends
   charges, or her orders), it's one function to change.
3. **Juke against Crack Shot**: both are "guaranteed"; Juke wins (it's Darius's next-attack guarantee).
4. **Sergio's summons**: he has none, so a Monk/Summoner hybrid can't be played. TXTR's summon-wait
   effect is dormant ("Sergio has no summons yet."). ChirpTec's +15% summon effectiveness is stored as
   `call_power 15` and isn't applied to Alex's calls yet.
5. **Prior knowledge**: he knows nothing about the party before the fight. If the story gives him
   intel (his people watched them), that should be authored by James; there's no interface yet.

Alex's contact calls are party calls: with a ChirpTec on, each call is seen as the piece being used,
so Crack Shot can come up in real play. The test bot never calls, so the traces don't show it.

## Limitations

- Evidence weights are hand-set; they read sensibly in the traces but haven't been tuned against
  playtests.
- Strategy variation is tested through observation streams, and through the bot with and without its
  answers; a dedicated monk or summoner bot needs the missing mechanics above.
- Duo moves reach him as "coordinated"; Team commands and duo ultimates show as an all-out turn.
