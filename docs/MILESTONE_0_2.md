# Milestone 0.2: combat foundation

James, 2026-12-18. `docs/COMBAT_DESIGN.md` is the design authority. Everything in 0.1
keeps working. Build for four active party members from day one, even while only Sergio
and Alex are playable. The architecture must allow out-of-turn reactions, consecutive
enemy actions, turn manipulation and multi-phase bosses without a rewrite.

| Step | Work | Status |
|---|---|---|
| 1 | Dynamic SPD-based turn order with eight visible upcoming actions | Done (ADR 0010) |
| 2 | Action recovery costs and turn-order previews | Done (ADR 0011) |
| 3 | Shared commands for all four party members | Done; Signature and Ultimate run the kits |
| 4 | Buffs, debuffs, status effects and their durations | Done |
| 5 | Party targeting, interception, incapacitation and revival | Done |
| 6 | Character-specific signature mechanic support | Done (ADR 0012) |
| 7 | Individual movesets and ultimates | Done: all four kits as documented (ADR 0012) |

## Step 1 notes
- `src/combat/turn_timeline.gd`: the queue. `Battle` (party of up to four) uses it; the
  combat screen shows the next eight actions along the top, the acting one framed.
- Tests: `tests/unit/test_turn_timeline.gd` (including "preview and actual order agree"
  from the playtest checklist), plus party and streak cases in `test_battle.gd`.

## Foundation pass (James, 2026-12-19)
James asked for steps 1-5 together plus seven stats, portraits in the queue and a
development combat lab, no kits. See ADR 0011.

- **Combat lab**: debug builds, title menu "DEV: COMBAT LAB" (`src/debug/combat_lab.tscn`).
  Tick party members, set enemy counts with left/right, toggle Escape, start. Each fight
  uses a fixed seed that goes up by one, so a fight can be replayed.
- **Data**: `tools/build_combat_lab_data.gd` writes Alex, Darius and Tina from the aptitude
  table and the PLACEHOLDER lab skills, statuses, enemies and revive item.
- **Tests**: `test_combat_rules.gd`, `test_turn_timeline.gd`, `test_combat_lab.gd`, and
  the party, preview and four-member cases in `test_battle.gd` and `test_combat_scene.gd`.
- Not yet: ghosts for delayed turns, enemy observation and morale, firearms, duo
  attacks, meters, bonus actions, multi-phase bosses (the timeline's remove/add already
  covers a phase handoff).

## Kits pass (James, 2026-12-19)
James asked for all four kits exactly as documented. See ADR 0012.

- **Sergio**: four styles (Brawler, Boxer, Enforcer, Operator) with ranks 1-3, one free
  style change per turn (Adaptability), Made in Queens from four marks (weakness,
  interception, a skill in a new style; one per action), one hit and backdrop per
  completed neighborhood, all ten skills.
- **Alex**: Influence 2 of 6 (+1 command/assist/negotiation, +2 first buff theft, one
  award per action), ten contacts with six equipped, costs 1-3 and cooldowns 2-4 Alex
  turns, the documented call lines, Everybody Eats, all ten skills including Hostile
  Takeover (pick the buff) and The Sit-Down (needs `EncounterData.terms_possible`).
- **Darius**: Heat 0-5 with every rule and cumulative tier, First Come First Served, Fresh
  Out the Box, all twelve skills including Double or Nothing (bonus action or a lost turn,
  no bonus from a bonus), Final Sale and Run It Back, Everything Must Go with the chain
  handoff (or pocketed if Sergio is down) and the always-critical scuff.
- **Tina**: three Triage charges, four standing orders with on/off, priority and reserve,
  Emergency Response first during the hit, recharge rules, Long Shift, Professional
  Courtesy, Do No Harm, all twelve skills, Golden Hour with the colour drain.
- **Presentation (temporary)**: portrait cut-ins with the documented lines, Made in Queens
  backdrops, Everything Must Go move callouts, flashes, the colour drain, two blocks for
  the convoy, meters in the party panel.
- **Lab**: kit rows for Sergio's style, rank and neighborhoods, Alex's ten contacts (six
  at a time), the funeral flag and relationship, Darius's sneakers, Tina's reserve, "meters
  start full", terms possible, the shared test skills, a PLACEHOLDER boss, and enemies with
  weaknesses and items to steal.
- **Data**: `tools/build_kits_data.gd` writes the skills, statuses, contacts and kits and
  attaches them to the four character files. Numbers are first-pass playtest values.
- **Tests**: `test_kits.gd`, plus the menu runs in `test_combat_lab.gd`.
- Has data, no system to act on yet: Friends and Family (shop prices), Sold Out (drops),
  Situational Awareness (ambushes). Teachers, duos, firearms and the Gantry phases are
  later work.

## Equipment pass (James, 2026-12-19)
James asked for the full equipment system from COMBAT_DESIGN.md. See ADR 0013.

- Eight slots (seven plus the holster), restrictions by character (the watch for Sergio or
  Alex, personal pieces for their owners, Tina refuses blades and handguns).
- `Party`: one shared inventory, unique pieces that exist once, unsellable and
  undiscardable heirlooms, 100% Genuine left out of bulk sales, a wardrobe of looks shown
  as cosmetic overrides without changing stats.
- Comparison in the item menu: stat changes, passives gained and lost (who benefits,
  which actions) and the party's next turns before and after.
- Migration: the prototype's pieces moved to Top, Weapon and Accessory; version 1 saves
  load into the new slots.
- Data: the ten standard accessories, Ettore's Watch and the four personal pieces, the
  four neighborhood finds and the six Around Queens finds, the clothing for the four
  sample loadouts plus Sergio's Gantry loadout. Numbers are first-pass.
- Ettore's Watch in full: +10% base stats, automatic interception after a drop below 25%,
  marked after fatal protection and before Stabilize, deliberate cover first, spent even
  on a dodge, group damage and damage over time bypass it, cleared on knockout, handed
  between Sergio and Alex between fights, face shown beside the protected ally.
- Lab: a loadout row and an extra-piece row per member, and who wears the watch. A
  PLACEHOLDER heckler inflicts Blind, Despair and intimidation and delays turns, for the
  immunity and Local 79 pieces.
- Tests: `test_equipment_system.gd`.
- Dormant (no system yet): Two-Way Pager, 100% Genuine's appraisals and bluffing,
  Anti-Skip's interruption guard, the Signet Ring's terms odds. Firearms and collectibles
  are later (melee weapons: next section).

## Melee weapon pass (James, 2026-12-19)
James asked for the complete melee weapon system from COMBAT_DESIGN.md. See ADR 0014.

- Seven families with basic-attack grades (bare hands quick, nightstick standard,
  sledgehammer heavy), proficiency bonuses, Fist weapons' weaker Guard, who favors what.
- 37 ordinary finds, each with its reason to keep it (PLACEHOLDER descriptions).
- The eight grails with the design's descriptions verbatim: La Chancla (Cuando Lleguemos a
  Casa: Dread countdown on every enemy, one unavoidable hit after their third turn), The
  Golden Gloves (moved to `weapons/grails/`), The Shop Steward (Site Clearance mark), The
  Kid, The Heavyweight, Sunday Best, The Sunday Gravy, Fold the World (BAH GAWD, 18 SP).
- The four personal ultimate weapons: His Father's Hands (the empty weapon slot once
  `unlocked_his_fathers_hands` is set), The Walking Stick (I'm Here), Paid in Full (Put It
  on My Tab), Night Shift.
- Persistent flags: masteries, His Father's Hands, `acquired_<id>`. Developer unlocks in
  debug builds (`DevUnlocks`, lab "Saved game" rows). A weapon row per member in the lab.
- Combat scene: Guard asks whom to cover (and which cooling contact for Alex), Put It on My
  Tab asks for the enemy, Dread shows on targets, attack previews use the weapon's recovery,
  previews list the passives that apply. Item menu: the empty weapon slot reads bare hands
  or His Father's Hands, weapon cards show family, recovery and proficiency; comparisons
  show attack recovery and the turn order with it.
- Tests: `test_weapons.gd`.
- Not wired (no content yet): quest rewards, the 2002 revisit scene, the exhibition fight,
  the design's dialogue lines. Firearms and the Taser are still later.

## Firearm pass (James, 2026-12-19)

- Handgun escalation per COMBAT_DESIGN.md, see ADR 0015. Data from `tools/build_firearms_data.gd`
  (run after build_weapons_data). Six PLACEHOLDER handgun models plus The Gentleman's .45.
- Combat screen: Holster command (Draw, Fire, Reload, Holster, Taser moves), escalation line,
  enemy GUN tags, Fire warnings. Lab: armed punk and armed thug, holster pick, forced morale,
  "taser" saved-game row.
- Tests: tests/unit/test_firearms.gd covers both morale outcomes, enemy-initiated escalation,
  disarming, simultaneous free draws and firearm-free victory.
- Later: Shots Fired music, dialogue beats, Panic recovery by relationship, boss phases, save
  format for loaded rounds and cartridges.

## Enemy intelligence pass (James, 2026-12-19)

- Tiers I-VI, archetypes, traits, telegraphs, cooldowns, patterns and morale per ADR 0016.
- Data from `tools/build_ai_data.gd` (after build_firearms_data): PLACEHOLDER enemies for each tier
  and encounters data/encounters/dev/ai_tier_1..6.tres. Lab: "AI test encounter" and the F6
  enemy-mind inspector.
- Tests: tests/unit/test_enemy_mind.gd (each tier, no-cheat, cooldowns, telegraph timing, every
  morale reaction, every representative encounter resolving with unscaled stats).

## Relationship and progression pass (James, 2026-12-19)

- Six arcs, rewards, Sergio's teachers and neighborhood trees, Alex's network, Darius's wholesale,
  Tina's medical training, six pair attacks and Thicker Than Blood per ADR 0017.
- Data from `tools/build_progression_data.gd` (after build_ai_data). Quests fire events by id.
- Relationship menu from the item menu; lab rows for every arc, tree and event.
- Tests: tests/unit/test_progression.gd.

## Valuables economy pass (James, 2026-12-19)

- All 18 catalog items from docs/data/valuables.json, a Valuables category, Resale with Darius's bonus,
  Sell All with a confirmation breakdown, buyers and six shop templates, persistent loot containers
  and truck cargo, drops, theft and event rewards per ADR 0018. The stereo never sells.
- Data from `tools/build_valuables_data.gd` (after build_progression_data).
- Tests: tests/unit/test_valuables.gd.

## Whitestone neighborhood pass (James, 2026-12-19)

- 14th Avenue west (149th St to 150th St) and east (150th St to Clintonville St), walked onto from
  either end of 14th Avenue on the 150th Street map; deli, barber, electronics shop and the 2002
  Morales apartment. Three tracked side stories, ambient regulars, the 2002 street hockey callback,
  the hall closet, the coat-hook jacket and the mechanic's lessons per docs/levels/WHITESTONE.md
  and ADR 0019.
- Data from `tools/build_whitestone_data.gd` (after build_valuables_data); scenes from
  `tools/whitestone/make_14th_ave.py`, `tools/build_street_art.gd -- ...`, `tools/build_whitestone.gd`,
  then `tools/build_150th_street.gd`.
- Tests: tests/unit/test_whitestone.gd.

## Optional challenges and personal weapon stories (James, 2026-12-19)

- The retired boxer's exhibition (The Golden Gloves), the underground wrestling ladder (three
  bouts and the title, Fold the World), a mastery bout for each of the six training trees (The
  Sunday Gravy from Jackson Heights), rematches, a Challenges log in the item menu, and The Walking
  Stick, Paid in Full, Night Shift and a PLACEHOLDER Sergio personal story for His Father's Hands.
  Details, placeholders and open questions in docs/CHALLENGES.md; design in ADR 0020.
- Data from `tools/build_challenges_data.gd` (after build_whitestone_data); scenes from
  `tools/build_queens_venues.gd` (after build_whitestone).
- Tests: tests/unit/test_challenges.gd.

## Gantry Plaza final battle (James, 2026-12-19)

Viktor Volkov's three movements (I. Just Business, II. Collateral Damage, III. His Father's Son) per
COMBAT_DESIGN.md and STORY_BIBLE.md. ADR 0021, docs/GANTRY.md (priorities, counterplay, numbers,
checklist-to-test map, placeholders, questions, missing art), tests/unit/test_gantry.gd. Data via
tools/build_gantry_data.gd (last in tool order). DEV: GANTRY PLAZA on the title (debug builds).

## Escalation roll (James, 2026-12-19)

Draws are never automatic and never made by the system: each character decides on its own turn
(kit, intelligence or simple pick). A "Who draws first" trigger prompts a roll of fear, aggression, morale
and the encounter's lean, once per fear band (ADR 0022, tests/unit/test_escalation_roll.gd).
Volkov uses the same roll. After I he straightens his tie (James).

## Volkov's observation model (James, 2026-12-20)

Volkov decides from what he has seen: a one-way gateway (VolkovPerception), bounded memory,
inference, revisable beliefs and utility decisions, with no engine references in his mind (ADR 0023,
docs/VOLKOV_MIND.md, tests/unit/test_volkov_mind.gd, traces in docs/volkov_traces/). Adds Darius's
Juke (a turn and one Heat), Crack Shot (II and III: light, never misses, disables an accessory for
the fight, denied by Tina's preventive care), ChirpTec and TXTR. Open: Sergio's summons, Crack Shot's
numbers.
