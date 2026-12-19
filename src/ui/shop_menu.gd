class_name ShopMenu
extends ListMenu
## Buying from a [ShopData] with the player's money in [code]GameState[/code],
## and selling carried things back. After the stock: "Sell", then "Leave".
## Unsellable pieces (Ettore's Watch, the personal heirlooms) show but can't
## be sold.

signal bought(item: ItemData)
signal sold(item: ItemData, cents: int)

var _shop: ShopData
var _selling: bool = false
var _for_sale: Array[ItemData] = []


func open(shop: ShopData) -> void:
	_shop = shop
	_selling = false
	_refresh()


func _physics_process(delta: float) -> void:
	if is_open() and _selling and _guard.take(&"cancel"):
		_selling = false
		_refresh()
		return
	super(delta)


func _refresh() -> void:
	var options := PackedStringArray()
	if _selling:
		_for_sale = GameState.inventory.get_items()
		for item: ItemData in _for_sale:
			var why: String = GameState.inventory.why_unsellable(item)
			var value: int = (item as EquipmentData).get_sell_value() if item is EquipmentData else item.price / 2
			options.append("%s   x%d   %s" % [item.display_name, GameState.inventory.get_count(item),
					"can't sell" if why != "" else ShopData.format_money(value)])
		options.append("Back")
		show_list("Sell", options, "Money %s" % ShopData.format_money(GameState.money))
		return
	var discount: int = GameState.progression.wholesale_discount()
	for item: ItemData in _shelves():
		var line: String = "%s   %s" % [item.display_name, ShopData.format_money(_shop.price_for(item, discount))]
		if item is EquipmentData:
			var gear: EquipmentData = item
			line += "   %s, %s" % [EquipmentData.kind_name(gear.kind), gear.describe_modifiers()]
		options.append(line)
	options.append("Sell")
	options.append("Leave")
	show_list(_shop.display_name, options, "Money %s%s" % [ShopData.format_money(GameState.money),
			("   Wholesale %d%% off" % discount) if discount > 0 else ""])


func _shelves() -> Array[ItemData]:
	return _shop.get_stock(GameState.progression.wholesale_items())


func _on_pick(index: int) -> void:
	if _selling:
		_sell(index)
		return
	var shelves: Array[ItemData] = _shelves()
	if index == shelves.size():
		_selling = true
		_refresh()
		return
	if index > shelves.size():
		close()
		return
	var item: ItemData = shelves[index]
	if _shop.buy(item, GameState):
		set_message("Bought: %s (%d carried)" % [item.display_name, GameState.inventory.get_count(item)])
		bought.emit(item)
	elif item is EquipmentData and (item as EquipmentData).unique and GameState.party.owns(item):
		set_message("You already have one.")
	else:
		set_message("Not enough money.")
	_refresh()


func _sell(index: int) -> void:
	if index >= _for_sale.size():
		_selling = false
		_refresh()
		return
	var item: ItemData = _for_sale[index]
	var why: String = GameState.inventory.why_unsellable(item)
	if why != "":
		set_message(why)
		return
	var cents: int = ShopData.sell(item, GameState)
	if cents >= 0:
		set_message("Sold: %s for %s" % [item.display_name, ShopData.format_money(cents)])
		sold.emit(item, cents)
	_refresh()
