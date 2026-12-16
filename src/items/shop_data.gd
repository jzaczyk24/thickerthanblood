class_name ShopData
extends Resource
## What a shop sells and for how much. Unlimited stock in 0.1.

@export var id: StringName = &""
@export var display_name: String = ""
@export var stock: Array[ItemData] = []
## Item id -> price in cents, where it differs from the item's own price.
@export var price_overrides: Dictionary[StringName, int] = {}


func price_of(item: ItemData) -> int:
	return price_overrides.get(item.id, item.price)


## Buys one [param item] for [param state]: takes the money and adds the
## item, or changes nothing if it isn't sold here or can't be afforded.
func buy(item: ItemData, state: GameStateNode) -> bool:
	if not stock.has(item):
		return false
	if not state.spend_money(price_of(item)):
		return false
	state.inventory.add(item)
	return true


## "$1.50" for 150 cents.
static func format_money(cents: int) -> String:
	return "$%d.%02d" % [cents / 100, cents % 100]
