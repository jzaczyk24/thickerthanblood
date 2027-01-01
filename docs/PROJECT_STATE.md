# Project state

Short, current snapshot for anyone (human or agent) starting work. Update at milestones:
a PR opened or merged, a blocker found or cleared, a decision made. History lives in git,
the ADRs and the milestone docs, not here.

_Last updated: 2027-01-01._

## Active work

Full combat roster (James, 2027-01-01, "pull and merge"): PRs 136 (fourteen challenge opponents) and
137 (fifteen street records) are integrated. Signature, guard and handgun poses are bound in
`src/combat/enemy_poses.gd`; `tools/capture_roster.gd` plays every fight and checks the sprites. Signed DEV
build for James's playtest. Art still wanted: Mastermind (VI) and the lab Boss have no drawn fighter,
the chapter bosses only stand, and street enemies show initials in the turn order.

New title theme (James, 2027-01-01) on `claude/project-thread-7m8avb`: Before Eleven (Refinement),
cue 31, replaces cue 17 on the title screen; cue 17 is kept. James merges.

QNS02 (James, 2026-12-31) on `claude/project-thread-3uru4q`: one integration branch with PRs
117 to 124 and 126 (all fourteen challenge opponents), plus a signed DEV build for controller playtesting. Open choices and
art requests: [QNS02.md](QNS02.md). James merges.

Queens integration and combat overhaul (James, 2027-01-01), same branch and PR 125: PRs 127 to 130
(Stag Lodge, EMS station, Transit 02, 64x64 party battle sheets). Open items: [QUEENS03.md](QUEENS03.md).

Malba estate (2026-12-31) on `claude/project-thread-bm2eps`: PR 117's thirteen places are in the game
(ADR 0051). The drive list's Malba arrives at the estate gate; Alex's coupe drives back. The year follows
the story; "after Ettore" waits on `story_ettore_dead`, which nothing sets yet. The DEV pause page can pick
the year and ring the doors. Controller playtest by James still to come; he merges.

GP01, Across the River (James, 2026-12-31) on `claude/project-thread-lkcpnz`, stacked on the art PR
#119: eight-screen Gantry Plaza at three hours, the finale staged on James's plates, a development
selector. [GANTRY.md](GANTRY.md), ADR 0052. James playtests the signed DEV build and merges. Open:
the four free-night sequences are not built (nothing sets their flags), no story beat sets sunset,
the confirmation line needs James's approval.

Soundtrack listening mode (James, 2026-12-31) on `claude/project-thread-0mlb5j`: Development
Slices, Soundtrack, in the DEV build only. Lists every cue the game loads; White Label stays reserved. James merges.

Lamb Chop music (James, 2026-12-30): three original records approved. Imported Goods plays in the
DiStefano office, Market Price in Darius's Jamaica storefront, and White Label is reserved until
Hot Off the Burner and a car stereo exist. New standard for sampled music:
[production/music.md](production/music.md). James still has to hear the loop seams and levels in game.

Overtime Sports easter egg (James, 2026-12-30, PR 113): an optional KID by the left rack; Darius answers
when he is along. Hearing it through sets `overtime_kid_met`, silently. Goes into the next DEV build.
Substory #02, Hot Off the Burner, is approved backlog in the story bible (Draft 0.20, entry `069`);
not built. The kid has his own field art (PR 114); the supplied portrait
is imported but unused, held for the substory pending approval.

Story bible Draft 0.19, the open narrative priorities and narrative governance (`AGENTS.md`) are
merged (#111, which replaces #110).

Queens Pedestrians (James, 2026-12-30) on `claude/project-thread-355ans`: PR 108's four casts
walk Astoria, Jackson Heights, Jamaica and Long Island City (`tools/queens_crowd_builder.gd`,
`crowd` in `tools/data/queens/*.json`, notes in [queens_crowds](queens_crowds/README.md)).
Controller playtest pending. Open: stair art for the Astoria and Jamaica subway (drawn
stand-in), elevated station stairs, moving traffic in these four streets.

[Queens Environment Integration 01](levels/QUEENS01.md) (James, 2026-12-30) on
`claude/project-thread-355ans`: PRs 105 to 107 stacked over main, hidden back walls and a Darius
dead end fixed, thirteen counters selling, every neighborhood in the custom party start. Signed DEV
build Queens01 for James's playtest; he merges.

- [Long Island City field art](levels/LIC.md) on `art/lic-01` adds the waterfront overlook and four businesses, and repaints the warehouse. Controller review pending.

- [Jamaica field art](levels/JAMAICA.md) on `art/jamaica-01` adds five walkable rooms and stages the Paid in Full gloves. Graphical controller review pending.

- [Jackson Heights field art](levels/JACKSON_HEIGHTS.md) on `art/jackson-heights-01` adds five walkable rooms and refreshes the restaurant. Three proposed signs and graphical controller review remain open.
- [Queens pedestrian casts](queens_crowds/README.md) ready for street integration. Set the director neighborhood before tree entry. Flushing remains the default.

- [Astoria field art](levels/ASTORIA.md) on `art/astoria-01` adds four walkable rooms, gym art and residential facades. Controller review pending.

- Queens panorama masters in source/art/queens/panoramas for review. Runtime backgrounds unchanged.

[Accessory copy](flushing/ACCESSORIES.md) on `content/accessory-copy` updates eight pieces on top of #101. The 29 additional designs await balance approval.

Party 01 (James, 2026-12-29) on `claude/project-thread-6wmgvz`: a four-person traveling party,
Formation menu and DEV custom lineups, with PR 98's Tina and
Darius field art included. [Report](party/PARTY01_REPORT.md), ADR 0050. PR 100; James's playtest still to come. No Astoria work until then.

[Accessories and fragrance](flushing/SHOPS.md#accessories-and-fragrance) (merged in PR 101) adds four stock updates at Marlowe’s, six knockoffs at Corpodega, personal gear and wearer-specific Charisma. Prices, new stock thresholds and combat tuning are ready for playtesting.

[Hold the Door](flushing/SHOPS.md#hold-the-door) (merged in PR 101) adds Marlowe’s store music and three rotating Darius and Sergio exchanges. Speaks only for those walking with the party.

[Flushing interiors](flushing/SHOPS.md) (merged in PR 101) adds Marlowe’s department store to the eight walkable shops on Transit 01. Local DEV build for review. Four-person movement is covered by tests; playtest still to come.

Transit 01 (merged in PR 99) connects the Q14 poles and adds DEV bus, subway and outdoor travel across slices. [Route and save guide](transit/TRANSIT01.md).

FL02 is merged (PRs 95 to 97, 2026-12-29): the systems preview (PR 96) and ChatGPT's
art and audio (PR 95), wired in. [Report](flushing/FL02_REPORT.md), [assets](flushing/FL02_ASSETS.md).

Flushing pedestrians on `art/flushing-pedestrians`, stacked on #91. All 12 looks have native idle and walk sets. [Motion proofs and review route](flushing/PEDESTRIANS.md).

Flushing art pass on `art/flushing-streets`, stacked on #90. James approved Overtime Sports.
[Scale proofs and scope](flushing/FL01_ART.md). Live camera review pending.

FL01 (James's brief of 2026-12-28) is merged: the development build, Flushing blockout, arcade,
crowd and Q14 (#90, [report](flushing/FL01_REPORT.md)) and the Roosevelt and arcade art pass
(#91, [notes](flushing/FL01_ART.md); its live camera review was still pending at merge). Whitestone
stays feature-frozen. Holding B on the pad also runs (James, 2026-12-29).

James said to merge everything on 2026-12-27: #82 to #88 are in main. The on-screen Mac checks,
the controller check and Antigravity's passes named below were still open at merge.

Whitestone 09 ([report](pt09/WHITESTONE_09.md)) is merged (#88): run, curb stops for Alex's car
(ADR 0046), family staging, the approved music cues and the Pippo objective. The corner half of Jimmy's
building is now a carpet store (placeholder front). Awaiting a physical Steam Controller check.

[Character studies](art/character-studies/README.md) collects 20 images, including the cover and four solo loading screens. The imagined futures remain exploratory.

[The Last Free Night in Queens](STORY_BIBLE.md#the-last-free-night-in-queens) is approved story direction between IV and V. All four are individually playable. Sergio and Tina spend the night apart. Implementation remains future work.

PR 86 includes the [Whitestone 09 music selections](MUSIC.md) approved by James.
Cue 06 stays with the 1990 bag return. Cue 24 starts in 2002. The earlier signed
candidate predates this music pass.

James approved the [scale study](pt08/README.md) in #84. [Whitestone art and presentation](pt08/REVIEW.md) is merged (#85). Full Court Press is the selected shop name.
Claude's closeout ([report](pt08/INTEGRATION.md), #86) has a signed Mac candidate from 8da1fa7.
It recommended holding for on-screen Mac and controller checks and Antigravity's pass.


Playtest 07 (James's brief of 2026-12-27, from Antigravity's Playtest 06 QA report) is merged (#82),
awaiting an Antigravity re-check. Fixes to the navigation
smoke route, HUD safe area, arrival framing, map markers, combat presentation, menus, the
return-to-title gap and audio teardown, plus placement of ChatGPT's replacement art
([pt07](pt07/README.md), merged in #81 with the approved icon and title music). No balance or
narrative changes.

Before that, Playtest 06 (James's brief of 2026-12-26) is merged: #76, with the approved kitchen and win
music (#77) and the Corpodega and Juniper interiors (#78,
[handoff](ART_REQUEST_ROOMS.md#shop-handoff-for-claude)). It covers people-size rooms
([standard](production/scale.md)), opening and Pinche Gato repairs, enemy art, street loops, and a
roaming-group prototype behind the F2 menu (off by default). Art and sound source:
[pt06](pt06/README.md). The current signed Mac build is main at 39a7fc7, with all three.

Main has the friends-and-family candidate (#72), Operation Silent Night (#73,
`docs/SPRINT_SILENT_NIGHT.md`), the apartment and shop art (#74) and the Playtest 06 art (#75).

Main already has the Queens neighborhoods (#66), Sergio's diagonal walk (#67), ATB combat (#50),
Playtest 05 systems (#68), Whitestone to 12th Avenue (#70) and the production toolchain
(entry point `docs/production/README.md`, run `tools/ttb.sh check` before committing).

## Waiting on James

- Playtest 07: whether the first street fight should ever call for the slice, and who the
  apartment's personal-story neighbor is (pt07 notes).

- Playtest 06: whether the roaming groups go
  further, and the lines under "New from Playtest 06" in `docs/WRITING_BACKLOG.md`. Remaining art
  work includes open-door states and the clothing shop ledge (30 px).

- Playtest candidate: stand-in lines and names (`docs/WRITING_BACKLOG.md`), visual issues
  (`docs/ART_REQUEST.md`), a physical controller and a launch of the signed build on a Mac.

- Field menu (Playtest 05 section 1): built on James's art05 menu pieces with the default font.
  No per-skill unlock conditions exist in data, so Skills shows only each ultimate's meter
  requirement. Screenshots: `thicker-than-blood/playtest-05/menu/` in project files.

- Results screen (Playtest 05 section 3): replaces the "Victory!" line for fights started from
  the map. Screenshots: `thicker-than-blood/playtest-05/results/` in project files.
- Alex's calls (Playtest 05 section 4, ADR 0041): all ten and Everybody Eats play on screen, three
  with final art, the rest as stand-ins. Answer to the art owner, with anchors and timing:
  `docs/BACKUP_PLAYBACK.md`. For James: `phone2` hand, and crew facing on the way in. Pictures:
  `thicker-than-blood/playtest-05/calls/` in project files.
- First Playtest 05 checkpoint (pad-only loop through both fights, then Continue) passes in
  `tests/unit/test_checkpoint_pad.gd`, with simulated pad input. No physical controller has
  been tried. On a clean 2002 arrival the bag is empty: the test buys the Lucky chain first.

- Blank southwest of the Whitestone map (Playtest 05 section 5): never built, no streets lost.
  The map now draws the parkway and 149th St there faintly (`docs/levels/whitestone_map_southwest.md`);
  whether either becomes walkable is James's call. Captures: `thicker-than-blood/playtest-05/map/`.
- XP and levels (Playtest 05, ADR 0039, 0040, `docs/LEVELING.md`): curve, growth, join levels for
  Tina and Darius, and challenge XP (0 for now) are tuning defaults to review.
- Queens: the six areas outside Whitestone are built with placeholder art (ADR 0038). James walks
  them and moves any shop spot they want elsewhere (`tools/data/queens/`). Also answered that day: arrive at the corner of 150th and 12th Rd; "Enter" door prompts stay.
- Play ATB combat (now on main): Wait and Active, mode/speed have no options screen yet; open
  design list in #50 (Darius damage share, win rates against target, which moves charge).
- Sergio diagonal walk (James, 2026-12-23): approved and switched on. A second painted stride per diagonal is still wanted.
- Whitestone: flagged narration in `pinche_gato_pippo.txt`; art in `docs/ART_REQUEST.md` and
  `docs/MISSING_ASSETS.md`; sidestory scripts; bus route numbers.
- Substory #01 naming: the script says "Jimmy's Pizza" and "Corpodega" (built on the existing pizzeria
  and bodega). Its "12th Avenue" is now real: the block moved there (James, 2026-12-24).
- Gantry balance (merged in #45): Movement I length for coordinated play, what exactly
  "Busiest Woman in Queens" requires, HUD window count.
- Combat evaluation (`docs/COMBAT_EVALUATION.md`): Movement I length, counterplay barely
  moving win rate, status abbreviations clipping. Findings only; no rebalancing without him.
- macOS release: `tools/macos/release.sh` exports, signs and notarizes. Needs a Developer ID
  Application certificate, the Godot 4.8 export templates and the `ttb-notary` keychain profile.

## Important decisions (pointers)

- 2026-12-26 · James approved [Opening A and the ordinary victory and Results mix](pt06/README.md#04--sound). This resolves the morning music choice for #76.

- James, 2026-12-24: LDtk hybrid for new neighborhoods (ADR 0036). Whitestone expands north to
  12th Avenue, as the story bible has it (not built yet). The account name inside two Logic
  project files stays.
- Playtest 04 (James): marked front door, Alex can be talked to before a tape, drawer line on entry, Ettore asks for the plates, walk-off played at Jimmy's, plates line and tape hint approved, portraits per conversation (ADR 0030). Sitting frames are derived stopgaps (`tools/make_sit.gd`).
- Playtest 03 (James): Alex fights beside Sergio in the street and driveway fights; driveway
  enemies retuned halfway between the solo and two-brother fight (attack 13, HP 50). The
  Adler B32 is Alex's car (2002 driving), the Majima RZ-180 S is Sergio's.
- A new game starts at full HP (James, playtest 02).
- Map scale (James, playtest 02): characters 1.25x, vehicles 1.6x, ADR 0028. Derived N/S walks approved.
- Playtest 03 (same branch): title drum opening (revert: clear `title_render`), house cue in the 2002 kitchen, 1990 N/S walks, hockey ball outline and ring, map button in every walkable scene. Replayed and merged.
- Engine, rendering, structure: ADRs 0001-0009. Combat: ADRs 0010-0016, 0021-0023, 0037 (ATB),
  authority `docs/COMBAT_DESIGN.md`. Progression, economy, side stories, challenges:
  ADRs 0017-0020. Interact prompt: ADR 0024.
- Losing a fight is game over, back to the title.
- James writes all dialogue; placeholders elsewhere. "Dee" is now "Darius".

## Next steps

- Milestone 0.1: tasks 19-21 are merged. Without a status in `docs/MILESTONE_0_1.md`:
  13 pause menu, 18 quests, 22 desktop export, 23 slice polish. Some table statuses there
  still say "in review" for work that has since merged.
- Milestone 0.2 combat foundation steps 1-7 are done (`docs/MILESTONE_0_2.md`).
- Combat is ATB (ADR 0037): tests and sims run Wait mode with instant decisions
  (`Battle.realtime` off); a charged move lands later, so a test that needs its result must
  step the fight (see `_landed` in `tests/unit/test_kits.gd`).
- Queens: exploration art, townspeople, shop data and encounters for the six areas.

## Known gotchas

- The full suite takes well over 15 minutes serially; use `tools/run_tests_parallel.sh`. The walked prologue files are timed and run alone.
- `tools/validate_world.gd` checks every neighborhood's exits, spawns and reachability.

- Godot is not preinstalled in cloud containers; export templates must be downloaded per
  container.
- `test_encounter`'s loss test can flake when a long simulation runs at the same time.
- A local `origin/main` can be stale: `git fetch origin main` before branching.
- CI (`.github/workflows/tests.yml`): draft PRs get the script check only; ready PRs run the full suite. The test runner exits 0 when a test file fails to load, so CI also greps the log.
- The full suite takes over 15 minutes serially; `tools/run_tests_parallel.sh` is faster.
- `tools/validate_world.gd` checks every neighborhood's exits, spawns and reachability.
