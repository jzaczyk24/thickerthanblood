# Whitestone

STORY_BIBLE.md: Whitestone runs from 149th St to Clintonville St and from 12th Ave to the Cross
Island Parkway, a 60 to 90 second walk across. Classic boom bap, clean sidewalks, detached houses,
Italian storefronts, autumn leaves at the curb, no grime. Every shopkeeper already knows Sergio
and Alex.

## What's playable

| Area | Scene | What's there |
| --- | --- | --- |
| 150th Street (existing) | src/levels/whitestone_150th_st/ | Freddy's, the bodega, the clothing and gear shop, the Q14 stop. Walk off either end of 14th Avenue to the next two maps. |
| 14th Ave west | src/levels/whitestone/14th_ave_west.tscn | 149th St crossing, the deli (salumeria), the barber, the electronics shop, houses, the brothers' car, a payphone and news box, regulars talking outside the deli. |
| 14th Ave east | src/levels/whitestone/14th_ave_east.tscn | The Morales apartment door, the bakery (the street hockey landmark), 150th Pl and Clintonville St crossings, the lawn chair summit, the neighbor's porch, the communion kid and his mother, the mechanic with the coat hook, a lost driver, the sanitation crew, neighbors talking, a car alarm. |
| Deli | src/levels/whitestone/deli.tscn | Sells the blue paper cup of coffee, sandwiches and drinks (data/shops/whitestone_deli.tres). |
| Barber shop | src/levels/whitestone/barber_shop.tscn | The barber's story, one part a visit. |
| Electronics shop | src/levels/whitestone/electronics_shop.tscn | The electronics template shop (buys electronics) and the used console price check. |
| Morales apartment, 2002 | src/levels/whitestone/morales_apartment.tscn | Hall closet, crucifix, TV, and the spot where his father stood, which starts His Father's Hands once it's unlocked. The memory now returns here. |

All scenes are music `150th_street` on the street, carried through rooms. The whole walk from
149th St to Clintonville St along 14th Avenue is about 45 seconds at walking speed.

### How it's built

```
python3 tools/whitestone/make_14th_ave.py
godot --headless --path . -s res://tools/build_whitestone_data.gd      # after build_valuables_data
godot --headless --path . -s res://tools/build_street_art.gd -- res://tools/data/14th_ave_west_blockout.json res://src/levels/whitestone/14th_ave_west_art.tscn 37,9 47,9 56,9
godot --headless --path . -s res://tools/build_street_art.gd -- res://tools/data/14th_ave_east_blockout.json res://src/levels/whitestone/14th_ave_east_art.tscn 15,9
godot --headless --path . -s res://tools/build_whitestone.gd
godot --headless --path . -s res://tools/build_150th_street.gd
```

The blockouts are authored in the 150th Street blockout format at 1 tile = 2 m. The street order
and the distances come from OpenStreetMap (149th St about 220 m west of 150th St, 150th Pl about
145 m east, Clintonville St about 235 m east, measured at 14th Avenue); the houses and storefronts
are laid out by hand, not traced. 14th Avenue sits on the same rows as on the 150th Street map, so
you step off one kerb onto the same kerb. The side streets stop at the map edge for now (12th Ave
and the parkway service road aren't built), and so does 12th Road's crossing on 150th Street.

## Deep cuts entries (QUEENS_DEEP_CUTS.md, Whitestone)

| Entry | Kind | Where | Notes |
| --- | --- | --- | --- |
| Car! (2002) | Ambient | 14th Ave east, first drive east in the brothers' car | Same camera and curb as 1990 via data/prologue/street_hockey_framing.tres: the bakery door sits at anchor + (232, -76). Kids pull the goal in, Alex waits for the stick, "GAME ON!" as a bubble as they pull away. No flashback, achievement or prompt; once only (`seen_car_callback_2002`). |
| The Q14 | Ambient regular | 150th St stop south of 14th Ave | "Ten minutes." / "So another twenty." verbatim; a new complaint every visit (3 rotating PLACEHOLDER lines); after 3 separate visits she pulls up in her car and offers a lift (stands in for "one Saturday"). |
| Wrong Whitestone | Ambient | 14th Ave east by Clintonville St | Lines verbatim; gone on the next visit. No bowling alley on the map. |
| The communion money | Tracked side story | Kid and mother on 14th Ave east, electronics shop | Alex refuses, Sergio prices a used console. The kid's money is a quest fund (`quest_communion_money_fund`), never the player's money or resale goods. |
| The lawn chair summit | Tracked side story | Garage on 14th Ave east, neighbor's porch | Neighbor reports the missing delivery, bring the three guys coffee (one each, from the deli), they ask their wives, one already has the package, take it back. The package then sits on the porch. |
| The hall closet | Find | Morales apartment | JHS 194 Gym Shirt, Plastic Couch Cover (immune to Bleeding, -12 SPD), The Good Towels ("Those are for company." when used; never used up). Last Year's Palm behind the crucifix (keepsake). |

From COMBAT_DESIGN.md: Whitestone Athletic Club Jacket on the mechanic's coat hook (find), Sunday
Best from the barber's story (the shop then stays open with gossip and side leads), the Whitestone
mechanic's improvised weapons lessons (one per visit, two by talking, then his mastery bout with an
improvised weapon from his bench for the third; see docs/CHALLENGES.md and ADR 0020). The Morales
apartment also holds a PLACEHOLDER stand-in for Sergio's personal story (His Father's Hands). Each side story fires a progression event with PLACEHOLDER bond points for
Sergio and Alex. Bulk Pickup stays a Sergio and Alex bond reward; the sanitation crew is only
ambient here.

"Around the borough" in Whitestone: the blue paper coffee cup (a little HP and SP), the TV on in
the apartment kitchen, a parked car that cycles through six alarm sounds, a payphone and a news
box, directions by a business that closed (overheard), and an argument about caps (overheard).

## For James

- Every line not quoted in QUEENS_DEEP_CUTS.md is PLACEHOLDER: data/dialogue/whitestone_*.txt,
  quest titles beyond the doc's own ("The communion money", "The lawn chair summit"), objectives,
  item descriptions for the towels, palm, couch cover, coffee and package, and the barber's
  whole story.
- Wrong Whitestone: the doc doesn't say who answers. Both answers are SERGIO for now.
- The Q14: the doc names her car (a real brand) and "one Saturday" (no calendar yet).
- "Around the borough" names real brands (the news channel, the radio station, a supermarket bag,
  a ballplayer, a team cap). Left as PLACEHOLDER until there are fictional names.
- Where the Morales apartment door goes (placed on 14th Ave east next to the bakery), whose
  delivery went missing, what the communion money fund holds, and where the jacket really hangs.
- Bakery: James's bakery front is the landmark of the callback shot. It has no interior yet.

## Missing production art

The maps play with these as placeholder figures and blocks:

| Needed | Used for |
| --- | --- |
| 2002 NPC sprites (48x64, 8 directions) | Q14 woman, lost driver, deli counter guy, barber, electronics clerk, communion kid and mother, neighbor, three retired guys, mechanic, sanitation crew, two street hockey kids, deli regulars, neighbors |
| Dialogue portraits | Same cast (James's call on who gets one) |
| Storefronts | Deli, barber (pole), electronics shop, auto repair bay; signs without real names |
| Interiors | Deli, barber shop, electronics shop, 2002 Morales apartment (kitchen matching the 1990 one), bakery |
| Props | Lawn chairs, the package, garage door, street hockey goal and sticks, bulk-pickup couch, sanitation truck, coffee urn, deli case, barber chairs, TV, hall closet, crucifix with palm, coat hook |
| Vehicles | The brothers' car (the sedan stands in), the Q14 woman's car, a Q14 bus |
| Items | Icons for the coffee cup, towels, palm, couch cover, package |
| Sound | Six car alarm sounds, car engine, street hockey (placeholder tones now) |
