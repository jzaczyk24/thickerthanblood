class_name CallShot
extends Resource
## One contact's staged call: numbered frames, each a complete draw list
## placed on named anchors (docs/BACKUP_PLAYBACK.md). Presentation only: it
## knows nothing about damage, Influence or cooldowns.
##
## Finished shots live in [constant DATA], written by
## [code]tools/build_call_shots.gd[/code] from the art manifest. A contact
## without one gets [method placeholder], so all ten play the same way.
##
## A frame: {"ms": int, "ops": [{"key", "anchor", "offset"}], "event":
## StringName, "target_offset": Vector2}. Events: &"connected" ends the phone
## request, &"impact" shows the result, &"clear" is the empty last frame.

const DATA: String = "res://data/kits/calls/"
const CONNECTED: StringName = &"connected"
const IMPACT: StringName = &"impact"
const CLEAR: StringName = &"clear"

@export var id: StringName = &""
@export var frames: Array[Dictionary] = []
## Frame indices for a repeat of a call already seen this fight.
@export var short: PackedInt32Array = []
## Layer key -> the pixel of its image that sits on anchor + offset.
@export var pivots: Dictionary[StringName, Vector2] = {}


## The shot for contact [param contact_id], whose call is [param ability]:
## the finished one if it exists and is sound, else a placeholder.
static func for_contact(contact_id: StringName, ability: AbilityData) -> CallShot:
	var path: String = DATA + contact_id + ".tres"
	if ResourceLoader.exists(path):
		var shot: CallShot = load(path) as CallShot
		if shot != null and shot.is_sound():
			return shot
		push_warning("CallShot: %s can't be played, using the placeholder" % path)
	return placeholder(contact_id, ability)


## True if the frames hold one phone request, one impact after it, and an
## empty last frame, in the full and the short version.
func is_sound() -> bool:
	for quick: bool in [false, true]:
		var list: Array[Dictionary] = get_frames(quick)
		if list.is_empty() or list[-1]["event"] != CLEAR or not (list[-1]["ops"] as Array).is_empty():
			return false
		if list.filter(func(f: Dictionary) -> bool: return f["event"] == IMPACT).size() != 1:
			return false
	return _connected_at() >= 0 and _connected_at() < _index_of(IMPACT)


## Every frame, or only the short ones.
func get_frames(quick: bool) -> Array[Dictionary]:
	return _slice(quick, 0, frames.size())


## The phone request: up to and including &"connected".
func get_request(quick: bool) -> Array[Dictionary]:
	return _slice(quick, 0, _connected_at() + 1)


## Arrival, impact and exit: everything after &"connected".
func get_arrival(quick: bool) -> Array[Dictionary]:
	return _slice(quick, _connected_at() + 1, frames.size())


func _slice(quick: bool, from: int, to: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(from, to):
		if not quick or short.is_empty() or short.has(i):
			out.append(frames[i])
	return out


## A stand-in made of the shared phone, ring, dust and recovery art, picked
## by what [param ability] does. Nobody arrives in it.
static func placeholder(contact_id: StringName, ability: AbilityData) -> CallShot:
	var shot := CallShot.new()
	shot.id = contact_id
	for i: int in 3:
		shot.pivots[StringName("ring%d" % i)] = Vector2(48, 16)
	shot._add(90, [_op(&"phone0", &"alex")])
	shot._add(80, [_op(&"phone1", &"alex")])
	for i: int in 3:
		shot._add(100, [_op(&"phone2", &"alex"), _op(StringName("ring%d" % i), &"alex", Vector2(-15, -55))],
				CONNECTED if i == 2 else &"")
	shot._add(240, [_op(&"phone2", &"alex")])
	var impact: int = shot.frames.size()
	var hits: bool = ability != null and ability.power_percent > 0
	var beats: int = clampi(ability.hits, 1, 6) if hits else 3
	for i: int in maxi(beats, 2):
		var ops: Array[Dictionary] = [_op(&"phone2", &"alex")]
		if hits:
			ops.append(_op(&"debris", &"foes", Vector2(8 * (i % 2) - 4, 6 - 14 * (i % 2))))
		elif ability != null and (ability.heal_percent > 0 or ability.restore_stamina > 0):
			ops.append(_op(StringName("heal%d" % i), &"allies"))
		else:
			var on_foes: bool = ability == null \
					or ability.target in [AbilityData.Target.ENEMY, AbilityData.Target.ALL_ENEMIES]
			ops.append(_op(StringName("ring%d" % i), &"foes" if on_foes else &"allies", Vector2(-10, -36)))
		shot._add(100, ops, IMPACT if i == 0 else &"")
	shot._add(80, [_op(&"phone1", &"alex")])
	shot._add(80, [_op(&"phone0", &"alex")])
	shot._add(110, [], CLEAR)
	shot.short = [1, 4, impact, impact + 1, shot.frames.size() - 1]
	return shot


static func _op(key: StringName, anchor: StringName, offset: Vector2 = Vector2.ZERO) -> Dictionary:
	return {"key": key, "anchor": anchor, "offset": offset}


func _add(ms: int, ops: Array[Dictionary], event: StringName = &"") -> void:
	frames.append({"ms": ms, "ops": ops, "event": event, "target_offset": Vector2.ZERO})


func _connected_at() -> int:
	return _index_of(CONNECTED)


func _index_of(event: StringName) -> int:
	for i: int in frames.size():
		if frames[i]["event"] == event:
			return i
	return -1
