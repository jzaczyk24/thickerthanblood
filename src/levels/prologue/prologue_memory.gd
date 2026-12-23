class_name PrologueMemory
extends RefCounted
## What the 1990 prologue leaves behind for the rest of the game: where the
## hand truck and the stereo ended up, the family's things Sergio saw or
## took, the boxing lesson and the street hockey game. Later content (the
## 2002 street hockey callback, Gloria's Ghost, the hall closet, Darius and
## the stereo, His Father's Hands) reads these instead of the prologue's
## internal pro_* flags, which can change with the staging.
##
## Each is a story flag ("mem_" + name), so it persists with the save and
## New Game clears it. Values are documented in docs/PROLOGUE.md.

## Where the hand truck is: "lou" (under the fridge), "bakery" (behind the
## counter overnight), "ettore_trunk" (Ettore and the baker lifted it into
## the trunk Sunday morning; it went to Malba with them).
const HAND_TRUCK: StringName = &"mem_hand_truck"
## The $50 secondhand stereo: "alex_room" once the loose wire is fixed and
## it's playing. Never sold (data/keepsakes/secondhand_stereo.tres).
const STEREO: StringName = &"mem_stereo"
## Which of Alex's tapes played last in 1990: the cue key.
const LAST_TAPE: StringName = &"mem_last_tape"
## Dad's blank tape: "taken" (in the bag to Malba) or "left" (on the desk).
const GOOD_TAPE: StringName = &"mem_good_tape"
## The grease-stained Gloria Pizza plate on the Morales counter (Gloria's
## Ghost, 2002): true once the kitchen was seen.
const GLORIA_PLATE: StringName = &"mem_gloria_plate"
## The JHS 914 gym shirt (MORALES on the tag) over a kitchen chair; the hall
## closet holds it in 2002.
const GYM_SHIRT: StringName = &"mem_gym_shirt"
## Mom's new shoes (she brought flats): true once looked at.
const MOMS_SHOES: StringName = &"mem_moms_shoes"
## How many tries the boxing lesson took (0: skipped).
const LESSON: StringName = &"mem_boxing_lesson_tries"
## The boys took a shift in the street hockey game and moved the goal for
## the car.
const STREET_HOCKEY: StringName = &"mem_street_hockey"
## Ettore's choice on the ride: "come_up" or "wait".
const RIDE: StringName = &"mem_ride"

const ALL: Array[StringName] = [HAND_TRUCK, STEREO, LAST_TAPE, GOOD_TAPE, GLORIA_PLATE, GYM_SHIRT,
	MOMS_SHOES, LESSON, STREET_HOCKEY, RIDE]


static func record(key: StringName, value: Variant = true) -> void:
	GameState.set_flag(key, value)


static func recall(key: StringName, default: Variant = null) -> Variant:
	return GameState.get_flag(key, default)


## Fills in everything the prologue's own flags already say. Called when the
## prologue ends; safe to call again.
static func capture() -> void:
	if GameState.is_flag_set(&"pro_turned_up"):
		record(STEREO, "alex_room")
	if str(GameState.get_flag(&"pro_tape", "")) != "":
		record(LAST_TAPE, str(GameState.get_flag(&"pro_tape")))
	record(GOOD_TAPE, "taken" if GameState.is_flag_set(&"pro_good_tape_taken") else "left")
	if GameState.is_flag_set(&"pro_shoes_seen"):
		record(MOMS_SHOES)
	if GameState.is_flag_set(&"pro_ride_come_up"):
		record(RIDE, "come_up")
	elif GameState.is_flag_set(&"pro_ride_wait"):
		record(RIDE, "wait")
	if not GameState.is_flag_set(LESSON):
		record(LESSON, 0)
