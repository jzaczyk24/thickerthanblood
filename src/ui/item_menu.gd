class_name ItemMenu
extends ListMenu
## The player's items and gear, opened with menu_open while walking. Picking
## food eats it, picking clothing, a weapon or an accessory puts it on, and
## picking a worn slot takes it off. Stats show at the bottom, so better gear
## visibly helps. A stand-in for the pause menu (task 13).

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
		var line: String = "%s   x%d" % [item.display_name, GameState.inventory.get_count(item)]
		if item is EquipmentData:
			line += "   (%s)" % (item as EquipmentData).describe_modifiers()
		options.append(line)
	if options.is_empty():
		options.append("(nothing)")
	var p: CharacterState = GameState.player
	for value: int in EquipmentData.Slot.values():
		var slot := value as EquipmentData.Slot
		var worn: EquipmentData = p.get_equipped(slot)
		options.append("%s: %s" % [EquipmentData.slot_name(slot), worn.display_name if worn else "-"])
	var stats: StatBlock = p.get_stats()
	show_list("Items", options, "HP %d/%d   SP %d/%d\nSTR %d  VIT %d  SPD %d  TEC %d  LCK %d" % [p.health, p.get_max_health(),
			p.stamina, p.get_max_stamina(), stats.attack, stats.defense, stats.speed, stats.technique, stats.luck])


## Index of the first slot row, after the items (or "(nothing)").
func _first_slot_row() -> int:
	return maxi(_items.size(), 1)


func _on_pick(index: int) -> void:
	if index >= _first_slot_row():
		var slot := (index - _first_slot_row()) as EquipmentData.Slot
		var worn: EquipmentData = GameState.player.get_equipped(slot)
		if worn != null and GameState.inventory.unequip(slot, GameState.player):
			set_message("Took off: %s" % worn.display_name)
		_reopen()
		return
	if index >= _items.size():
		return
	var item: ItemData = _items[index]
	if item is EquipmentData:
		var gear: EquipmentData = item
		if GameState.inventory.equip(gear, GameState.player):
			set_message("Put on: %s (%s)" % [gear.display_name, gear.describe_modifiers()])
		_reopen()
		return
	var health_before: int = GameState.player.health
	var stamina_before: int = GameState.player.stamina
	if GameState.inventory.use(item, GameState.player):
		set_message("%s: %s (%s)" % [item.get_use_verb(), item.display_name, ItemData.describe_restored(
				GameState.player.health - health_before, GameState.player.stamina - stamina_before)])
		used.emit(item)
	else:
		set_message("Not needed right now.")
	_reopen()


## Rebuilds the list, keeping the message.
func _reopen() -> void:
	var message: String = get_message()
	open()
	set_message(message)
