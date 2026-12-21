# 0018: Valuables are their own item category, sold through Resale with Darius's bonus

## Status

Accepted (Milestone 0.2, James's request of 2026-12-19).

## Context

QUEENS_DEEP_CUTS.md ("Electronics", "Fell Off a Truck") describes resale electronics with exactly
one use, flipping them for cash, with docs/data/valuables.json as the canonical catalog. Buyers in
commercial neighborhoods pay base value plus a bonus set by Sergio's relationship with Darius. Loot
comes from trucks, containers, enemy drops, theft, tournaments and side stories and must never be
duplicated by reloading or leaving an area. Sergio's secondhand stereo must never be sold.

## Decision

- `ValuableData extends ItemData` (src/items/valuable_data.gd): base_usd, rarity, category. Never
  usable in combat, never equipment, no effects. Generated from the JSON by
  `tools/build_valuables_data.gd` (after build_progression_data) into data/valuables/. Names,
  base prices, rarity and descriptions are copied as written; entries without a description get "".
- `ItemData.keepsake` and `ItemData.quest_item`: never sellable, never discardable, skipped by every
  bulk sale. The Secondhand Stereo (data/keepsakes/secondhand_stereo.tres) is a plain keepsake
  ItemData, not a ValuableData, so no buyer's category ever matches it.
- `Inventory.get_valuables()` / `get_non_valuables()` split the bag. The item menu lists items
  without valuables and adds a "Valuables (N)" row: base value, rarity and inspection copy; picking
  one twice discards it (the only way the $0 DVD Rewinder leaves).
- `Resale` (src/economy/resale.gd): tier = sergio_darius bond rank (Stranger to Family), bonus
  0/10/20/30/50%. The bonus is chosen once per sale and computed on the whole basket, rounded down
  to whole dollars once. Sell All Valuables takes every carried valuable the buyer's categories
  include, except $0 items, keepsakes, quest goods and anything unsellable.
- Reading of "Family 50% through Darius's wholesale network": only a buyer with
  `ShopData.wholesale_network` (his storefront) pays 50%; other buyers stop at Trusted's 30%.
  Flagged for James.
- `ShopData` gains `buys` (categories bought), `wholesale_network`, `requires_flag` (the storefront
  opens on `darius_storefront_open`) and `template`. The shop menu's sell list starts with "Sell All
  Valuables (N)" at a buyer; any valuables sale goes through a confirmation that shows each line,
  base value, Darius's bonus with tier and percent, and total.
- Templates in data/shops/templates/: sporting_goods (the Modell's spot, no grails), sneakers,
  jewelry, electronics (buys), pawnshop (buys), darius_storefront (buys, wholesale, flag). All names are
  PLACEHOLDER; stock picks come from existing gear.
- Loot is awarded once through `GameState.award_loot(source_id, items, counts)`, which sets
  `looted_<id>` before giving anything; the flag persists with the save and survives area
  transitions. `LootContainer` (src/world/props/loot_container.tscn) uses it: Darius in the party
  previews first; a DiStefano truck with Alex present plays the documented exchange, sets
  `achievement_embezzlement` and gives nothing; `excluded` boxes (Darius's moving truck, the tenants'
  belongings) never loot; an open truck can roll a driver confrontation after looting; the
  documented Fell Off a Truck banter plays once with Darius and Alex along.
- `CharacterData.drops` are given inside the encounter's won-flag guard, so once per encounter.
  Theft already adds `steal_item`, which may be a valuable. `ProgressionEventData.reward_items`
  lets tournaments and side stories hand prizes through reusable events (placeholder events
  prize_tournament_placeholder and reward_side_story_placeholder). Firearms add no drops.
- The first Broken Titanium Laptop inspection with Darius in the party plays the documented exchange
  once (flag `seen_broken_laptop_with_darius`).

## Consequences

- No save system exists yet; loot, achievement and storefront state are flags and persist with it.
- Truck contents, which trucks exist and confrontation odds are content work for James.
