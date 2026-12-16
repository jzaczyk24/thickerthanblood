class_name ItemMenu
extends ListMenu
## The player's items, opened with menu_open while walking. Picking food eats
## it. A stand-in for the pause menu's item screen (task 13).

signal used(item: ItemData)

var _items: Array[ItemData] = []


func _physics_process(delta: float) -> void:
	if not is_open():
		if is_instance_valid(player) and player.controls_enabled and _guard.take(&"menu_open"):
			open()
		return
	if _guard.take(&"menu_open"):
		close()
		return
	super(delta)


func open() -> void:
	_items = GameState.inventory.get_items()
	var options := PackedStringArray()
	for item: ItemData in _items:
		options.append("%s   x%d" % [item.display_name, GameState.inventory.get_count(item)])
	if options.is_empty():
		options.append("(nothing)")
	var p: CharacterState = GameState.player
	show_list("Items", options, "HP %d/%d   SP %d/%d" % [p.health, p.get_max_health(), p.stamina, p.get_max_stamina()])


func _on_pick(index: int) -> void:
	if index >= _items.size():
		return
	var item: ItemData = _items[index]
	var health_before: int = GameState.player.health
	var stamina_before: int = GameState.player.stamina
	if GameState.inventory.use(item, GameState.player):
		set_message("%s: %s (%s)" % [item.get_use_verb(), item.display_name, ItemData.describe_restored(
				GameState.player.health - health_before, GameState.player.stamina - stamina_before)])
		used.emit(item)
	else:
		set_message("Not needed right now.")
	var message: String = get_message()
	open()
	set_message(message)
