class_name ShopData
extends Resource
## What a shop sells and for how much. Unlimited stock in 0.1.

@export var id: StringName = &""
@export var display_name: String = ""
@export var stock: Array[ItemData] = []
## Earliest Sergio level for each piece. Unlisted items are always available.
@export var stock_levels: Dictionary[StringName, int] = {}
## Item id -> price in cents, where it differs from the item's own price.
@export var price_overrides: Dictionary[StringName, int] = {}
## Valuables categories this shop buys (pawnshop, electronics reseller,
## Darius's storefront; ADR 0018). Empty: it doesn't buy Valuables.
@export var buys: Array[StringName] = []
## On Darius's wholesale network: pays the Family rate (his storefront).
@export var wholesale_network: bool = false
## Open only once this story flag is set (Darius's eventual storefront).
@export var requires_flag: StringName = &""
## Which template it was made from: &"sporting_goods", &"sneakers",
## &"jewelry", &"electronics", &"pawnshop", &"darius_storefront", or &"".
@export var template: StringName = &""


func next_stock_level(level: int) -> int:
	var next: int = 0
	for threshold: int in stock_levels.values():
		if threshold > level and (next == 0 or threshold < next):
			next = threshold
	return next


func price_of(item: ItemData) -> int:
	return price_overrides.get(item.id, item.price)


## The price after [param discount_percent] off (Darius's wholesale
## connections, ADR 0017).
func price_for(item: ItemData, discount_percent: int) -> int:
	return price_of(item) * (100 - clampi(discount_percent, 0, 100)) / 100


## What's on the shelves: the stock, plus [param wholesale] pieces in any
## shop that sells equipment.
func get_stock(wholesale: Array[ItemData] = [], level: int = 1) -> Array[ItemData]:
	var out: Array[ItemData] = []
	for item: ItemData in stock:
		if level >= int(stock_levels.get(item.id, 1)):
			out.append(item)
	if stock.any(func(i: ItemData) -> bool: return i is EquipmentData):
		for item: ItemData in wholesale:
			if not stock.has(item) and not out.has(item):
				out.append(item)
	return out


## Buys one [param item] for [param state]: takes the money and adds the
## item to the party (and its look to the wardrobe), or changes nothing if
## it isn't sold here, can't be afforded or is a unique piece already owned.
func buy(item: ItemData, state: GameStateNode) -> bool:
	if not get_stock(state.progression.wholesale_items(), state.player.get_level()).has(item):
		return false
	var cost: int = price_for(item, state.progression.wholesale_discount())
	if not state.spend_money(cost):
		return false
	if not state.party.acquire(item):
		state.add_money(cost)
		return false
	return true


## Sells one carried [param item] for [param state]. Returns the cents, or
## -1 if it couldn't be sold.
static func sell(item: ItemData, state: GameStateNode) -> int:
	var cents: int = state.inventory.sell(item)
	if cents > 0:
		state.add_money(cents)
	return cents


## "$1.50" for 150 cents.
static func format_money(cents: int) -> String:
	return "$%d.%02d" % [cents / 100, cents % 100]
