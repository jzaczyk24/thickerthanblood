class_name ShopMenu
extends ListMenu
## Buying from a [ShopData] with the player's money in [code]GameState[/code].
## The last entry leaves.

signal bought(item: ItemData)

var _shop: ShopData


func open(shop: ShopData) -> void:
	_shop = shop
	_refresh()


func _refresh() -> void:
	var options := PackedStringArray()
	for item: ItemData in _shop.stock:
		var line: String = "%s   %s" % [item.display_name, ShopData.format_money(_shop.price_of(item))]
		if item is EquipmentData:
			var gear: EquipmentData = item
			line += "   %s, %s" % [EquipmentData.slot_name(gear.slot), gear.describe_modifiers()]
		options.append(line)
	options.append("Leave")
	show_list(_shop.display_name, options, "Money %s" % ShopData.format_money(GameState.money))


func _on_pick(index: int) -> void:
	if index >= _shop.stock.size():
		close()
		return
	var item: ItemData = _shop.stock[index]
	if _shop.buy(item, GameState):
		set_message("Bought: %s (%d carried)" % [item.display_name, GameState.inventory.get_count(item)])
		bought.emit(item)
	else:
		set_message("Not enough money.")
	_refresh()
