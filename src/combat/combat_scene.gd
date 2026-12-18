class_name CombatScene
extends Control
## The battle screen: placeholder combatants, health and stamina bars, a
## command menu and action feedback, driving a [Battle].
##
## Call [method setup] before adding it to the tree. Otherwise it fights
## GameState's encounter in progress and then changes scene to wherever
## [method GameStateNode.finish_encounter] says; with no encounter it fights
## the placeholder enemy. Emits [signal finished] once the result has been
## shown and confirmed.

signal finished(outcome: Battle.Outcome)

enum Mode { WAITING, COMMAND, TARGET, ITEM, ENDED }

const DEFAULT_ENEMY: CharacterData = preload("res://data/enemies/placeholder_enemy.tres")
const FRAMES: SpriteFrames = preload("res://assets/placeholder/characters/player_frames.tres")
## Sergio, the player (James, 2026-12-17). 48x64 frames.
const PLAYER_FRAMES: SpriteFrames = preload("res://assets/characters/sergio/sergio_frames.tres")
const SPRITE_SCRIPT: GDScript = preload("res://src/actors/directional_sprite.gd")
const FONT_SIZE: int = 12
const CURSOR: String = "> "
const ENEMY_TINT := Color(1, 0.55, 0.55)
const HEALTH_COLOR := Color(0.35, 0.85, 0.4)
const STAMINA_COLOR := Color(0.35, 0.65, 1)
## Turn order strip along the top: one slot per upcoming action.
const QUEUE_SLOT := Vector2(72, 18)
const QUEUE_GAP: int = 4
const PARTY_QUEUE_COLOR := Color(1, 0.88, 0.45)
const ENEMY_QUEUE_COLOR := Color(1, 0.65, 0.65)

## Seconds each action's message stays up before the next turn. Tests set 0.
@export var turn_delay: float = 0.9

var battle: Battle
var mode: Mode = Mode.WAITING

var _enemy_data: Array[CharacterData] = []
var _player_state: CharacterState
var _inventory: Inventory
var _rng: RandomNumberGenerator
var _options: PackedStringArray = []
var _selected: int = 0
var _items: Array[ItemData] = []
var _guard := PressGuard.new()
var _finished: bool = false
var _just_acted: bool = false
## The command waiting for a target: &"attack" or &"special".
var _pending: StringName = &""

var _message: Label
var _menu: VBoxContainer
var _menu_title: Label
var _player_hp: ProgressBar
var _player_sp: ProgressBar
var _player_numbers: Label
var _sprites: Dictionary[Combatant, Node2D] = {}
var _enemy_bars: Dictionary[Combatant, ProgressBar] = {}
var _queue_slots: Array[Label] = []


## Who to fight, with whose health and items. [param rng] makes it repeatable.
func setup(enemies: Array[CharacterData], player_state: CharacterState,
		inventory: Inventory, rng: RandomNumberGenerator = null) -> void:
	_enemy_data = enemies
	_player_state = player_state
	_inventory = inventory
	_rng = rng


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if _enemy_data.is_empty() and GameState.encounter != null:
		# Started from the map: go back there (or to game over) afterwards.
		setup(GameState.encounter.enemies, GameState.player, GameState.inventory)
		finished.connect(_leave)
		MusicManager.enter_battle(GameState.encounter.music_cue)
	elif _enemy_data.is_empty():
		setup([DEFAULT_ENEMY] as Array[CharacterData], GameState.player, GameState.inventory)
	var states: Array[CharacterState] = []
	for data: CharacterData in _enemy_data:
		states.append(CharacterState.new(data))
	battle = Battle.new(_player_state, states, _inventory, _rng)
	_build()
	battle.action_resolved.connect(_on_action)
	battle.ended.connect(_on_ended)
	battle.turn_started.connect(_on_turn_started)
	_guard.arm(&"interact")
	_guard.arm(&"cancel")
	_show_message("PLACEHOLDER: a fight starts.")
	_start.call_deferred()


func _start() -> void:
	await _pause()
	battle.start()


func _physics_process(_delta: float) -> void:
	var pick: bool = _guard.take(&"interact")
	var back: bool = _guard.take(&"cancel")
	match mode:
		Mode.ENDED:
			if pick:
				confirm()
		Mode.COMMAND, Mode.TARGET, Mode.ITEM:
			if Input.is_action_just_pressed(&"move_down"):
				_select(wrapi(_selected + 1, 0, _options.size()))
			elif Input.is_action_just_pressed(&"move_up"):
				_select(wrapi(_selected - 1, 0, _options.size()))
			if pick:
				_pick(_selected)
			elif back and mode != Mode.COMMAND:
				_show_commands()


## Command menu choices, in order.
func get_options() -> PackedStringArray:
	return _options


func get_message() -> String:
	return _message.text


## Picks option [param index] in whatever menu is showing, as if chosen with
## the cursor.
func choose(index: int) -> void:
	if mode in [Mode.COMMAND, Mode.TARGET, Mode.ITEM] and index >= 0 and index < _options.size():
		_pick(index)


## Who the turn order strip shows, soonest first (whoever is acting first).
func get_turn_order_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for slot: Label in _queue_slots:
		if slot.get_parent().visible:
			names.append(slot.text)
	return names


## Leaves the result screen.
func confirm() -> void:
	if mode != Mode.ENDED or _finished:
		return
	_finished = true
	finished.emit(battle.outcome)


func _leave(outcome: Battle.Outcome) -> void:
	var won: bool = outcome == Battle.Outcome.VICTORY
	var restore: bool = GameState.encounter == null or GameState.encounter.restore_music_after
	# Before the scene changes, so a loss goes straight to the Game Over cue
	# and exploration music is never heard in between.
	MusicManager.end_battle(won, restore)
	var next: String = GameState.finish_encounter(won)
	get_tree().change_scene_to_file.call_deferred(next)


func _pick(index: int) -> void:
	match mode:
		Mode.COMMAND:
			match index:
				0:
					_choose_target(&"attack")
				1:
					if battle.player.can_use_special():
						_choose_target(&"special")
					else:
						_show_message("Not enough SP.")
				2:
					_show_items()
		Mode.TARGET:
			var targets: Array[Combatant] = battle.get_living_enemies()
			_act(_pending, targets[index])
		Mode.ITEM:
			if index >= _items.size():
				return
			var item: ItemData = _items[index]
			if battle.use_item(item) == null:
				_show_message("Not needed right now.")


func _choose_target(command: StringName) -> void:
	_pending = command
	var targets: Array[Combatant] = battle.get_living_enemies()
	if targets.size() == 1:
		_act(command, targets[0])
		return
	var names := PackedStringArray()
	for target: Combatant in targets:
		names.append(target.get_display_name())
	_show_menu(Mode.TARGET, "Target", names)


func _act(command: StringName, target: Combatant) -> void:
	if command == &"special":
		battle.use_special(target)
	else:
		battle.attack(target)


func _show_commands() -> void:
	var special: AbilityData = battle.player.get_special()
	var special_name: String = "%s (%d SP)" % [special.display_name, special.stamina_cost] \
			if special != null else "Special"
	_show_menu(Mode.COMMAND, "Command", PackedStringArray(["Attack", special_name, "Items"]))


func _show_items() -> void:
	_items = _inventory.get_items().filter(func(item: ItemData) -> bool: return item.usable_in_combat)
	var names := PackedStringArray()
	for item: ItemData in _items:
		names.append("%s   x%d" % [item.display_name, _inventory.get_count(item)])
	if names.is_empty():
		names.append("(nothing)")
	_show_menu(Mode.ITEM, "Items", names)


func _show_menu(menu_mode: Mode, title: String, options: PackedStringArray) -> void:
	mode = menu_mode
	_menu_title.text = title
	_options = options
	for child: Node in _menu.get_children():
		child.free()
	for option: String in options:
		_menu.add_child(_label(Color.WHITE))
	_select(0)
	_menu.get_parent().visible = true
	_guard.arm(&"interact")
	_guard.arm(&"cancel")


func _hide_menu() -> void:
	mode = Mode.WAITING
	_menu.get_parent().visible = false


func _select(index: int) -> void:
	_selected = index
	for i: int in _menu.get_child_count():
		(_menu.get_child(i) as Label).text = (CURSOR if i == _selected else "  ") + _options[i]


func _on_turn_started(actor: Combatant) -> void:
	_hide_menu()
	_refresh_queue()
	# Let the last action's message be read before the next turn.
	if _just_acted or actor != battle.player:
		_just_acted = false
		await _pause()
	if not is_inside_tree() or battle.get_current_actor() != actor:
		return
	if actor == battle.player:
		_show_commands()
	else:
		battle.run_enemy_turn()


func _on_action(action: BattleAction) -> void:
	_hide_menu()
	var who: String = action.actor.get_display_name()
	var whom: String = action.target.get_display_name()
	match action.kind:
		BattleAction.Kind.ATTACK:
			_show_message("%s attacks. %s takes %d damage." % [who, whom, action.amount])
		BattleAction.Kind.SPECIAL:
			_show_message("%s uses %s. %s takes %d damage." % [who, action.ability.display_name, whom, action.amount])
		BattleAction.Kind.ITEM:
			var verb: String = "drinks" if action.item.is_drink else "eats"
			_show_message("%s %s %s. %s." % [who, verb, action.item.display_name,
					ItemData.describe_restored(action.amount, action.stamina_amount)])
	_refresh()
	_flash(action.target, action.kind != BattleAction.Kind.ITEM)
	var shown: int = action.amount if action.amount > 0 or action.kind != BattleAction.Kind.ITEM \
			else action.stamina_amount
	_popup(action.target, shown, action.kind == BattleAction.Kind.ITEM)
	_just_acted = true


func _on_ended(outcome: Battle.Outcome) -> void:
	_hide_menu()
	_refresh_queue()
	await _pause()
	if not is_inside_tree():
		return
	for enemy: Combatant in battle.enemies:
		if enemy.is_out():
			_sprites[enemy].visible = false
	_show_message("Victory!" if outcome == Battle.Outcome.VICTORY else "Defeated...")
	mode = Mode.ENDED
	_guard.arm(&"interact")


func _pause() -> void:
	if turn_delay > 0.0:
		await get_tree().create_timer(turn_delay).timeout
	else:
		await get_tree().process_frame


func _show_message(text: String) -> void:
	_message.text = text


func _refresh() -> void:
	var p: CharacterState = battle.player.state
	_player_hp.max_value = p.get_max_health()
	_player_hp.value = p.health
	_player_sp.max_value = p.get_max_stamina()
	_player_sp.value = p.stamina
	_player_numbers.text = "HP %d/%d   SP %d/%d" % [p.health, p.get_max_health(), p.stamina, p.get_max_stamina()]
	for enemy: Combatant in battle.enemies:
		_enemy_bars[enemy].value = enemy.state.health
	for enemy: Combatant in battle.enemies:
		if enemy.is_out():
			_sprites[enemy].modulate.a = 0.35


## Redraws the strip from the battle's forecast: party gold, enemies red,
## the one acting now framed.
func _refresh_queue() -> void:
	var order: Array[Combatant] = []
	if not battle.is_over():
		order = battle.get_turn_order(_queue_slots.size())
	for i: int in _queue_slots.size():
		var slot: Label = _queue_slots[i]
		var panel: PanelContainer = slot.get_parent() as PanelContainer
		panel.visible = i < order.size()
		if not panel.visible:
			continue
		var who: Combatant = order[i]
		slot.text = who.get_display_name()
		slot.add_theme_color_override(&"font_color",
				PARTY_QUEUE_COLOR if who.side == Combatant.Side.PLAYER else ENEMY_QUEUE_COLOR)
		var style: StyleBoxFlat = panel.get_theme_stylebox(&"panel") as StyleBoxFlat
		style.border_color = Color.WHITE if i == 0 else Color(0.45, 0.45, 0.55)


func _flash(target: Combatant, hurt: bool) -> void:
	var sprite: Node2D = _sprites[target]
	var base: Color = sprite.modulate
	var tween: Tween = create_tween()
	tween.tween_property(sprite, ^"modulate", Color(1, 0.3, 0.3, base.a) if hurt else Color(0.5, 1, 0.5, base.a), 0.08)
	tween.tween_property(sprite, ^"modulate", base, 0.2)


func _popup(target: Combatant, amount: int, healing: bool) -> void:
	var label := _label(Color(0.5, 1, 0.5) if healing else Color.WHITE)
	label.text = ("+%d" if healing else "%d") % amount
	label.position = _sprites[target].position + Vector2(-8, -64)
	add_child(label)
	var tween: Tween = create_tween()
	tween.tween_property(label, ^"position:y", label.position.y - 16, 0.6)
	tween.parallel().tween_property(label, ^"modulate:a", 0.0, 0.6).set_delay(0.3)
	tween.tween_callback(label.queue_free)


# ---- layout (placeholder) -------------------------------------------------

func _build() -> void:
	var background := ColorRect.new()
	background.color = Color(0.12, 0.13, 0.17)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var ground := ColorRect.new()
	ground.color = Color(0.25, 0.25, 0.28)
	ground.position = Vector2(0, 150)
	ground.size = Vector2(640, 106)
	add_child(ground)

	var count: int = battle.enemies.size()
	for i: int in count:
		var enemy: Combatant = battle.enemies[i]
		var at := Vector2(160 - 20 * i, 140 + 70 * i - 35 * (count - 1))
		_sprites[enemy] = _sprite(at, Direction8.EAST, ENEMY_TINT)
		var name_label := _label(Color(1, 0.8, 0.8))
		name_label.text = enemy.get_display_name()
		name_label.position = at + Vector2(-40, 6)
		add_child(name_label)
		var bar := _bar(HEALTH_COLOR, Vector2(64, 4))
		bar.max_value = enemy.state.get_max_health()
		bar.position = at + Vector2(-32, 22)
		add_child(bar)
		_enemy_bars[enemy] = bar
	_sprites[battle.player] = _sprite(Vector2(470, 190), Direction8.WEST, Color.WHITE, PLAYER_FRAMES, 64)

	var first_x: float = (640 - TurnTimeline.FORECAST_LENGTH * (QUEUE_SLOT.x + QUEUE_GAP) + QUEUE_GAP) / 2.0
	for i: int in TurnTimeline.FORECAST_LENGTH:
		var panel := _panel(Vector2(first_x + i * (QUEUE_SLOT.x + QUEUE_GAP), 6), QUEUE_SLOT)
		var style: StyleBoxFlat = panel.get_theme_stylebox(&"panel") as StyleBoxFlat
		style.set_border_width_all(1)
		style.set_content_margin_all(2)
		panel.custom_minimum_size = QUEUE_SLOT
		panel.visible = false
		add_child(panel)
		var slot := _label(Color.WHITE)
		slot.add_theme_font_size_override(&"font_size", 9)
		slot.clip_text = true
		slot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot.custom_minimum_size = QUEUE_SLOT - Vector2(4, 4)
		panel.add_child(slot)
		_queue_slots.append(slot)

	var bottom := _panel(Vector2(8, 256), Vector2(624, 96))
	add_child(bottom)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override(&"separation", 16)
	bottom.add_child(columns)
	var left := VBoxContainer.new()
	left.add_theme_constant_override(&"separation", 3)
	left.custom_minimum_size = Vector2(380, 0)
	columns.add_child(left)
	_message = _label(Color(0.75, 0.9, 1))
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.custom_minimum_size = Vector2(380, 32)
	left.add_child(_message)
	var status := HBoxContainer.new()
	status.add_theme_constant_override(&"separation", 12)
	left.add_child(status)
	var player_name := _label(Color(1, 0.88, 0.45))
	player_name.text = battle.player.get_display_name()
	status.add_child(player_name)
	_player_numbers = _label(Color.WHITE)
	status.add_child(_player_numbers)
	_player_hp = _bar(HEALTH_COLOR, Vector2(160, 5))
	left.add_child(_player_hp)
	_player_sp = _bar(STAMINA_COLOR, Vector2(160, 5))
	left.add_child(_player_sp)

	var menu_box := VBoxContainer.new()
	menu_box.visible = false
	columns.add_child(menu_box)
	_menu_title = _label(Color(1, 0.88, 0.45))
	menu_box.add_child(_menu_title)
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override(&"separation", 0)
	menu_box.add_child(_menu)
	_refresh()


func _sprite(at: Vector2, facing: int, tint: Color, frames: SpriteFrames = FRAMES, height: int = 48) -> Node2D:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.set_script(SPRITE_SCRIPT)
	sprite.position = at
	sprite.offset = Vector2(0, -height / 2.0)
	sprite.modulate = tint
	add_child(sprite)
	sprite.call(&"show_state", facing, false)
	return sprite


func _panel(at: Vector2, panel_size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = at
	panel.size = panel_size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.11, 0.32, 0.95)
	style.set_border_width_all(2)
	style.border_color = Color(0.92, 0.92, 0.96)
	style.set_corner_radius_all(3)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override(&"panel", style)
	return panel


func _bar(color: Color, bar_size: Vector2) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = bar_size
	bar.size = bar_size
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.05, 0.05, 0.08)
	bar.add_theme_stylebox_override(&"fill", fill)
	bar.add_theme_stylebox_override(&"background", back)
	return bar


func _label(color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	label.add_theme_color_override(&"font_color", color)
	return label
