extends TestCase
## Party state the other tests don't pin down (test_field_menu, test_leveling,
## test_equipment_system and test_results_screen cover the menus, growth, gear
## rules and the victory screen): a full party's condition through a save, and
## joining twice. Nobody can leave or be benched: there is no such command.

const JACKET: EquipmentData = preload("res://data/equipment/leather_jacket.tres")
const EVERYONE: Array[StringName] = [&"player", &"alex", &"darius", &"tina"]

var _old_path: String


func before_each() -> void:
	GameState.reset()
	_old_path = SaveGame.path
	SaveGame.path = "user://test_party_audit.json"
	SaveGame.delete()


func after_each() -> void:
	SaveGame.delete()
	SaveGame.path = _old_path
	GameState.reset()


## [level, XP, HP, SP, what is worn] for every member, by id.
func _condition() -> Dictionary:
	var out: Dictionary = {}
	for m: CharacterState in GameState.party.members:
		var worn := PackedStringArray()
		for piece: EquipmentData in m.get_worn():
			worn.append(String(piece.id))
		out[String(m.data.id)] = [m.get_level(), m.xp, m.health, m.stamina, Array(worn)]
	return out


func test_joining_twice_adds_nobody_and_resets_nothing() -> void:
	var alex: CharacterState = GameState.join_party(&"alex")
	alex.gain_xp(500)
	alex.take_damage(7)
	var before: Dictionary = _condition()
	assert_true(GameState.join_party(&"alex") == alex, "the same Alex")
	assert_eq(GameState.party.members.size(), 2)
	assert_eq(_condition(), before)
	assert_eq(alex.data.display_name, "Alex")


func test_a_full_party_keeps_each_members_condition_through_a_save() -> void:
	GameState.set_location("res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn", &"arrival")
	for id: StringName in EVERYONE:
		GameState.join_party(id)
	GameState.ensure_starting_outfits()
	GameState.party.acquire(JACKET)
	assert_true(GameState.party.equip(GameState.party.get_member(&"darius"), JACKET))
	var amount: int = 0
	for m: CharacterState in GameState.party.members:
		amount += 130
		m.gain_xp(amount)
		m.take_damage(amount / 20)
		m.spend_stamina(amount / 130)
	# Someone down, someone with nothing left to spend.
	var tina: CharacterState = GameState.party.get_member(&"tina")
	tina.take_damage(tina.health)
	var alex: CharacterState = GameState.party.get_member(&"alex")
	alex.spend_stamina(alex.stamina)
	var before: Dictionary = _condition()
	assert_true(SaveGame.write(SaveGame.snapshot(GameState, Vector2.ZERO, Vector2.DOWN)), "saved")
	GameState.reset()
	assert_true(SaveGame.restore(GameState, SaveGame.read()), "loaded")
	var ids: Array[StringName] = []
	for m: CharacterState in GameState.party.members:
		ids.append(m.data.id)
	assert_eq(ids, EVERYONE, "same order")
	assert_eq(_condition(), before)
