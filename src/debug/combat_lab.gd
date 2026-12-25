class_name CombatLab
extends Control
## Development-only combat testing scene (debug builds: title menu
## "DEV: COMBAT LAB"). Pick up to four party members and any mix of enemies,
## set up each character's kit (Sergio's styles and neighborhoods, Alex's
## phonebook, Darius's sneakers, Tina's reserve) and everyone's equipment (a
## sample loadout, one extra piece of any kind, who wears Ettore's Watch),
## then fight. Every kit skill,
## signature option and ultimate can be reached from here; "Meters start
## full" makes the ultimates available on the first turn. Everyone starts
## fresh each fight; nothing touches the saved game, except the rows
## marked "Saved game" (developer unlocks: Sergio's weapon masteries, His
## Father's Hands, every grail and personal weapon, see [DevUnlocks]); the
## lab's Sergio uses those.
##
## Up and down choose a row. Interact toggles or steps the row (or starts
## the fight); left and right step counts and settings. Cancel goes back to
## the title.

const COMBAT: PackedScene = preload("res://src/combat/combat_scene.tscn")
const TITLE_SCENE: String = "res://src/ui/title_screen.tscn"
## Party members in slot order. Sergio is the 0.1 street character.
const PARTY: Array[String] = [
	"res://data/characters/player.tres", "res://data/characters/alex.tres",
	"res://data/characters/darius.tres", "res://data/characters/tina.tres",
]
const ENEMIES: Array[String] = [
	"res://data/enemies/placeholder_enemy.tres", "res://data/enemies/dev/punk.tres",
	"res://data/enemies/dev/heavy.tres", "res://data/enemies/dev/quick.tres",
	"res://data/enemies/dev/shot_caller.tres", "res://data/enemies/dev/heckler.tres",
	"res://data/enemies/dev/boss.tres", "res://data/enemies/dev/armed_punk.tres",
	"res://data/enemies/dev/armed_thug.tres",
]
const WATCH: String = "res://data/equipment/heirlooms/ettores_watch.tres"
const WATCH_WEARERS: Array[String] = ["nobody", "Sergio", "Alex"]
const SKILL_DIR: String = "res://data/abilities/dev/"
const SNEAKERS: String = "res://data/equipment/dev/premium_sneakers.tres"
## What the lab's bag holds at the start of every fight: path -> count.
const BAG: Dictionary[String, int] = {
	"res://data/items/pizza_slice.tres": 3, "res://data/items/spark_cola.tres": 3,
	"res://data/items/turbolixr.tres": 1, "res://data/items/dev_revive.tres": 3,
	"res://data/items/handgun_rounds.tres": 12, "res://data/items/taser_cartridge.tres": 4,
}
const MAX_EACH: int = 3
const AI_ENCOUNTER: String = "res://data/encounters/dev/ai_tier_%d.tres"
const AI_NAMES: Array[String] = ["off (use the enemy counts)", "Tier I: three street punks",
	"Tier II: two thugs and a punk", "Tier III: an enforcer and two punks",
	"Tier IV: a lieutenant and two hired thugs", "Tier V: a professional and an enforcer",
	"Tier VI: the mastermind and a professional"]
const MAX_ENEMIES: int = 7
const MORALE_NAMES: Array[String] = ["random coin", "Panic", "Resolve"]
## Rows shown at once; the list scrolls with the cursor.
const VISIBLE_ROWS: int = 21
const RELATIONSHIP_STEPS: Array[int] = [100, 125, 150]
const HP_STEPS: Array[int] = [100, 75, 50, 25, 10]
const SP_STEPS: Array[int] = [100, 75, 50, 25, 0]

var party_on: Array[bool] = [true, true, false, false]
var enemy_counts: Array[int] = [0, 1, 0, 0, 0, 0, 0, 0, 0]
var allow_escape: bool = true
## Each fight uses this seed, then it goes up by one.
var fight_seed: int = 2002
var combat: CombatScene
## Everyone's level, and the HP and SP they start with, in percent.
var level: int = 1
var hp_percent: int = 100
var sp_percent: int = 100

## Kit settings.
var sergio_style: int = 0
var sergio_rank: int = 1
var neighborhoods: int = 0
## Alex's six equipped contacts, by id.
var phonebook: Array[StringName] = []
var after_funeral: bool = false
var relationship: int = 100
var darius_sneakers: bool = false
var tina_reserve: int = 0
## Every ultimate ready on turn one.
var meters_full: bool = false
## Add the PLACEHOLDER shared-rule test skills to everyone's kit skills.
var test_skills: bool = false
## The Sit-Down can work in this fight.
var terms_possible: bool = false
## Equipment, per party slot: which sample loadout (0: none, then
## [method get_loadout_options]) and one extra piece (0: none, then
## [method get_piece_options]).
var loadout_pick: Array[int] = [0, 0, 0, 0]
var piece_pick: Array[int] = [0, 0, 0, 0]
## Melee weapon per party slot (0: empty slot, then [method get_weapon_options]).
var weapon_pick: Array[int] = [0, 0, 0, 0]
## Holster per party slot (0: empty, then [method get_holster_options]).
## Lab fights start with a full gun and Taser.
var holster_pick: Array[int] = [0, 0, 0, 0]
## The first draw's coin: 0 random, 1 Panic, 2 Resolve.
var morale_pick: int = 0
## Enemy intelligence test encounter: 0 off (use the counts below), 1-6 the
## representative encounter for that tier (ADR 0016).
var ai_pick: int = 0
## Open the enemy-mind inspector when the fight starts (F6 toggles it).
var mind_panel: bool = true
## Lab fights use the saved game's relationships and training (ADR 0017):
## learned skills, Alex's network, kit rewards, pair attacks.
var use_progression: bool = true
## The progression event the "event" row fires.
var event_pick: int = 0
var _relationship_menu: RelationshipMenu
## Who wears Ettore's Watch: 0 nobody, 1 Sergio, 2 Alex.
var watch_on: int = 0
## The last fight's party (shared bag and equipment), for tests.
var last_party: Party

var _row: int = 0
## One entry per row: [kind, index].
var _keys: Array[Array] = []
var _rows: Array[String] = []
var _party_data: Array[CharacterData] = []
var _enemy_data: Array[CharacterData] = []
var _skills: Array[AbilityData] = []
var _list: VBoxContainer
var _note: Label
var _guard := PressGuard.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for path: String in PARTY:
		_party_data.append(load(path))
	for path: String in ENEMIES:
		_enemy_data.append(load(path))
	for file: String in DirAccess.get_files_at(SKILL_DIR):
		if file.trim_suffix(".remap").ends_with(".tres"):
			_skills.append(load(SKILL_DIR + file.trim_suffix(".remap")))
	var alex_kit: AlexKitData = _party_data[1].kit as AlexKitData
	if alex_kit != null:
		phonebook = alex_kit.equipped.duplicate()
		after_funeral = alex_kit.after_funeral
	_build()
	_guard.arm(&"interact")
	_guard.arm(&"cancel")
	_redraw()


func _physics_process(_delta: float) -> void:
	if combat != null or (_relationship_menu != null and _relationship_menu.is_open()):
		return
	if Input.is_action_just_pressed(&"move_down"):
		_row = wrapi(_row + 1, 0, _rows.size())
		_redraw()
	elif Input.is_action_just_pressed(&"move_up"):
		_row = wrapi(_row - 1, 0, _rows.size())
		_redraw()
	elif Input.is_action_just_pressed(&"move_right"):
		_step(_row, 1)
	elif Input.is_action_just_pressed(&"move_left"):
		_step(_row, -1)
	if _guard.take(&"interact"):
		activate(_row)
	elif _guard.take(&"cancel"):
		get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)


## What the lab rows say, top to bottom.
func get_rows() -> Array[String]:
	return _rows


## The row index of the first row of [param kind] ("party", "enemy",
## "contact", "start"...), or -1.
func find_row(kind: String, index: int = 0) -> int:
	for i: int in _keys.size():
		if _keys[i][0] == kind and _keys[i][1] == index:
			return i
	return -1


## Runs row [param index] as if chosen.
func activate(index: int) -> void:
	_row = index
	if index < 0 or index >= _keys.size():
		return
	match _keys[index][0]:
		"start":
			start_fight()
			return
		"back":
			get_tree().change_scene_to_file.call_deferred(TITLE_SCENE)
			return
	_step(index, 1)


## Starts the chosen fight. Returns the combat scene, or null if no enemies.
func start_fight() -> CombatScene:
	var foes: Array[CharacterData] = []
	if ai_pick > 0:
		foes.assign((load(AI_ENCOUNTER % ai_pick) as EncounterData).enemies)
	for i: int in (ENEMIES.size() if ai_pick == 0 else 0):
		for n: int in (enemy_counts[i] if i < enemy_counts.size() else 0):
			foes.append(_enemy_data[i])
	if foes.is_empty():
		_note.text = "Add at least one enemy."
		return null
	var bag := Inventory.new()
	for path: String in BAG:
		bag.add(load(path), BAG[path])
	var group := Party.new(bag)
	var members: Array[CharacterState] = []
	for i: int in PARTY.size():
		if party_on[i]:
			var state := CharacterState.new(_for_fight(_party_data[i]))
			state.gain_xp(state.curve.get_xp_for(level))
			if i == 0:
				state.taser_trained = GameState.player.taser_trained
				# The saved game's weapon progress (developer unlocks).
				state.masteries = GameState.player.masteries.duplicate()
				state.fathers_hands = GameState.player.fathers_hands
			group.add_member(state)
			_dress(group, state, i)
			members.append(state)
	if watch_on > 0 and party_on[watch_on - 1]:
		var wearer: CharacterState = members[party_on.slice(0, watch_on - 1).count(true)]
		if not group.owns(load(WATCH)):
			group.acquire(load(WATCH))
		group.equip(wearer, load(WATCH), EquipmentData.Slot.ACCESSORY_1)
	var rules: FirearmRules = FirearmRules.get_rules()
	for state: CharacterState in members:
		state.heal(state.get_max_health())
		state.restore_stamina(state.get_max_stamina())
		state.loaded_rounds = rules.capacity
		state.taser_cartridges = rules.taser_capacity
		state.health = maxi(state.get_max_health() * hp_percent / 100, 1)
		state.stamina = state.get_max_stamina() * sp_percent / 100
	last_party = group
	var rng := RandomNumberGenerator.new()
	rng.seed = fight_seed
	combat = COMBAT.instantiate() as CombatScene
	combat.setup(foes, members[0], bag, rng)
	var allies: Array[CharacterState] = []
	allies.assign(members.slice(1))
	combat.setup_party(allies, allow_escape, terms_possible)
	combat.finished.connect(_on_finished)
	combat.forced_morale = morale_pick
	combat.show_mind = mind_panel and OS.is_debug_build()
	combat.progression = GameState.progression if use_progression else null
	visible = false
	get_parent().add_child(combat)
	return combat


## Shows the relationship menu over the lab (saved game's progress).
func open_relationship_menu() -> RelationshipMenu:
	if _relationship_menu == null:
		_relationship_menu = RelationshipMenu.new()
		add_child(_relationship_menu)
		_relationship_menu.closed.connect(func() -> void:
			_guard.arm(&"interact")
			_guard.arm(&"cancel")
			_redraw())
	_relationship_menu.open()
	return _relationship_menu


func _on_finished(outcome: Battle.Outcome) -> void:
	_note.text = "Last fight (seed %d): %s%s in %d turns." % [fight_seed,
			String(Battle.Outcome.keys()[outcome]).capitalize(),
			" (peaceful)" if combat.battle.peaceful else "", combat.battle.turn_count]
	fight_seed += 1
	combat.queue_free()
	combat = null
	visible = true
	_guard.arm(&"interact")
	_guard.arm(&"cancel")
	_redraw()


## Puts member [param i]'s chosen loadout and extra piece on [param state].
func _dress(group: Party, state: CharacterState, i: int) -> void:
	var loadouts: Array[LoadoutData] = get_loadout_options(i)
	if loadout_pick[i] > 0 and loadout_pick[i] <= loadouts.size():
		group.apply_loadout(state, loadouts[loadout_pick[i] - 1])
	var holsters: Array[EquipmentData] = get_holster_options(i)
	if holster_pick[i] > 0 and holster_pick[i] <= holsters.size():
		var piece: EquipmentData = holsters[holster_pick[i] - 1]
		if not group.owns(piece) or (not piece.unique and not group.inventory.has(piece)):
			group.acquire(piece)
		group.equip(state, piece, EquipmentData.Slot.HOLSTER)
	var weapons: Array[EquipmentData] = get_weapon_options(i)
	if weapon_pick[i] > 0 and weapon_pick[i] <= weapons.size():
		var weapon: EquipmentData = weapons[weapon_pick[i] - 1]
		if not group.owns(weapon) or (not weapon.unique and not group.inventory.has(weapon)):
			group.acquire(weapon)
		group.equip(state, weapon, EquipmentData.Slot.WEAPON)
	var pieces: Array[EquipmentData] = get_piece_options(i)
	if piece_pick[i] > 0 and piece_pick[i] <= pieces.size():
		var piece: EquipmentData = pieces[piece_pick[i] - 1]
		var at: int = EquipmentData.Slot.ACCESSORY_2 if piece.kind == EquipmentData.Kind.ACCESSORY else -1
		if not group.owns(piece) or (not piece.unique and not group.inventory.has(piece)):
			group.acquire(piece)
		group.equip(state, piece, at)
	if i == 2 and darius_sneakers:
		if not group.inventory.has(load(SNEAKERS)):
			group.acquire(load(SNEAKERS))
		group.equip(state, load(SNEAKERS))


## Sample loadouts for party slot [param i].
func get_loadout_options(i: int) -> Array[LoadoutData]:
	return EquipmentCatalog.get_loadouts(_party_data[i].id)


## Melee weapons party slot [param i] can hold (His Father's Hands is the
## empty slot, never held).
func get_weapon_options(i: int) -> Array[EquipmentData]:
	var probe := CharacterState.new(_party_data[i])
	return EquipmentCatalog.get_all().filter(func(item: EquipmentData) -> bool:
		return item.kind == EquipmentData.Kind.WEAPON and not item.tags.has(&"mastery") \
				and probe.why_cannot_wear(item) == "")


## Handguns or the Taser party slot [param i] can holster.
func get_holster_options(i: int) -> Array[EquipmentData]:
	var probe := CharacterState.new(_party_data[i])
	probe.taser_trained = i == 0 and GameState.player.taser_trained
	return EquipmentCatalog.get_all().filter(func(item: EquipmentData) -> bool:
		return item.kind == EquipmentData.Kind.HOLSTER and probe.why_cannot_wear(item) == "")


## Every piece party slot [param i] could wear, except Ettore's Watch (its
## own row).
func get_piece_options(i: int) -> Array[EquipmentData]:
	var probe := CharacterState.new(_party_data[i])
	return EquipmentCatalog.get_all().filter(func(item: EquipmentData) -> bool:
		return item.resource_path != WATCH and probe.why_cannot_wear(item) == "")


## A copy of [param data] with this lab's kit settings (and the shared-rule
## test skills, if on). The real resources are never changed.
func _for_fight(data: CharacterData) -> CharacterData:
	var copy: CharacterData = data.duplicate() as CharacterData
	if test_skills or copy.skills.is_empty():
		var skills: Array[AbilityData] = copy.skills.duplicate()
		skills.append_array(_skills)
		copy.skills = skills
	if copy.kit == null:
		return copy
	copy.kit = copy.kit.duplicate() as KitData
	if copy.kit is SergioKitData:
		var kit: SergioKitData = copy.kit
		kit.starting_style = sergio_style
		var ranks: Array[int] = []
		for i: int in kit.styles.size():
			ranks.append(sergio_rank)
		kit.style_ranks = ranks
		kit.neighborhoods_completed = neighborhoods
		kit.start_marks = kit.marks_needed if meters_full else 0
	elif copy.kit is AlexKitData:
		var kit: AlexKitData = copy.kit
		kit.equipped = phonebook.duplicate()
		kit.after_funeral = after_funeral
		kit.relationship_percent = relationship
		kit.start_influence = kit.max_influence if meters_full else kit.start_influence
	elif copy.kit is DariusKitData:
		var kit: DariusKitData = copy.kit
		kit.start_heat = kit.max_heat if meters_full else 0
	elif copy.kit is TinaKitData:
		var kit: TinaKitData = copy.kit
		kit.reserve = tina_reserve
		kit.start_golden = kit.golden_marks if meters_full else 0
	return copy


## Changes row [param index] by [param step] (toggles ignore the sign).
func _step(index: int, step: int) -> void:
	if index < 0 or index >= _keys.size():
		return
	var kind: String = _keys[index][0]
	var i: int = _keys[index][1]
	match kind:
		"party":
			party_on[i] = not party_on[i]
			if not party_on.has(true):
				party_on[i] = true
				_note.text = "Somebody has to fight."
		"enemy":
			_change_enemy(i, step)
		"level":
			level = wrapi(level - 1 + step, 0, LevelCurve.get_default().thresholds.size() + 1) + 1
		"hp":
			hp_percent = HP_STEPS[wrapi(HP_STEPS.find(hp_percent) + step, 0, HP_STEPS.size())]
		"sp":
			sp_percent = SP_STEPS[wrapi(SP_STEPS.find(sp_percent) + step, 0, SP_STEPS.size())]
		"seed":
			fight_seed = maxi(fight_seed + step, 0)
		"style":
			sergio_style = wrapi(sergio_style + step, 0, _sergio_styles().size())
		"rank":
			sergio_rank = wrapi(sergio_rank - 1 + step, 0, 3) + 1
		"hoods":
			neighborhoods = wrapi(neighborhoods + step, 0, 7)
		"contact":
			_toggle_contact(i)
		"funeral":
			after_funeral = not after_funeral
		"relationship":
			var at: int = RELATIONSHIP_STEPS.find(relationship)
			relationship = RELATIONSHIP_STEPS[wrapi(at + step, 0, RELATIONSHIP_STEPS.size())]
		"sneakers":
			darius_sneakers = not darius_sneakers
		"reserve":
			tina_reserve = wrapi(tina_reserve + step, 0, 4)
		"full":
			meters_full = not meters_full
		"test_skills":
			test_skills = not test_skills
		"terms":
			terms_possible = not terms_possible
		"escape":
			allow_escape = not allow_escape
		"loadout":
			loadout_pick[i] = wrapi(loadout_pick[i] + step, 0, get_loadout_options(i).size() + 1)
		"piece":
			piece_pick[i] = wrapi(piece_pick[i] + step, 0, get_piece_options(i).size() + 1)
		"watch":
			watch_on = wrapi(watch_on + step, 0, WATCH_WEARERS.size())
		"holster":
			holster_pick[i] = wrapi(holster_pick[i] + step, 0, get_holster_options(i).size() + 1)
		"morale":
			morale_pick = wrapi(morale_pick + step, 0, MORALE_NAMES.size())
		"ai":
			ai_pick = wrapi(ai_pick + step, 0, AI_NAMES.size())
		"bond":
			var bond: BondData = Progression.get_bonds()[i]
			DevUnlocks.set_bond_rank(bond.id, wrapi(GameState.progression.rank(bond.id) + step, 0, bond.max_rank() + 1))
		"tree":
			var tree: TrainingData = Progression.get_training()[i]
			DevUnlocks.set_training(tree.id, wrapi(GameState.progression.training_steps(tree.id) + step, 0, tree.steps + 1))
		"all_bonds":
			DevUnlocks.set_all_progression(not GameState.progression.all_complete())
		"event_pick":
			event_pick = wrapi(event_pick + step, 0, maxi(Progression.get_events().size(), 1))
		"event_fire":
			var events: Array[ProgressionEventData] = Progression.get_events()
			if not events.is_empty():
				var event: ProgressionEventData = events[event_pick]
				var why: String = GameState.progression.why_not_event(event.id)
				var notes: PackedStringArray = DevUnlocks.trigger_event(event.id)
				_note.text = why if why != "" else ("; ".join(notes) if not notes.is_empty() else "No change.")
		"use_progression":
			use_progression = not use_progression
		"relationships":
			open_relationship_menu()
		"mind":
			mind_panel = not mind_panel
		"taser":
			DevUnlocks.set_taser_trained(not GameState.player.taser_trained)
		"weapon":
			weapon_pick[i] = wrapi(weapon_pick[i] + step, 0, get_weapon_options(i).size() + 1)
		"mastery":
			DevUnlocks.set_mastery_count(wrapi(DevUnlocks.mastery_count() + step, 0, GameStateNode.MASTERABLE.size() + 1))
		"hands":
			DevUnlocks.set_fathers_hands(not GameState.is_flag_set(GameStateNode.FATHERS_HANDS_FLAG))
		"grails":
			_note.text = "Added %d grail and personal weapons to the saved game's bag." % DevUnlocks.grant_all_grails()
		_:
			return
	_redraw()


func _toggle_contact(i: int) -> void:
	var contacts: Array[ContactData] = _contacts()
	if i >= contacts.size():
		return
	var id_: StringName = contacts[i].id
	if phonebook.has(id_):
		phonebook.erase(id_)
	elif phonebook.size() >= (_party_data[1].kit as AlexKitData).max_equipped:
		_note.text = "Six contacts at most: take one off first."
	else:
		phonebook.append(id_)


func _change_enemy(i: int, step: int) -> void:
	var total: int = 0
	for count: int in enemy_counts:
		total += count
	if enemy_counts.size() < ENEMIES.size():
		enemy_counts.resize(ENEMIES.size())
	var wanted: int = clampi(enemy_counts[i] + step, 0, MAX_EACH)
	if wanted > enemy_counts[i] and total >= MAX_ENEMIES:
		_note.text = "At most %d enemies." % MAX_ENEMIES
		return
	if step > 0 and enemy_counts[i] == MAX_EACH:
		wanted = 0
	enemy_counts[i] = wanted


func _sergio_styles() -> Array[StyleData]:
	var kit: SergioKitData = _party_data[0].kit as SergioKitData
	return kit.styles if kit != null else [] as Array[StyleData]


func _contacts() -> Array[ContactData]:
	var kit: AlexKitData = _party_data[1].kit as AlexKitData
	return kit.contacts if kit != null else [] as Array[ContactData]


func _yes(value: bool) -> String:
	return "yes" if value else "no"


func _redraw() -> void:
	_rows.clear()
	_keys.clear()
	for i: int in PARTY.size():
		var s: StatBlock = _party_data[i].base_stats
		_add("party", i, "[%s] %-6s HP %d SP %d STR %d VIT %d SPD %d TEC %d LCK %d" % ["x" if party_on[i] else " ",
				_party_data[i].display_name, s.max_health, s.max_stamina,
				s.attack, s.defense, s.speed, s.technique, s.luck])
	_add("level", 0, "Party level: %d" % level)
	_add("hp", 0, "Party starts at HP: %d%%" % hp_percent)
	_add("sp", 0, "Party starts at SP: %d%%" % sp_percent)
	_add("seed", 0, "Random seed: %d (up by one after each fight)" % fight_seed)
	var styles: Array[StyleData] = _sergio_styles()
	if not styles.is_empty():
		_add("style", 0, "  Sergio starts in: %s" % styles[sergio_style].display_name)
		_add("rank", 0, "  Sergio style rank: %d (all four)" % sergio_rank)
		_add("hoods", 0, "  Sergio neighborhoods done: %d/6" % neighborhoods)
	var contacts: Array[ContactData] = _contacts()
	for i: int in contacts.size():
		var c: ContactData = contacts[i]
		_add("contact", i, "  Alex [%s] %s (%s) %d Inf, cd %d" % ["x" if phonebook.has(c.id) else " ",
				c.ability.display_name, c.contact_name, c.influence_cost, c.cooldown])
	if not contacts.is_empty():
		_add("funeral", 0, "  Alex after the funeral: %s" % _yes(after_funeral))
		_add("relationship", 0, "  Alex relationship (Everybody Eats): %d%%" % relationship)
	_add("sneakers", 0, "  Darius wears premium sneakers: %s" % _yes(darius_sneakers))
	_add("reserve", 0, "  Tina reserve for Emergency Response: %d" % tina_reserve)
	for i: int in PARTY.size():
		var who: String = _party_data[i].display_name
		var loadouts: Array[LoadoutData] = get_loadout_options(i)
		_add("loadout", i, "  %s loadout: %s" % [who,
				loadouts[loadout_pick[i] - 1].display_name if loadout_pick[i] > 0 else "none"])
		var pieces: Array[EquipmentData] = get_piece_options(i)
		var piece: EquipmentData = pieces[piece_pick[i] - 1] if piece_pick[i] > 0 else null
		var weapons: Array[EquipmentData] = get_weapon_options(i)
		var weapon: EquipmentData = weapons[weapon_pick[i] - 1] if weapon_pick[i] > 0 else null
		var empty: String = "His Father’s Hands" if i == 0 and GameState.player.fathers_hands else "bare hands"
		_add("weapon", i, "  %s weapon: %s" % [who, empty if weapon == null else "%s (%s)" % [weapon.display_name,
				EquipmentData.family_name(weapon.family)]])
		var holsters: Array[EquipmentData] = get_holster_options(i)
		_add("holster", i, "  %s holster: %s" % [who, holsters[holster_pick[i] - 1].display_name
				if holster_pick[i] > 0 and holster_pick[i] <= holsters.size() else "empty"])
		_add("piece", i, "  %s extra piece: %s" % [who, "none" if piece == null else "%s (%s) %s" % [
				piece.display_name, EquipmentData.kind_name(piece.kind), piece.describe_passives()]])
	_add("watch", 0, "Ettore's Watch on: %s (Accessory 1)" % WATCH_WEARERS[watch_on])
	if DevUnlocks.allowed():
		var families := PackedStringArray()
		for family: EquipmentData.Family in GameState.player.masteries:
			families.append(EquipmentData.family_name(family))
		_add("mastery", 0, "Saved game: Sergio masteries %d/%d %s" % [DevUnlocks.mastery_count(),
				GameStateNode.MASTERABLE.size(), ", ".join(families)])
		_add("hands", 0, "Saved game: His Father's Hands unlocked: %s" % _yes(GameState.player.fathers_hands))
		_add("grails", 0, "Saved game: give every grail and personal weapon")
		_add("taser", 0, "Saved game: Sergio knows the Taser: %s" % _yes(GameState.player.taser_trained))
	_add("morale", 0, "First draw's morale coin: %s" % MORALE_NAMES[morale_pick])
	_add("ai", 0, "AI test encounter: %s" % AI_NAMES[ai_pick])
	_add("use_progression", 0, "Fights use the saved game's relationships: %s" % _yes(use_progression))
	if DevUnlocks.allowed():
		var p: Progression = GameState.progression
		for i: int in Progression.get_bonds().size():
			var bond: BondData = Progression.get_bonds()[i]
			_add("bond", i, "Saved game: %s rank %d/%d (%d pts)%s" % [bond.display_name, p.rank(bond.id),
					bond.max_rank(), p.points(bond.id), "  duo" if p.duo_unlocked(bond) else ""])
		for i: int in Progression.get_training().size():
			var tree: TrainingData = Progression.get_training()[i]
			_add("tree", i, "Saved game: %s training %d/%d" % [tree.neighborhood, p.training_steps(tree.id), tree.steps])
		_add("all_bonds", 0, "Saved game: every arc and tree complete: %s (Thicker Than Blood)" % _yes(p.all_complete()))
		var events: Array[ProgressionEventData] = Progression.get_events()
		if not events.is_empty():
			event_pick = clampi(event_pick, 0, events.size() - 1)
			var event: ProgressionEventData = events[event_pick]
			_add("event_pick", 0, "Progression event: %s (%s, happened %d)" % [event.id,
					"repeatable" if event.repeatable else "once", p.event_count(event.id)])
			_add("event_fire", 0, "  Fire that event")
		_add("relationships", 0, "Open the relationship menu")
	_add("mind", 0, "Enemy-mind inspector open (F6): %s" % _yes(mind_panel))
	_add("full", 0, "Meters start full (ultimates ready): %s" % _yes(meters_full))
	_add("test_skills", 0, "Shared-rule test skills too: %s" % _yes(test_skills))
	_add("terms", 0, "Terms possible (The Sit-Down): %s" % _yes(terms_possible))
	for i: int in ENEMIES.size():
		var s: StatBlock = _enemy_data[i].base_stats
		var weak: PackedStringArray = []
		for tag: StringName in _enemy_data[i].weaknesses:
			weak.append(String(tag))
		var count: int = enemy_counts[i] if i < enemy_counts.size() else 0
		_add("enemy", i, "%d x %-24s HP %d SPD %d%s%s" % [count, _enemy_data[i].display_name,
				s.max_health, s.speed, (" weak: " + ",".join(weak)) if not weak.is_empty() else "",
				" BOSS" if _enemy_data[i].is_boss else ""])
	_add("escape", 0, "Escape allowed: %s" % _yes(allow_escape))
	_add("start", 0, "START FIGHT (seed %d)" % fight_seed)
	_add("back", 0, "Back to title")
	_row = clampi(_row, 0, _rows.size() - 1)
	for child: Node in _list.get_children():
		child.free()
	var first: int = clampi(_row - VISIBLE_ROWS / 2, 0, maxi(_rows.size() - VISIBLE_ROWS, 0))
	for i: int in range(first, mini(first + VISIBLE_ROWS, _rows.size())):
		var label := Label.new()
		label.add_theme_font_size_override(&"font_size", 10)
		label.add_theme_color_override(&"font_color", Color(1, 0.88, 0.45) if i == _row else Color(0.85, 0.85, 0.9))
		label.text = ("> " if i == _row else "  ") + _rows[i]
		_list.add_child(label)


func _add(kind: String, index: int, text: String) -> void:
	_keys.append([kind, index])
	_rows.append(text)


func _build() -> void:
	var background := ColorRect.new()
	background.color = Color(0.08, 0.09, 0.12)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var title := Label.new()
	title.text = "DEV: COMBAT LAB  (party, kits, enemies, then Start. Left/right change values.)"
	title.add_theme_font_size_override(&"font_size", 11)
	title.add_theme_color_override(&"font_color", Color(1, 0.88, 0.45))
	title.position = Vector2(16, 6)
	add_child(title)
	_list = VBoxContainer.new()
	_list.position = Vector2(16, 24)
	_list.add_theme_constant_override(&"separation", -1)
	add_child(_list)
	_note = Label.new()
	_note.position = Vector2(16, 336)
	_note.add_theme_font_size_override(&"font_size", 10)
	_note.add_theme_color_override(&"font_color", Color(0.75, 0.9, 1))
	_note.text = "Kits from docs/COMBAT_DESIGN.md. Bag: slices, colas, Turbolixr, revives."
	add_child(_note)
