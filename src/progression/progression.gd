class_name Progression
extends RefCounted
## Relationship and character progression (docs/COMBAT_DESIGN.md, "What the
## player learns over dinner", "Relationships", the four kits; ADR 0017).
##
## Every number lives in story flags, so it persists with them and quests
## can test it like any other flag:
##   bond_points_<bond>   points in a pairwise arc
##   bond_rank_<bond>     its rank (kept in step with the points)
##   training_<tree>      lessons in one of Sergio's neighborhood trees
##   event_<id>           how many times a progression event happened
##   reward_<id>          an earned reward
## Story content advances things only through reusable events
## ([method trigger]) or [method add_points] / [method add_training]; it never
## edits kit data. When a fight starts, [method prepare_kit] turns the
## earned rewards into a per-fight copy of each kit.
##
## Reads and writes go through two callables (GameState's flags in play, a
## Dictionary in tests and tools), so combat code never names the autoload.

const BONDS_DIR: String = "res://data/progression/bonds/"
const TRAINING_DIR: String = "res://data/progression/training/"
const EVENTS_DIR: String = "res://data/progression/events/"
## The design's six pairs, in menu order.
const BOND_IDS: Array[StringName] = [&"sergio_alex", &"sergio_darius", &"sergio_tina", &"alex_darius", &"alex_tina", &"darius_tina"]
const TRAINING_IDS: Array[StringName] = [&"whitestone", &"flushing", &"jamaica", &"jackson_heights", &"astoria", &"lic"]
const CREW: Array[StringName] = [&"player", &"alex", &"darius", &"tina"]
## Points every present pair gets for winning a fight together.
const SHARED_FIGHT_POINTS: int = 2
## Contacts that answer from the start; the rest come through the network.
const STARTING_CONTACTS: Array[StringName] = [&"site_clearance", &"alternate_side_parking", &"on_the_house",
	&"sound_check", &"sunday_ride", &"a_friendly_conversation"]

signal advanced(notes: PackedStringArray)

var _get: Callable
var _set: Callable
## Receives an item reward (GameState: party.acquire). Optional.
var grant_item: Callable

static var _bonds: Array[BondData] = []
static var _training: Array[TrainingData] = []


func _init(getter: Callable, setter: Callable) -> void:
	_get = getter
	_set = setter


## A progression kept in [param store] (tests, tools, the lab's scratch runs).
static func in_memory(store: Dictionary = {}) -> Progression:
	return Progression.new(func(flag: StringName, default: Variant) -> Variant: return store.get(flag, default),
			func(flag: StringName, value: Variant) -> void:
				if value == null:
					store.erase(flag)
				else:
					store[flag] = value)


# ---- data ---------------------------------------------------------------------

static func get_bonds() -> Array[BondData]:
	if _bonds.is_empty():
		for id_: StringName in BOND_IDS:
			var bond: BondData = load(BONDS_DIR + String(id_) + ".tres") as BondData
			if bond != null:
				_bonds.append(bond)
	return _bonds


static func get_training() -> Array[TrainingData]:
	if _training.is_empty():
		for id_: StringName in TRAINING_IDS:
			var tree: TrainingData = load(TRAINING_DIR + String(id_) + ".tres") as TrainingData
			if tree != null:
				_training.append(tree)
	return _training


static func find_bond(id_: StringName) -> BondData:
	for bond: BondData in get_bonds():
		if bond.id == id_:
			return bond
	return null


static func bond_between(a: StringName, b: StringName) -> BondData:
	for bond: BondData in get_bonds():
		if bond.has_member(a) and bond.has_member(b) and a != b:
			return bond
	return null


static func find_training(id_: StringName) -> TrainingData:
	for tree: TrainingData in get_training():
		if tree.id == id_:
			return tree
	return null


static func find_event(id_: StringName) -> ProgressionEventData:
	var path: String = EVENTS_DIR + String(id_) + ".tres"
	return load(path) as ProgressionEventData if ResourceLoader.exists(path) else null


static func get_events() -> Array[ProgressionEventData]:
	var out: Array[ProgressionEventData] = []
	for file: String in DirAccess.get_files_at(EVENTS_DIR):
		# In an export the file is listed as .tres.remap.
		var name: String = file.trim_suffix(".remap")
		if name.ends_with(".tres"):
			out.append(load(EVENTS_DIR + name) as ProgressionEventData)
	return out


# ---- bonds ----------------------------------------------------------------------

func points(bond_id: StringName) -> int:
	return int(_get.call(StringName("bond_points_" + String(bond_id)), 0))


func rank(bond_id: StringName) -> int:
	var bond: BondData = find_bond(bond_id)
	return bond.rank_for(points(bond_id)) if bond != null else 0


func is_complete(bond_id: StringName) -> bool:
	var bond: BondData = find_bond(bond_id)
	return bond != null and rank(bond_id) >= bond.max_rank()


func all_complete() -> bool:
	return get_bonds().size() == BOND_IDS.size() and get_bonds().all(func(b: BondData) -> bool: return is_complete(b.id))


## Adds [param amount] points to [param bond_id]; earns any rewards the new
## rank reaches. Returns lines saying what changed.
func add_points(bond_id: StringName, amount: int) -> PackedStringArray:
	var bond: BondData = find_bond(bond_id)
	var notes := PackedStringArray()
	if bond == null or amount == 0:
		return notes
	var before: int = rank(bond_id)
	var total: int = clampi(points(bond_id) + amount, 0, bond.rank_points[bond.max_rank() - 1])
	_set.call(StringName("bond_points_" + String(bond_id)), total)
	var after: int = bond.rank_for(total)
	_set.call(StringName("bond_rank_" + String(bond_id)), after)
	if after > before:
		notes.append("%s: rank %d%s" % [bond.display_name, after, " (arc complete)" if after >= bond.max_rank() else ""])
	notes.append_array(_earn(bond.rewards, after))
	return notes


## Development: puts [param bond_id] exactly at [param new_rank]. Rewards
## above it are forgotten (items already received stay in the bag).
func set_rank(bond_id: StringName, new_rank: int) -> void:
	var bond: BondData = find_bond(bond_id)
	if bond == null:
		return
	new_rank = clampi(new_rank, 0, bond.max_rank())
	var total: int = 0 if new_rank == 0 else bond.rank_points[new_rank - 1]
	_set.call(StringName("bond_points_" + String(bond_id)), total)
	_set.call(StringName("bond_rank_" + String(bond_id)), new_rank)
	for reward: RewardData in bond.rewards:
		if reward.rank > new_rank and has_reward(reward):
			_set.call(reward.get_flag(), null)
	_earn(bond.rewards, new_rank)


func _earn(rewards: Array[RewardData], reached: int) -> PackedStringArray:
	var notes := PackedStringArray()
	for reward: RewardData in rewards:
		if reward.rank > reached or has_reward(reward):
			continue
		_set.call(reward.get_flag(), true)
		match reward.kind:
			&"flag":
				_set.call(reward.field, true)
			&"item":
				if reward.item != null and grant_item.is_valid():
					grant_item.call(reward.item)
		notes.append("Unlocked: %s" % reward.title)
	return notes


func has_reward(reward: RewardData) -> bool:
	return bool(_get.call(reward.get_flag(), false))


## Every earned reward from arcs and training.
func earned() -> Array[RewardData]:
	var out: Array[RewardData] = []
	for bond: BondData in get_bonds():
		for reward: RewardData in bond.rewards:
			if has_reward(reward):
				out.append(reward)
	for tree: TrainingData in get_training():
		for reward: RewardData in tree.rewards:
			if has_reward(reward):
				out.append(reward)
	return out


func duo_unlocked(bond: BondData) -> bool:
	for reward: RewardData in bond.rewards:
		if reward.kind == &"duo" and has_reward(reward):
			return true
	return false


# ---- training ---------------------------------------------------------------------

func training_steps(tree_id: StringName) -> int:
	return int(_get.call(StringName("training_" + String(tree_id)), 0))


func is_trained(tree_id: StringName) -> bool:
	var tree: TrainingData = find_training(tree_id)
	return tree != null and training_steps(tree_id) >= tree.steps


func add_training(tree_id: StringName, lessons: int) -> PackedStringArray:
	var tree: TrainingData = find_training(tree_id)
	var notes := PackedStringArray()
	if tree == null:
		return notes
	var was: bool = is_trained(tree_id)
	_set.call(StringName("training_" + String(tree_id)), clampi(training_steps(tree_id) + lessons, 0, tree.steps))
	if is_trained(tree_id) and not was:
		notes.append("%s tree complete (%s)" % [tree.neighborhood, tree.teacher])
		notes.append_array(_earn(tree.rewards, 0))
	elif not is_trained(tree_id) and was:
		for reward: RewardData in tree.rewards:
			_set.call(reward.get_flag(), null)
	return notes


## Development: sets [param tree_id]'s lessons outright.
func set_training(tree_id: StringName, lessons: int) -> void:
	add_training(tree_id, lessons - training_steps(tree_id))


## Completed neighborhood trees, in Made in Queens order: each tree counts
## only once those before it are done.
func neighborhoods_completed() -> int:
	var n: int = 0
	for tree: TrainingData in get_training():
		if not is_trained(tree.id):
			break
		n += 1
	return n


# ---- events --------------------------------------------------------------------------

func event_count(event_id: StringName) -> int:
	return int(_get.call(StringName("event_" + String(event_id)), 0))


## Why [param event_id] can't happen now, or "".
func why_not_event(event_id: StringName) -> String:
	var event: ProgressionEventData = find_event(event_id)
	if event == null:
		return "No such event."
	if not event.repeatable and event_count(event_id) > 0:
		return "Already happened."
	if event.requires_flag != &"" and not bool(_get.call(event.requires_flag, false)):
		return "Needs %s." % event.requires_flag
	return ""


## Fires a progression event (a meal, favor, side story or lesson): its
## points, lessons and flags. Returns what changed, or nothing if it can't
## happen now.
func trigger(event_id: StringName) -> PackedStringArray:
	var notes := PackedStringArray()
	if why_not_event(event_id) != "":
		return notes
	var event: ProgressionEventData = find_event(event_id)
	_set.call(StringName("event_" + String(event_id)), event_count(event_id) + 1)
	for bond_id: StringName in event.bond_points:
		notes.append_array(add_points(bond_id, event.bond_points[bond_id]))
	for tree_id: StringName in event.training:
		notes.append_array(add_training(tree_id, event.training[tree_id]))
	for flag: StringName in event.set_flags:
		_set.call(flag, true)
	for item: ItemData in event.reward_items:
		if grant_item.is_valid():
			grant_item.call(item)
			notes.append("Received: %s" % item.display_name)
	if not notes.is_empty():
		advanced.emit(notes)
	return notes


## A fight won together: every pair in [param members] (character ids)
## grows a little.
func on_shared_fight(members: Array[StringName]) -> PackedStringArray:
	var notes := PackedStringArray()
	for bond: BondData in get_bonds():
		if members.has(bond.first) and members.has(bond.second):
			notes.append_array(add_points(bond.id, SHARED_FIGHT_POINTS))
	return notes


# ---- what it does in a fight ---------------------------------------------------------

## Skills [param character] learned from the others (Sergio's teachers).
func learned_skills(character: StringName) -> Array[AbilityData]:
	var out: Array[AbilityData] = []
	for reward: RewardData in earned():
		if reward.kind == &"teach" and reward.character == character and reward.ability != null \
				and not out.has(reward.ability):
			out.append(reward.ability)
	return out


func unlocked_contacts() -> Array[StringName]:
	var out: Array[StringName] = STARTING_CONTACTS.duplicate()
	for reward: RewardData in earned():
		if reward.kind == &"contact" and not out.has(reward.contact_id):
			out.append(reward.contact_id)
	return out


func _sum(kind: StringName, character: StringName = &"", field: StringName = &"") -> int:
	var total: int = 0
	for reward: RewardData in earned():
		if reward.kind == kind and (character == &"" or reward.character == character) \
				and (field == &"" or reward.field == field):
			total += reward.amount
	return total


## Percent off at shops from Darius's wholesale connections.
func wholesale_discount() -> int:
	return clampi(_sum(&"wholesale_discount"), 0, 50)


## Equipment Darius's connections get onto the shelves.
func wholesale_items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for reward: RewardData in earned():
		if reward.kind == &"wholesale_item" and reward.item != null:
			out.append(reward.item)
	return out


## A per-fight copy of [param kit] with [param character]'s earned rewards:
## kit fields, style ranks, completed neighborhoods, Alex's network and call
## strength. The authored resource is never changed.
func prepare_kit(character: StringName, kit: KitData) -> KitData:
	if kit == null:
		return null
	var copy: KitData = kit.duplicate() as KitData
	for reward: RewardData in earned():
		if reward.character != character:
			continue
		match reward.kind:
			&"kit":
				if reward.field in copy:
					copy.set(reward.field, int(copy.get(reward.field)) + reward.amount)
			&"style_rank":
				if copy is SergioKitData:
					var ranks: Array[int] = (copy as SergioKitData).style_ranks.duplicate()
					if reward.index < ranks.size():
						ranks[reward.index] = mini(ranks[reward.index] + reward.amount, 3)
					(copy as SergioKitData).style_ranks = ranks
	if copy is SergioKitData:
		var sergio: SergioKitData = copy
		sergio.neighborhoods_completed = maxi(sergio.neighborhoods_completed, neighborhoods_completed())
	if copy is AlexKitData:
		_prepare_network(copy as AlexKitData)
	return copy


func _prepare_network(alex: AlexKitData) -> void:
	var open: Array[StringName] = unlocked_contacts()
	var boost: int = _sum(&"contact_power")
	var contacts: Array[ContactData] = []
	for contact: ContactData in alex.contacts:
		if not open.has(contact.id):
			continue
		if boost == 0:
			contacts.append(contact)
			continue
		var strong: ContactData = contact.duplicate() as ContactData
		var call: AbilityData = contact.ability.duplicate() as AbilityData
		call.power_percent = call.power_percent * (100 + boost) / 100
		call.heal_percent = call.heal_percent * (100 + boost) / 100
		strong.ability = call
		strong.eats_power = strong.eats_power * (100 + boost) / 100
		contacts.append(strong)
	alex.contacts = contacts
	var equipped: Array[StringName] = []
	for id_: StringName in alex.equipped:
		if open.has(id_):
			equipped.append(id_)
	alex.equipped = equipped


## Lines for the relationship menu: everything earned for [param character].
func describe_rewards(character: StringName) -> PackedStringArray:
	var lines := PackedStringArray()
	for reward: RewardData in earned():
		if reward.character == character:
			lines.append(reward.title)
	return lines
