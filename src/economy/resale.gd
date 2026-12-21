class_name Resale
extends RefCounted
## Flipping Valuables for cash (docs/QUEENS_DEEP_CUTS.md, "Electronics";
## ADR 0018). A buyer ([ShopData] with [member ShopData.buys]) pays the
## base value plus Darius's relationship bonus, chosen once per sale: the best
## rate unlocked at that buyer. Family's 50% comes through Darius's wholesale
## network, so only a buyer on it ([member ShopData.wholesale_network], his
## storefront) pays it; others top out at Trusted. The bonus is worked out on
## the whole basket and rounded down to whole dollars once.

const TIERS: Array[String] = ["Stranger", "Acquaintance", "Friend", "Trusted", "Family"]
const BONUS: Array[int] = [0, 10, 20, 30, 50]
## The arc that sets the tier.
const DARIUS_BOND: StringName = &"sergio_darius"


## Darius relationship tier, 0 (Stranger) to 4 (Family): his arc with Sergio.
static func tier(progression: Progression) -> int:
	return clampi(progression.rank(DARIUS_BOND), 0, TIERS.size() - 1) if progression != null else 0


## The best bonus [param shop] pays at today's tier.
static func bonus_percent(progression: Progression, shop: ShopData) -> int:
	var t: int = tier(progression)
	if t == TIERS.size() - 1 and (shop == null or not shop.wholesale_network):
		t -= 1
	return BONUS[t]


## Whether [param shop] takes [param item] at all.
static func buys(shop: ShopData, item: ItemData) -> bool:
	return shop != null and item is ValuableData and shop.buys.has((item as ValuableData).category)


## Sell All Valuables at [param shop]: every carried valuable it takes,
## except $0 ones (the DVD Rewinder stays unless discarded on purpose).
## Item -> count.
static func sell_all_basket(bag: Inventory, shop: ShopData) -> Dictionary:
	var basket: Dictionary = {}
	for item: ValuableData in bag.get_valuables():
		if buys(shop, item) and item.base_usd > 0 and bag.why_unsellable(item) == "":
			basket[item] = bag.get_count(item)
	return basket


## The breakdown for [param basket] (item -> count) at [param percent]:
## {"base": cents, "bonus": cents, "total": cents, "percent": int,
## "lines": PackedStringArray}. Base is whole dollars; the bonus is rounded
## down to whole dollars once on the basket.
static func quote(basket: Dictionary, percent: int) -> Dictionary:
	var dollars: int = 0
	var lines := PackedStringArray()
	for item: ValuableData in basket:
		var count: int = basket[item]
		dollars += item.base_usd * count
		lines.append("%s x%d   $%d" % [item.display_name, count, item.base_usd * count])
	var bonus: int = dollars * percent / 100
	return {"base": dollars * 100, "bonus": bonus * 100, "total": (dollars + bonus) * 100,
			"percent": percent, "lines": lines}


## The confirmation text: base value, the extra cash Darius secured, total.
static func describe(q: Dictionary, progression: Progression) -> String:
	return "Base value %s\nDarius's bonus (%s, %d%%) %s\nTotal %s" % [ShopData.format_money(q["base"]),
			TIERS[tier(progression)], q["percent"], ShopData.format_money(q["bonus"]),
			ShopData.format_money(q["total"])]


## Sells [param basket] to [param shop] for [param state]: takes the items,
## pays the quote. Returns the quote, or {} if anything isn't carried or
## isn't taken there (nothing changes then).
static func sell(basket: Dictionary, shop: ShopData, state: GameStateNode) -> Dictionary:
	for item: ItemData in basket:
		if not buys(shop, item) or not state.inventory.has(item, basket[item]) \
				or state.inventory.why_unsellable(item) != "":
			return {}
	var q: Dictionary = quote(basket, bonus_percent(state.progression, shop))
	for item: ItemData in basket:
		state.inventory.remove(item, basket[item])
	state.add_money(q["total"])
	return q
