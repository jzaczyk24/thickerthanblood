# Queens integration and combat overhaul (James, 2027-01-01)

Brings PRs 127 to 130 onto the QNS02 branch. James merges.

| Package | In the build | Detail |
|---|---|---|
| 127 Stag Lodge | venue, four bouts, promoter, ring backdrops, opening bell | [STAG_LODGE.md](STAG_LODGE.md) |
| 128 EMS | station, dispatch and coffee close-ups, one-time Night Shift exit | [EMS_STATION.md](EMS_STATION.md) |
| 129 Transit 02 | skippable scenic plates on every ride, club interior | [transit/TRANSIT02.md](transit/TRANSIT02.md), [FLUSHING_CLUB.md](FLUSHING_CLUB.md) |
| 130 Party Combat 02 | 64x64 battle sheets for all four in every fight, Gantry included | below |

## Party combat

The four resources keep their paths, so every fight wears them. On the swapped field Darius
wears `darius_mirrored_battle.tres` (`CombatScene.MIRRORED_SHEETS`). Timing, balance and
abilities are unchanged; field sprites keep the semi-chibi sheets. Tests:
`tests/unit/test_party_combat_art.gd`. Screenshots: `tools/capture_party_combat.gd`.

The Stag Lodge bouts stand Sergio 46 px lower, on the mat (`EncounterData.party_drop`).

## Art still needed

- Darius's mirrored sheet: the jersey number reads wrong in the `hold_this` and winded
  frames (and is broken up in the hit reel). The ordinary sheet is fine.
- All fourteen challenge opponents and the chapter bosses: guard, strike, hit, windup,
  winded and down ([bosses/CHALLENGES_ART.md](bosses/CHALLENGES_ART.md)).
- The Flushing bouncer is still a placeholder figure.
- Transit plates `fare` and `jackson_hall` show MetroCard machines, against the
  fictional-brands rule: repaint, or your call to keep them.
- Not used: lodge `outside`, `hall`, `host`, `chairs1`, `belt`, `bell.png`, `chair`; EMS
  `exterior`, `night_shift`, `partner_smile`; transit `arcade`, `food_court`, `pool`,
  `restaurant`, `malba`, `warehouse`, `court`, `service`, `agency`, `whitestone`.

## Creative decisions for James

- Does the champion stay on the floor after losing the title?
- The coffee close-up shows Tina whoever is walking.
- Partner and dispatcher casting, the dawn lighting and the flashlight initials are proposals.
- A save that finished Tina's story earlier sees the handoff on its next exit from the station.
- Promoter, champion and partner lines are still PLACEHOLDER.
- Check the small shirt marks in the crowd backdrop before any commercial use.
- Station halls are shown as plates only, not walkable rooms.

## Not checked

Physical controller, sound by ear (the bell plays on Master; the street's music carries
through the transit plates), followers of four in the new rooms, and a hand-played bout.
