extends SceneTree
## Writes Whitestone's data (docs/levels/WHITESTONE.md): the hall closet
## finds, the blue paper cup of coffee, the missing delivery, the deli's
## stock, the three tracked side quests and their progression events.
##
##   godot --headless --path . -s res://tools/build_whitestone_data.gd
##
## Run after tools/build_equipment_data.gd and tools/build_weapons_data.gd
## (it points at their Plastic Couch Cover, JHS 914 Gym Shirt and Sunday
## Best), and before tools/build_whitestone.gd. Lines quoted in
## docs/QUEENS_DEEP_CUTS.md are verbatim; every other line of copy says
## PLACEHOLDER for James to replace.

const ITEMS: String = "res://data/items/"
const QUEST_ITEMS: String = "res://data/items/quest/"
const KEEPSAKES: String = "res://data/keepsakes/"
const QUESTS: String = "res://data/quests/"
const EVENTS: String = "res://data/progression/events/"
const SHOPS: String = "res://data/shops/"
const SUNDAY_BEST: String = "res://data/equipment/weapons/grails/sunday_best.tres"
const NO_TEXT: String = ""
## Bond points per side story: first playtest value, like the rest of ADR 0017.
const SIDE_POINTS: int = 20


func _initialize() -> void:
	for dir: String in [QUEST_ITEMS, KEEPSAKES, QUESTS]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))

	# "Around the borough": a blue paper coffee cup restores a little HP and SP.
	var coffee := _item(ITEMS + "blue_paper_coffee.tres", &"blue_paper_coffee", "Coffee (Blue Paper Cup)", NO_TEXT, 100)
	coffee.restore_health = 10
	coffee.restore_stamina = 10
	coffee.is_drink = true
	_save(coffee, coffee.resource_path)

	# The hall closet.
	var towels := _item(KEEPSAKES + "the_good_towels.tres", &"the_good_towels", "The Good Towels", NO_TEXT, 0)
	towels.refuse_use_line = "Those are for company."
	towels.usable_in_combat = false
	_save(towels, towels.resource_path)
	var palm := _item(KEEPSAKES + "last_years_palm.tres", &"last_years_palm", "Last Year’s Palm", NO_TEXT, 0)
	palm.keepsake = true
	palm.usable_in_combat = false
	_save(palm, palm.resource_path)

	# The lawn chair summit.
	var package := _item(QUEST_ITEMS + "missing_delivery.tres", &"missing_delivery", "Missing Delivery", NO_TEXT, 0)
	package.quest_item = true
	package.usable_in_combat = false
	_save(package, package.resource_path)

	var deli := ShopData.new()
	deli.id = &"whitestone_deli"
	deli.display_name = "Salumeria"
	var stock: Array[ItemData] = [coffee]
	for id_: String in ["sandwich", "spark_cola", "diet_spark", "chillsteep_lemon"]:
		stock.append(load(ITEMS + id_ + ".tres") as ItemData)
	deli.stock = stock
	_save(deli, SHOPS + "whitestone_deli.tres")
	# Juniper Valley Deli and Grill (James, playtest 06): the approved deli
	# stock until its own menu is priced (docs/DINING_DESIGN.md, TBD).
	var juniper: ShopData = deli.duplicate()
	juniper.id = &"juniper_valley"
	juniper.display_name = "Juniper Valley Deli and Grill"
	_save(juniper, SHOPS + "juniper_valley.tres")

	var sunday_best: ItemData = load(SUNDAY_BEST)
	_event(&"side_whitestone_communion_money", "Side story: The Communion Money", [])
	_event(&"side_whitestone_lawn_chair_summit", "Side story: The Lawn Chair Summit", [])
	_event(&"side_whitestone_barbers_story", "Side story: The Barber's Story", [sunday_best])

	var communion := _quest(&"communion_money", "The communion money", "Kid on 14th Avenue", [
		"Ask the kid's mother about the communion money.",
		"Price a used console.",
		"Tell the kid what a used console costs.",
	], &"side_whitestone_communion_money")
	# The kid's money, kept apart from the player's (QUEENS_DEEP_CUTS.md).
	communion.fund_label = "Communion money (not yours)"
	communion.fund_cents = 0
	_save(communion, communion.resource_path)
	var summit := _quest(&"lawn_chair_summit", "The lawn chair summit", "Neighbor waiting on a delivery", [
		"Ask the guys in lawn chairs outside the garage.",
		"Bring them coffee, one each (3).",
		"Take the package back to the neighbor.",
	], &"side_whitestone_lawn_chair_summit")
	summit.set_flags = [&"whitestone_package_delivered"]
	_save(summit, summit.resource_path)
	var barber := _quest(&"barbers_story", "The barber's story", "Barber on 14th Avenue", [
		"Come back for the next part of the barber's story (2 of 3).",
		"Come back for the end of the barber's story (3 of 3).",
		"Hear how it ends.",
	], &"side_whitestone_barbers_story")
	# "Keep the shop open for gossip and side leads" (COMBAT_DESIGN.md).
	barber.set_flags = [&"barber_shop_open"]
	_save(barber, barber.resource_path)
	print("whitestone data written")
	quit()


func _item(path: String, id_: StringName, title: String, text: String, price: int) -> ItemData:
	var item := ItemData.new()
	item.id = id_
	item.display_name = title
	item.description = text
	item.price = price
	item.resource_path = path
	return item


func _quest(id_: StringName, title: String, giver: String, objectives: Array[String], event: StringName) -> QuestData:
	var quest := QuestData.new()
	quest.id = id_
	quest.title = title
	quest.neighborhood = "Whitestone"
	quest.giver = giver
	quest.objectives = objectives
	quest.progression_event = event
	quest.resource_path = QUESTS + String(id_) + ".tres"
	return quest


func _event(id_: StringName, title: String, rewards: Array[ItemData]) -> void:
	var event := ProgressionEventData.new()
	event.id = id_
	event.display_name = title
	event.bond_points = {&"sergio_alex": SIDE_POINTS}
	event.reward_items = rewards
	_save(event, EVENTS + String(id_) + ".tres")


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("can't save %s: %s" % [path, error_string(err)])
	resource.take_over_path(path)
