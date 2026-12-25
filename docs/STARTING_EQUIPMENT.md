# Starting equipment (friends-and-family playtest)

Both brothers now arrive in 2002 wearing the outfits their sprites already show.

| Who | Top | Bottom | Footwear |
|---|---|---|---|
| Sergio | Teal hoodie | Olive cargos | White sneakers |
| Alex | Black suit jacket | Black suit trousers | Black dress shoes |

**Stat changes: none.** The pieces carry no modifiers, so combat balance is as it was.
Headgear, accessories, weapon and holster stay empty: fights are still bare-handed and
there are no firearms. The pieces cost nothing, can't be sold or thrown away, and only
their owner can wear them.

- Data: `data/equipment/starting/`, written by `tools/build_equipment_data.gd`.
- When: `GameState.ensure_starting_outfits()` runs on entering any 2002 level. The 1990
  prologue gets nothing.
- Old saves: each member is dressed once (flag `outfit_given_<id>`). Only empty slots are
  filled, anything the party already owns is skipped, and taking a piece off stays taken off.

Open for James: the names, and whether any piece should give a small stat.
