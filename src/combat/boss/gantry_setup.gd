class_name GantrySetup
extends RefCounted
## Builds a Gantry Plaza fight from a [GantryPreset] (ADR 0021): the party's
## states dressed from their loadouts, the bag, the relationships and a
## Volkov whose kit starts in the preset's movement. The Gantry lab, the
## tests and the balance sims all use it, so a preset plays the same way
## everywhere. Authored resources are never changed (copies only).

const VOLKOV: String = "res://data/bosses/volkov/volkov.tres"
const ENCOUNTER: String = "res://data/encounters/gantry/volkov.tres"
const PRESETS: String = "res://data/gantry/presets/"
const WATCH: String = "res://data/equipment/heirlooms/ettores_watch.tres"
const CHARACTERS: Dictionary[StringName, String] = {
	&"player": "res://data/characters/player.tres", &"alex": "res://data/characters/alex.tres",
	&"darius": "res://data/characters/darius.tres", &"tina": "res://data/characters/tina.tres",
}
## Preset ids in the order the lab lists them.
const ORDER: Array[StringName] = [&"main_story", &"main_story_watch", &"all_bonds", &"underleveled",
	&"phase_ii", &"phase_iii", &"tina_alone_iii", &"endgame"]

var preset: GantryPreset
var party: Party
var members: Array[CharacterState] = []
var bag: Inventory
var progression: Progression
var volkov: CharacterData


static func load_preset(id_: StringName) -> GantryPreset:
	return load(PRESETS + String(id_) + ".tres") as GantryPreset


static func get_presets() -> Array[GantryPreset]:
	var out: Array[GantryPreset] = []
	for id_: StringName in ORDER:
		var found: GantryPreset = load_preset(id_)
		if found != null:
			out.append(found)
	return out


## Everything the fight needs from [param from], starting in movement
## [param phase] (-1: the preset's) with that bar's HP percent
## ([param health], -1: the preset's).
static func build(from: GantryPreset, phase: int = -1, health: int = -1) -> GantrySetup:
	var setup := GantrySetup.new()
	setup.preset = from
	setup.bag = Inventory.new()
	for path: String in from.bag:
		setup.bag.add(load(path), from.bag[path])
	setup.party = Party.new(setup.bag)
	for id_: StringName in from.members:
		var state := CharacterState.new(_character(from, id_))
		if id_ == &"player":
			state.fathers_hands = from.fathers_hands
		setup.party.add_member(state)
		var loadout: LoadoutData = from.loadouts.get(id_) as LoadoutData
		if loadout != null:
			setup.party.apply_loadout(state, loadout)
		for piece: Variant in from.extras.get(id_, []):
			var item: EquipmentData = piece as EquipmentData
			if item != null:
				if not setup.party.owns(item) or (not item.unique and not setup.bag.has(item)):
					setup.party.acquire(item)
				setup.party.equip(state, item)
		setup.members.append(state)
	if from.watch_wearer != &"":
		var wearer: CharacterState = setup.party.get_member(from.watch_wearer)
		var watch: EquipmentData = load(WATCH)
		if wearer != null:
			if not setup.party.owns(watch):
				setup.party.acquire(watch)
			setup.party.equip(wearer, watch, EquipmentData.Slot.ACCESSORY_1)
	var rules: FirearmRules = FirearmRules.get_rules()
	for state: CharacterState in setup.members:
		state.heal(state.get_max_health())
		state.restore_stamina(state.get_max_stamina())
		state.loaded_rounds = rules.capacity
		state.taser_cartridges = rules.taser_capacity
	if from.all_bonds:
		setup.progression = Progression.in_memory()
		for bond: BondData in Progression.get_bonds():
			setup.progression.set_rank(bond.id, bond.max_rank())
	setup.volkov = volkov_for(phase if phase >= 0 else from.start_phase,
			health if health > 0 else from.start_health_percent)
	return setup


## Volkov with his kit set to start in [param phase] at [param health]%.
static func volkov_for(phase: int = 0, health: int = 100) -> CharacterData:
	var base: CharacterData = load(VOLKOV)
	var copy: CharacterData = base.duplicate() as CharacterData
	var kit: BossKitData = (base.kit as BossKitData).duplicate() as BossKitData
	kit.start_phase = clampi(phase, 0, kit.phases.size() - 1)
	kit.start_health_percent = clampi(health, 1, 100)
	copy.kit = kit
	return copy


static func _character(from: GantryPreset, id_: StringName) -> CharacterData:
	var data: CharacterData = (load(CHARACTERS[id_]) as CharacterData).duplicate() as CharacterData
	if from.stat_percent != 100:
		var stats: StatBlock = data.base_stats.duplicate() as StatBlock
		for field: StringName in [&"max_health", &"max_stamina", &"attack", &"defense", &"speed", &"technique", &"luck"]:
			stats.set(field, maxi(int(stats.get(field)) * from.stat_percent / 100, 1))
		data.base_stats = stats
	if data.kit is SergioKitData:
		var kit: SergioKitData = (data.kit as SergioKitData).duplicate() as SergioKitData
		var ranks: Array[int] = []
		for i: int in kit.styles.size():
			ranks.append(from.sergio_rank)
		kit.style_ranks = ranks
		kit.neighborhoods_completed = from.neighborhoods
		data.kit = kit
	return data


## A battle for the tests and sims (no scene), seeded with the preset's
## seed unless [param seed] is given.
func make_battle(seed: int = -1) -> Battle:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed if seed >= 0 else preset.seed
	var allies: Array[CharacterState] = []
	allies.assign(members.slice(1))
	var fight := Battle.new(members[0], [CharacterState.new(volkov)] as Array[CharacterState], bag, rng, allies)
	fight.can_escape = false
	fight.terms_possible = false
	fight.progression = progression
	return fight
