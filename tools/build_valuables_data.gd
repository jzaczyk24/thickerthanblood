extends SceneTree
## Writes the Valuables economy data (docs/QUEENS_DEEP_CUTS.md, "Electronics"
## and "Fell Off a Truck"; ADR 0018) from docs/data/valuables.json, the
## canonical catalog: one ValuableData per entry (names, base prices, rarity
## and inspection copy exactly as the catalog has them), Sergio's
## secondhand stereo as a keepsake that can never be sold, and the shop
## templates (sporting goods, sneakers, jewelry, electronics, pawnshop,
## Darius's storefront).
##
##   godot --headless --path . -s res://tools/build_combat_lab_data.gd
##   godot --headless --path . -s res://tools/build_kits_data.gd
##   godot --headless --path . -s res://tools/build_equipment_data.gd
##   godot --headless --path . -s res://tools/build_weapons_data.gd
##   godot --headless --path . -s res://tools/build_firearms_data.gd
##   godot --headless --path . -s res://tools/build_ai_data.gd
##   godot --headless --path . -s res://tools/build_progression_data.gd
##   godot --headless --path . -s res://tools/build_valuables_data.gd
##
## Store names are placeholders (no real brands in game content). Which
## pieces each template stocks is a PLACEHOLDER pick from existing gear.

const CATALOG: String = "res://docs/data/valuables.json"
const VALUABLES: String = "res://data/valuables/"
const KEEPSAKES: String = "res://data/keepsakes/"
const TEMPLATES: String = "res://data/shops/templates/"
## Story flag that opens Darius's storefront (set by a future quest).
const STOREFRONT_FLAG: StringName = &"darius_storefront_open"


func _initialize() -> void:
	for dir: String in [VALUABLES, KEEPSAKES, TEMPLATES]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG))
	if not parsed is Array:
		push_error("can't read %s" % CATALOG)
		quit(1)
		return
	for entry: Dictionary in parsed:
		var item := ValuableData.new()
		item.id = StringName(entry["id"])
		item.display_name = entry["name"]
		item.description = entry.get("description", "")
		item.base_usd = int(entry["base_usd"])
		item.price = item.base_usd * 100
		item.rarity = StringName(entry["rarity"])
		item.category = &"electronics"
		_save(item, VALUABLES + String(item.id) + ".tres")
	var stereo := ItemData.new()
	stereo.id = &"secondhand_stereo"
	stereo.display_name = "Secondhand Stereo"
	stereo.description = ""
	stereo.price = 5000
	stereo.keepsake = true
	stereo.usable_in_combat = false
	_save(stereo, KEEPSAKES + "secondhand_stereo.tres")

	# Reusable reward events for tournaments and side stories to fire
	# (GameState.progression_event); which prize is PLACEHOLDER.
	_event(&"prize_tournament_placeholder", "PLACEHOLDER tournament prize", VALUABLES + "sealed_console.tres")
	_event(&"reward_side_story_placeholder", "PLACEHOLDER side story reward", VALUABLES + "digital_camera.tres")

	var eq: String = "res://data/equipment/"
	_shop(&"sporting_goods", "PLACEHOLDER sporting goods (Modell's spot)", [
		eq + "weapons/ordinary/wooden_baseball_bat.tres", eq + "aluminum_bat.tres",
		eq + "weapons/ordinary/hockey_stick.tres", eq + "weapons/ordinary/imported_fighting_gloves.tres",
		eq + "weapons/ordinary/boxing_wraps.tres", eq + "clothing/basketball_sneakers.tres",
		eq + "clothing/black_fitted.tres", eq + "clothing/throwback_jersey.tres"], [])
	_shop(&"sneakers", "PLACEHOLDER sneaker store", [
		eq + "clothing/basketball_sneakers.tres", eq + "clothing/white_uptowns.tres"], [])
	_shop(&"jewelry", "PLACEHOLDER jewelry store", [
		eq + "lucky_chain.tres", eq + "accessories/gold_cuban_link.tres",
		eq + "accessories/diamond_studs.tres", eq + "accessories/swiss_automatic.tres"], [])
	_shop(&"electronics", "PLACEHOLDER electronics shop", [
		eq + "accessories/two_way_pager.tres", eq + "accessories/digital_shock_watch.tres"], [&"electronics"])
	_shop(&"pawnshop", "PLACEHOLDER pawnshop", [
		eq + "accessories/swiss_automatic.tres", eq + "weapons/ordinary/boombox.tres"], [&"electronics"])
	var darius: ShopData = _shop(&"darius_storefront", "PLACEHOLDER Darius's storefront", [
		eq + "wholesale/wholesale_sneakers.tres", eq + "clothing/white_uptowns.tres"], [&"electronics"], false)
	darius.wholesale_network = true
	darius.requires_flag = STOREFRONT_FLAG
	_save(darius, TEMPLATES + "darius_storefront.tres")
	print("valuables: %d items, 1 keepsake, 6 shop templates" % (parsed as Array).size())
	quit()


func _event(id_: StringName, title: String, prize: String) -> void:
	var event := ProgressionEventData.new()
	event.id = id_
	event.display_name = title
	var items: Array[ItemData] = [load(prize) as ItemData]
	event.reward_items = items
	_save(event, "res://data/progression/events/" + String(id_) + ".tres")


func _shop(template: StringName, title: String, stock_paths: Array[String],
		buys: Array[StringName], save: bool = true) -> ShopData:
	var shop := ShopData.new()
	shop.id = template
	shop.template = template
	shop.display_name = title
	var stock: Array[ItemData] = []
	for path: String in stock_paths:
		var item: ItemData = load(path)
		if item == null:
			push_error("missing stock %s" % path)
			continue
		stock.append(item)
	shop.stock = stock
	shop.buys = buys
	if save:
		_save(shop, TEMPLATES + String(template) + ".tres")
	return shop


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("can't save %s: %s" % [path, error_string(err)])
	resource.take_over_path(path)
