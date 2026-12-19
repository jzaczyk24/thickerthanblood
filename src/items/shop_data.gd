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
## item to the party (and its look to the wardrobe), or changes nothing if
## it isn't sold here, can't be afforded or is a unique piece already owned.
func buy(item: ItemData, state: GameStateNode) -> bool:
	if not stock.has(item):
		return false
	if not state.spend_money(price_of(item)):
		return false
	if not state.party.acquire(item):
		state.add_money(price_of(item))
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
