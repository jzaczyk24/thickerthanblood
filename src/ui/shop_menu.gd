class_name ShopMenu
extends ListMenu
## Buying from a [ShopData] with the player's money in [code]GameState[/code],
## and selling carried things back. After the stock: "Sell", then "Leave".
## Unsellable pieces (Ettore's Watch, the personal heirlooms) show but can't
## be sold.

signal bought(item: ItemData)
signal sold(item: ItemData, cents: int)

## Most item lines a sale's breakdown lists, so the totals stay on screen.
const BREAKDOWN_LINES: int = 8

var _shop: ShopData
var _selling: bool = false
var _for_sale: Array[ItemData] = []
## Sell rows: "all" (Sell All Valuables), an ItemData, or "back".
var _sell_rows: Array = []
## A valuables sale waiting for confirmation (item -> count); empty if none.
var _basket: Dictionary = {}


func open(shop: ShopData) -> void:
	_shop = shop
	_selling = false
	_basket = {}
	_refresh()


func _physics_process(delta: float) -> void:
	if is_open() and not _basket.is_empty() and _guard.take(&"cancel"):
		_basket = {}
		_refresh()
		return
	if is_open() and _selling and _guard.take(&"cancel"):
		_selling = false
		_refresh()
		return
	super(delta)


## Opens the sell list (for tests and the "Sell" row).
func show_sell() -> void:
	_selling = true
	_basket = {}
	_refresh()


## Asks to confirm selling [param basket] (item -> count) with the full
## breakdown: base value, Darius's bonus, total.
func confirm_valuables(basket: Dictionary) -> void:
	_basket = basket
	_refresh()


## The breakdown text the confirmation shows.
func get_breakdown() -> String:
	return _footer.text


func _refresh() -> void:
	var options := PackedStringArray()
	if not is_open_now():
		show_list(_shop.display_name, PackedStringArray(["Leave"]), "PLACEHOLDER: not open yet.")
		return
	if not _basket.is_empty():
		var q: Dictionary = Resale.quote(_basket, Resale.bonus_percent(GameState.progression, _shop))
		var lines: PackedStringArray = q["lines"]
		if lines.size() > BREAKDOWN_LINES:
			var more: int = lines.size() - BREAKDOWN_LINES + 1
			lines = lines.slice(0, BREAKDOWN_LINES - 1)
			lines.append("... and %d more" % more)
		show_list("Sell valuables?", PackedStringArray(["Confirm sale", "Cancel"]),
				"\n".join(lines) + "\n" + Resale.describe(q, GameState.progression))
		# A stray second press must not sell.
		_select(1)
		return
	if _selling:
		_for_sale = GameState.inventory.get_items()
		_sell_rows.clear()
		if not _shop.buys.is_empty():
			var all: Dictionary = Resale.sell_all_basket(GameState.inventory, _shop)
			options.append("Sell All Valuables   (%d)" % all.values().reduce(func(a: int, b: int) -> int: return a + b, 0))
			_sell_rows.append("all")
		for item: ItemData in _for_sale:
			var why: String = GameState.inventory.why_unsellable(item)
			var price: String
			if item is ValuableData:
				price = ("base " + ShopData.format_money(item.price)) if Resale.buys(_shop, item) else "not bought here"
			else:
				var value: int = (item as EquipmentData).get_sell_value() if item is EquipmentData else item.price / 2
				price = "can't sell" if why != "" else ShopData.format_money(value)
			options.append("%s   x%d   %s" % [item.display_name, GameState.inventory.get_count(item), price])
			_sell_rows.append(item)
		options.append("Back")
		_sell_rows.append("back")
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


## Darius's storefront opens with the story (its flag).
func is_open_now() -> bool:
	return _shop.requires_flag == &"" or GameState.is_flag_set(_shop.requires_flag)


func _on_pick(index: int) -> void:
	if not is_open_now():
		close()
		return
	if not _basket.is_empty():
		if index == 0:
			var q: Dictionary = Resale.sell(_basket, _shop, GameState)
			set_message("Sold for %s (%s of it Darius's bonus)." % [ShopData.format_money(q["total"]),
					ShopData.format_money(q["bonus"])] if not q.is_empty() else "They won't take that.")
		_basket = {}
		_refresh()
		return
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
	if index >= _sell_rows.size() or (_sell_rows[index] is String and _sell_rows[index] == "back"):
		_selling = false
		_refresh()
		return
	if _sell_rows[index] is String and _sell_rows[index] == "all":
		var all: Dictionary = Resale.sell_all_basket(GameState.inventory, _shop)
		if all.is_empty():
			set_message("Nothing here they'd buy.")
		else:
			confirm_valuables(all)
		return
	var item: ItemData = _sell_rows[index]
	if item is ValuableData:
		if not Resale.buys(_shop, item):
			set_message("They don't buy that here.")
		elif GameState.inventory.why_unsellable(item) == "":
			confirm_valuables({item: 1})
		return
	var why: String = GameState.inventory.why_unsellable(item)
	if why != "":
		set_message(why)
		return
	var cents: int = ShopData.sell(item, GameState)
	if cents >= 0:
		set_message("Sold: %s for %s" % [item.display_name, ShopData.format_money(cents)])
		sold.emit(item, cents)
	_refresh()
