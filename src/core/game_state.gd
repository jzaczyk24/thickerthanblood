class_name GameStateNode
extends Node
## The game's mutable progress: money, story flags and where the player is.
## Registered as the [code]GameState[/code] autoload, the project's only one
## (ADR 0006). Content Resources never change at runtime; this does.
##
## Money is whole cents, so prices like $1.50 stay exact.

signal money_changed(cents: int)
signal flag_changed(flag: StringName, value: Variant)
signal location_changed(level_path: String, spawn: StringName)

## Placeholder player stats until James sets real ones.
const PLAYER_DATA: CharacterData = preload("res://data/characters/player.tres")
const GAME_OVER_SCENE: String = "res://src/ui/game_over.tscn"
const TITLE_SCENE: String = "res://src/ui/title_screen.tscn"
const CHARACTER_DIR: String = "res://data/characters/"
const COMBAT_SCENE: String = "res://src/combat/combat_scene.tscn"
## The 2002 walkaround: where the prologue's last door leads, and the
## developer shortcut's destination.
const FIRST_LEVEL: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
## Where New Game starts: the 1990 prologue, in the Morales kitchen.
const NEW_GAME_LEVEL: String = "res://src/levels/prologue/morales_house.tscn"

## Persistent weapon progress (ADR 0014): His Father's Hands, earned at the
## end of Sergio's personal story, and one mastery flag per melee family
## ("weapon_mastery_" + the family's lower-case enum name). Set by story
## content or by the developer unlocks (src/debug/dev_unlocks.gd).
const FATHERS_HANDS_FLAG: StringName = &"unlocked_his_fathers_hands"
const MASTERY_PREFIX: String = "weapon_mastery_"
## Sergio learned basic Taser use (Tina's relationship arc, ADR 0015).
const TASER_FLAG: StringName = &"learned_taser_basics"
## Families Sergio can learn.
const MASTERABLE: Array[EquipmentData.Family] = [EquipmentData.Family.UNARMED, EquipmentData.Family.FIST,
		EquipmentData.Family.ONE_HANDED_BLUNT, EquipmentData.Family.TWO_HANDED_BLUNT, EquipmentData.Family.BLADE,
		EquipmentData.Family.DEFENSIVE, EquipmentData.Family.IMPROVISED]

## Placeholder starting money for the vertical slice, in cents.
const STARTING_MONEY: int = 2000

var money: int = STARTING_MONEY:
	set(value):
		money = maxi(value, 0)
var player: CharacterState = _new_player()
## The party's shared bag ([member party]'s inventory).
var inventory: Inventory = Inventory.new()
## Sergio (party[0], [member player]) and whoever has joined, sharing
## [member inventory] and the wardrobe of looks.
var party: Party = _new_party(player, inventory)
## Who walks the neighborhoods and who leads (Party 01).
var travel: TravelingParty = TravelingParty.new(_can_travel)
var level_path: String = ""
var spawn: StringName = &""
## The fight in progress, between [method start_encounter] and
## [method finish_encounter]; null otherwise.
var encounter: EncounterData
## Where the player stood when the fight started, to come back to after a
## win. Only used when [member has_return_point] is true.
var return_position: Vector2 = Vector2.ZERO
var return_facing: Vector2 = Vector2.DOWN
var has_return_point: bool = false
## Set by a [StreetSeam] while one street carries on into the next map:
## where the player lands there ("position"), which way they were facing
## ("facing") and where their companion walks, from them ("companion").
## [Level] uses it once on arrival. Never saved.
var seam_crossing: Dictionary[StringName, Vector2] = {}
## Time played, in seconds: everything outside the title screen, except
## while the game is paused. Saved.
var playtime_seconds: float = 0.0
## Tallies from the last fight (items used, counters landed, turns), for
## challenge rules. Set by the combat scene before finish_encounter.
var last_battle: Dictionary = {}
## A dialogue file for the level to play on arrival after a first win
## ([member EncounterData.after_dialogue]); the level clears it.
var after_fight_dialogue: String = ""

## What the last fight paid, until [method take_results] hands it over. Null
## otherwise. Never saved.
var last_results: BattleResults

## The record being written while a fight's result is applied.
var _open_results: BattleResults
var _flags: Dictionary[StringName, Variant] = {}
## Relationship arcs and Sergio's training (ADR 0017), kept in the flags
## above. Story content advances it with progression events.
var progression: Progression


func _init() -> void:
	_watch_party()
	progression = Progression.new(get_flag, func(flag: StringName, value: Variant) -> void:
		if value == null:
			clear_flag(flag)
		else:
			set_flag(flag, value))
	progression.grant_item = func(item: ItemData) -> void: award_item(item)


func _process(delta: float) -> void:
	var scene: Node = get_tree().current_scene
	if scene != null and scene.scene_file_path != TITLE_SCENE:
		playtime_seconds += delta


## A loot source (a container, a truck box, a prize) already emptied.
## Recorded as the flag "looted_" + id, so it stays empty across area
## transitions, saves and reloads.
func is_looted(source_id: StringName) -> bool:
	return is_flag_set(StringName("looted_" + String(source_id)))


## Hands over [param items] (with [param counts], default one each) from
## [param source_id] exactly once: the flag is set before anything is
## given. Returns lines saying what was found, or nothing if it was already
## taken.
func award_loot(source_id: StringName, items: Array[ItemData], counts: Array[int] = []) -> PackedStringArray:
	var notes := PackedStringArray()
	if source_id == &"" or is_looted(source_id):
		return notes
	set_flag(StringName("looted_" + String(source_id)))
	for i: int in items.size():
		var count: int = counts[i] if i < counts.size() else 1
		for n: int in count:
			party.acquire(items[i])
		notes.append("Found %s%s." % [items[i].display_name, (" x%d" % count) if count > 1 else ""])
	return notes


## Fires a reusable progression event (a meal, favor, side story, lesson).
## Returns what changed.
func progression_event(event_id: StringName) -> PackedStringArray:
	return progression.trigger(event_id)


## Back to a new game: starting money, no flags, no location.
func reset() -> void:
	Challenges.pending = PackedStringArray()
	Challenges.requested = &""
	last_battle = {}
	last_results = null
	_open_results = null
	after_fight_dialogue = ""
	playtime_seconds = 0.0
	money = STARTING_MONEY
	player = _new_player()
	inventory.clear()
	party = _new_party(player, inventory)
	_watch_party()
	travel.reset()
	_flags.clear()
	level_path = ""
	spawn = &""
	encounter = null
	has_return_point = false
	seam_crossing = {}
	money_changed.emit(money)


func add_money(cents: int) -> void:
	assert(cents >= 0, "use spend_money to take money away")
	money += cents
	if _open_results != null:
		_open_results.money += cents
	money_changed.emit(money)


func can_afford(cents: int) -> bool:
	return cents <= money


## Takes [param cents] if the player has enough. Returns false and changes
## nothing otherwise.
func spend_money(cents: int) -> bool:
	assert(cents >= 0, "price can't be negative")
	if not can_afford(cents):
		return false
	money -= cents
	money_changed.emit(money)
	return true


## A flag's value, or [param default] if it was never set.
func get_flag(flag: StringName, default: Variant = false) -> Variant:
	return _flags.get(flag, default)


## True if the flag is set to anything other than false, 0 or null.
func is_flag_set(flag: StringName) -> bool:
	var value: Variant = _flags.get(flag, false)
	match typeof(value):
		TYPE_NIL:
			return false
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT:
			# bool() has no constructor for strings, so they're handled below.
			return value != 0 if typeof(value) != TYPE_BOOL else value
		_:
			return true


func set_flag(flag: StringName, value: Variant = true) -> void:
	if _flags.has(flag) and _flags[flag] == value:
		return
	_flags[flag] = value
	_after_flag(flag)
	flag_changed.emit(flag, value)


func clear_flag(flag: StringName) -> void:
	if _flags.erase(flag):
		_after_flag(flag)
		flag_changed.emit(flag, null)


## The flag that says [param family] is mastered.
static func mastery_flag(family: EquipmentData.Family) -> StringName:
	return StringName(MASTERY_PREFIX + String(EquipmentData.Family.keys()[family]).to_lower())


## Copies the weapon progress flags onto Sergio: masteries and His Father's
## Hands. Runs whenever one of those flags changes.
func apply_weapon_progress() -> void:
	var learned: Array[EquipmentData.Family] = []
	for family: EquipmentData.Family in MASTERABLE:
		if is_flag_set(mastery_flag(family)):
			learned.append(family)
	player.masteries = learned
	player.fathers_hands = is_flag_set(FATHERS_HANDS_FLAG)
	player.taser_trained = is_flag_set(TASER_FLAG)


func _after_flag(flag: StringName) -> void:
	if flag == FATHERS_HANDS_FLAG or flag == TASER_FLAG or String(flag).begins_with(MASTERY_PREFIX):
		apply_weapon_progress()


## Grail and personal weapons record that they were found
## ([method EquipmentData.get_acquired_flag]), however they arrive: a quest
## reward, a shop, a developer unlock.
func _watch_party() -> void:
	party.acquired.connect(_on_acquired)


func _on_acquired(item: EquipmentData) -> void:
	if item.tracks_acquisition:
		set_flag(item.get_acquired_flag())
	# Completion collectibles (The Gentleman's .45): credit for having it,
	# no need to equip or fire it.
	if item.tags.has(&"completion"):
		set_flag(StringName("completion_" + String(item.id)))


## Every flag that is set, for saving and debugging. A copy.
func get_flags() -> Dictionary[StringName, Variant]:
	return _flags.duplicate()


## Records where the player is: a level scene and a named spawn point in it.
func set_location(new_level_path: String, new_spawn: StringName) -> void:
	level_path = new_level_path
	spawn = new_spawn
	location_changed.emit(level_path, spawn)


## Brings [param id] (a file in data/characters/) into the party for good, at
## full health and stamina and no lower than the level they join at
## ([member GrowthData.join_level]), or finds them, unchanged, if they're
## already in it. Null if there is no such character.
func join_party(id: StringName) -> CharacterState:
	var member: CharacterState = party.get_member(id)
	if member != null:
		return member
	var path: String = CHARACTER_DIR + String(id) + ".tres"
	var character: CharacterData = load(path) as CharacterData if ResourceLoader.exists(path) else null
	if character == null:
		return null
	member = CharacterState.new(character)
	if character.growth != null:
		member.gain_xp(member.curve.get_xp_for(character.growth.join_level))
	party.add_member(member)
	return member


## Joined, and not away for the story.
func _can_travel(id: StringName) -> bool:
	return party.get_member(id) != null and not is_flag_set(StringName(TravelingParty.ABSENT_PREFIX + String(id)))


## What the brothers have on in 2002 (member id -> pieces under
## [constant OUTFIT_DIR]). No stats: starting clothes, not starting power.
const STARTING_OUTFITS: Dictionary[StringName, Array] = {
	&"player": ["sergio_teal_hoodie", "sergio_cargos", "sergio_white_sneakers"],
	&"alex": ["alex_black_jacket", "alex_black_trousers", "alex_black_shoes"],
}
const OUTFIT_DIR: String = "res://data/equipment/starting/"
## Set per member once dressed, so it happens once: "outfit_given_<id>".
const OUTFIT_FLAG_PREFIX: String = "outfit_given_"


## Puts each brother's own clothes on him, once: only into empty slots, so a
## save from before this keeps whatever the player chose to wear, and nothing
## is handed out twice.
func ensure_starting_outfits() -> void:
	for id: StringName in STARTING_OUTFITS:
		var member: CharacterState = party.get_member(id)
		var flag := StringName(OUTFIT_FLAG_PREFIX + String(id))
		if member == null or is_flag_set(flag):
			continue
		for file: String in STARTING_OUTFITS[id]:
			var piece: EquipmentData = load(OUTFIT_DIR + file + ".tres") as EquipmentData
			if piece == null or party.owns(piece) or member.get_equipped(member.default_slot(piece)) != null:
				continue
			party.acquire(piece)
			party.equip(member, piece)
		set_flag(flag)


## Who fights beside Sergio in [param fight] ([member EncounterData.allies]),
## as the party's own live states. Nobody in a solo fight.
func get_encounter_allies(fight: EncounterData) -> Array[CharacterState]:
	var allies: Array[CharacterState] = []
	if fight == null or fight.solo:
		return allies
	# A development session may choose who fights ([DevBuild]).
	var ids: Array[StringName] = fight.allies if DevBuild.party_override.is_empty() else DevBuild.party_override
	for id: StringName in ids:
		var member: CharacterState = join_party(id)
		if member != null and member != player and not allies.has(member):
			allies.append(member)
	return allies


## Everyone on the party's side in [param fight]: Sergio, then
## [method get_encounter_allies].
func get_encounter_fighters(fight: EncounterData) -> Array[CharacterState]:
	var fighters: Array[CharacterState] = [player]
	fighters.append_array(get_encounter_allies(fight))
	return fighters


## Gives each of [param members] [param amount] XP in full: nobody splits
## it, and nobody who wasn't there gets any.
func award_xp(members: Array[CharacterState], amount: int) -> void:
	for member: CharacterState in members:
		member.gain_xp(amount)


## Puts [param count] of [param item] in the bag. False, and nothing given,
## for a unique piece the party already has.
func award_item(item: ItemData, count: int = 1) -> bool:
	if not party.acquire(item, count):
		return false
	if _open_results != null:
		_open_results.add_item(item, count)
	return true


## Adds progression [param notes] to the record of the fight being paid, if
## any. Items are recorded as items, so their lines are left out.
func record_unlocks(notes: PackedStringArray) -> void:
	if _open_results == null:
		return
	for note: String in notes:
		if not note.begins_with("Received"):
			_open_results.unlocks.append(note)


## The last fight's record, once: null afterwards, and after a new game, a
## load or the start of another fight.
func take_results() -> BattleResults:
	var results: BattleResults = last_results
	last_results = null
	return results


func _close_results() -> void:
	if _open_results != null:
		_open_results.close()
		last_results = _open_results
		_open_results = null


## Remembers the fight and where the player is standing in the current
## level. The caller then changes to the combat scene.
func start_encounter(fight: EncounterData, at: Vector2, facing: Vector2) -> void:
	encounter = fight
	last_results = null
	return_position = at
	return_facing = facing
	has_return_point = true


## Applies the result of the fight in progress: on the first win, the
## rewards and the won flag. Returns the scene to go to next: back to the
## level after a win, the game over screen after a loss. Everything paid
## here goes into [member last_results]; called again with no fight in
## progress, it pays and records nothing.
func finish_encounter(won: bool) -> String:
	var fight: EncounterData = encounter
	encounter = null
	var fighters: Array[CharacterState] = get_encounter_fighters(fight)
	if fight != null:
		for fighter: CharacterState in fighters:
			fighter.scent = null
		var result: BattleResults.Outcome = BattleResults.Outcome.DEFEAT
		if won:
			result = BattleResults.Outcome.NEGOTIATED if bool(last_battle.get("peaceful", false)) \
					else BattleResults.Outcome.VICTORY
		_open_results = BattleResults.new(fight, result, fighters)
		# Optional challenges keep their own record (wins, rematches, rewards).
		var challenge: ChallengeData = Challenges.for_encounter(fight)
		var open: bool = not Challenges.is_done(challenge.id) if challenge != null \
				else not is_flag_set(fight.get_won_flag())
		Challenges.on_encounter_finished(fight, won, last_battle)
		_open_results.first_win = won and open and (challenge == null or Challenges.is_done(challenge.id))
	last_battle = {}
	if not won and fight != null and fight.friendly:
		# A bout, not the street: back on your feet where it started.
		_back_on_their_feet(fighters)
		_close_results()
		return level_path
	if not won:
		_close_results()
		has_return_point = false
		return GAME_OVER_SCENE
	if fight != null and not is_flag_set(fight.get_won_flag()):
		# Before anyone gets up, so whoever fell still walks away with 1 HP.
		award_xp(fighters, fight.xp_reward)
		if fight.reward_money > 0:
			add_money(fight.reward_money)
		for item: ItemData in fight.reward_items:
			award_item(item)
		# Enemy drops: once per encounter, inside the won-flag guard.
		for foe: CharacterData in fight.enemies:
			for item: ItemData in foe.drops:
				award_item(item)
		set_flag(fight.get_won_flag())
		after_fight_dialogue = fight.after_dialogue
	_back_on_their_feet(fighters)
	# Shared fights build the bonds of everyone who fought.
	var ids: Array[StringName] = []
	for member: CharacterState in fighters:
		ids.append(member.data.id)
	record_unlocks(progression.on_shared_fight(ids))
	_close_results()
	return level_path


## Ends the fight in progress without a result (the party got away): no
## reward, no won flag. Returns the scene to go back to.
func leave_encounter() -> String:
	var fighters: Array[CharacterState] = get_encounter_fighters(encounter)
	if encounter != null:
		for fighter: CharacterState in fighters:
			fighter.scent = null
		_open_results = BattleResults.new(encounter, BattleResults.Outcome.ESCAPED, fighters)
		_close_results()
	_back_on_their_feet(fighters)
	encounter = null
	return level_path


## Whoever went down while the others finished it walks away with 1 HP:
## nobody follows on the map, or starts the next fight, knocked out.
static func _back_on_their_feet(fighters: Array[CharacterState]) -> void:
	for member: CharacterState in fighters:
		if member.is_defeated():
			member.revive(1)


static func _new_party(lead: CharacterState, bag: Inventory) -> Party:
	var group := Party.new(bag)
	group.add_member(lead)
	return group


static func _new_player() -> CharacterState:
	# A new game starts at full HP (James, playtest 02).
	return CharacterState.new(PLAYER_DATA)
