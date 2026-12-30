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
const CAT_REST := preload("res://assets/portraits/npc/bodega_cat_neutral.png")
const CAT_GLARE := preload("res://assets/portraits/npc/bodega_cat_annoyed.png")

var _shop: ShopData
var _selling: bool = false
## The preview and purchase both refer to the exact rows currently shown.
var _stock: Array[ItemData] = []
var _for_sale: Array[ItemData] = []
## Sell rows: "all" (Sell All Valuables), an ItemData, or "back".
var _sell_rows: Array = []
## A valuables sale waiting for confirmation (item -> count); empty if none.
var _basket: Dictionary = {}

var _cat := TextureRect.new()
var _reaction: Tween


func _init() -> void:
	super()
	_cat.name = "BodegaCat"
	_cat.texture = CAT_REST
	_cat.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cat.position = Vector2(470, 66)
	_cat.size = Vector2(82, 82)
	_cat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cat.visible = false
	add_child(_cat)


func open(shop: ShopData) -> void:
	_guard.arm(&"menu_prev")
	_shop = shop
	_selling = false
	_basket = {}
	_refresh()


func _physics_process(delta: float) -> void:
	if is_open() and _guard.take(&"menu_prev") and _cat.visible:
		_test_spray()
		return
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
	_stock = []
	var options := PackedStringArray()
	if not is_open_now():
		show_list(_shop.display_name, PackedStringArray(["Leave"]), "Not open yet.")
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
	_stock = _shelves()
	for item: ItemData in _stock:
		options.append("%s   %s" % [item.display_name, ShopData.format_money(_shop.price_for(item, discount))])
	options.append("Sell")
	options.append("Leave")
	var cash: String = "Money %s" % ShopData.format_money(GameState.money)
	if discount > 0:
		cash += "   Wholesale %d%% off" % discount
	var next_level: int = _shop.next_stock_level(GameState.player.get_level())
	if next_level > 0:
		cash += "   Next stock Lv %d" % next_level
	show_list("%s     %s" % [_shop.display_name, cash], options)


func _select(index: int) -> void:
	_cat.visible = _shop.id == &"bodega" and index < _stock.size() and _stock[index].fragrance != null
	if _stock.is_empty():
		super(index)
		return
	_selected = index
	for i: int in _list.get_child_count():
		var row: Label = _list.get_child(i) as Label
		row.text = (CURSOR if i == index else "  ") + _options[i]
		row.add_theme_color_override(&"font_color", FieldMenuView.GOLD if i == index else FieldMenuView.IVORY)
	var preview: String = _preview(_stock[index]) if index < _stock.size() else ""
	if _cat.visible:
		var key: String = ItemMenu.PAD_SHOULDERS[InteractPrompt.pad_family()].get_slice("/", 0) \
				if InteractPrompt.using_gamepad else InteractPrompt.key_name(&"menu_prev")
		preview += "\n%s  Test spray     %s  Buy" % [key, InteractPrompt.interact_glyph()]
	set_footer(preview)


## A tester is free. The cat takes it personally. No inventory or status changes.
func _test_spray() -> void:
	if _reaction != null:
		_reaction.kill()
	_cat.texture = CAT_GLARE
	_cat.position.y = 66
	_reaction = _cat.create_tween()
	_reaction.tween_property(_cat, ^"position:y", 59.0, 0.07)
	_reaction.tween_property(_cat, ^"position:y", 66.0, 0.14)
	_reaction.tween_interval(1.8)
	_reaction.tween_callback(func() -> void: _cat.texture = CAT_REST)


## Keep the stock and preview in a stable window. Sale confirmations still use
## ListMenu's full breakdown layout and its own scrolling rules.
func _layout() -> void:
	if _stock.is_empty():
		_box.custom_minimum_size.y = 0
		super()
		return
	_box.custom_minimum_size = Vector2(560, 306)
	_footer.max_lines_visible = -1
	var font: Font = _title.get_theme_font(&"font")
	var line: float = ceilf(font.get_height(FONT_SIZE))
	var room: float = _box.custom_minimum_size.y - 2 * (line + SEPARATION)
	for label: Label in [_title, _message, _footer]:
		if label.visible:
			room -= ceilf(font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT,
					_box.custom_minimum_size.x, FONT_SIZE).y) + SEPARATION
	var count: int = _list.get_child_count()
	var rows: int = mini(count, clampi(floori(room / line), MIN_ROWS, MAX_ROWS))
	_first = clampi(_first, maxi(_selected - rows + 1, 0), mini(_selected, count - rows))
	for i: int in count:
		(_list.get_child(i) as Label).visible = i >= _first and i < _first + rows
	_more_up.visible = count > rows
	_more_down.visible = count > rows
	_more_up.text = MORE_UP if _first > 0 else ""
	_more_down.text = MORE_DOWN if _first + rows < count else ""


static func _preview(item: ItemData) -> String:
	var lines := PackedStringArray()
	if item is EquipmentData:
		var gear: EquipmentData = item
		var stats := PackedStringArray([EquipmentData.kind_name(gear.kind)])
		if gear.describe_modifiers() != "":
			stats.append(gear.describe_modifiers())
		if not gear.allowed_characters.is_empty():
			stats.append("Only " + _wearers(gear.allowed_characters))
		if gear.unique:
			stats.append("Unique")
		lines.append("   ·   ".join(stats))
		for passive: PassiveData in gear.passives:
			var effect: String = passive.description if passive.description != "" else passive.display_name
			if passive.dormant_reason != "":
				effect += " (Inactive: %s)" % passive.dormant_reason
			elif not passive.benefits.is_empty() and passive.benefits != gear.allowed_characters:
				effect = "%s only: %s" % [_wearers(passive.benefits), effect]
			lines.append(effect)
	else:
		var restored: String = ItemData.describe_restored(item.restore_health - item.cost_health, item.restore_stamina)
		if restored != "":
			lines.append(restored)
	if item.description != "" and not item.description.begins_with("PLACEHOLDER"):
		lines.append(item.description)
	return "\n".join(lines)


static func _wearers(ids: Array[StringName]) -> String:
	var names := PackedStringArray()
	for id: StringName in ids:
		names.append(CharacterState.display_name_for(id))
	return " or ".join(names)


func _shelves() -> Array[ItemData]:
	return _shop.get_stock(GameState.progression.wholesale_items(), GameState.player.get_level())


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
	var shelves: Array[ItemData] = _stock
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
