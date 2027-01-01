class_name MusicManifest
extends RefCounted
## The soundtrack's cue list, read from the authoritative manifest
## [code]assets/music/v3/cues.json[/code] (James's V3 soundtrack). Paths in the manifest are relative to
## its folder. Entries that are malformed or point at a missing render are
## left out and reported in [method get_errors]; the rest still load.
##
## A cue can be looked up by its key ([code]&"on_sight"[/code]), its number
## ([code]8[/code]) or its exact title.

const DEFAULT_PATH: String = "res://assets/music/v3/cues.json"
## Supplementary manifests keep cue IDs stable across music revisions.
const AUDITION_PATH: String = "res://assets/music/pt06/cues.json"
const PT09_PATH: String = "res://assets/music/pt09/cues.json"
const MARLOWES_PATH: String = "res://assets/music/marlowes/cues.json"
## Imported Goods and Market Price. [code]reserved.json[/code] beside it holds
## White Label, which stays unloaded until Hot Off the Burner and the car stereo exist.
const LAMB_CHOP_PATH: String = "res://assets/music/lamb_chop/cues.json"
## Title themes added after V3. Cue 17 stays in the V3 manifest.
const TITLE_PATH: String = "res://assets/music/title/cues.json"
const REQUIRED: PackedStringArray = ["id", "title", "bpm", "bars", "loop", "frames", "rate", "ogg"]

var source_path: String = ""

var _cues: Array[MusicCue] = []
var _by_key: Dictionary[StringName, MusicCue] = {}
var _by_id: Dictionary[int, MusicCue] = {}
var _errors: PackedStringArray = []


## Reads [param path]. Always returns a manifest; check [method get_errors].
static func load_from(path: String = DEFAULT_PATH) -> MusicManifest:
	var manifest := MusicManifest.new()
	manifest.source_path = path
	if not FileAccess.file_exists(path):
		manifest._errors.append("%s: file not found" % path)
		return manifest
	manifest.parse(FileAccess.get_file_as_string(path), path.get_base_dir())
	return manifest


## Adds the cues listed at [param path] to these.
func include(path: String) -> void:
	if not FileAccess.file_exists(path):
		_errors.append("%s: file not found" % path)
		return
	parse(FileAccess.get_file_as_string(path), path.get_base_dir())


## Parses manifest JSON text. Paths are resolved against [param base_dir].
func parse(text: String, base_dir: String) -> void:
	var json := JSON.new()
	if json.parse(text) != OK:
		_errors.append("%s: invalid JSON at line %d: %s" % [source_path, json.get_error_line(), json.get_error_message()])
		return
	if not json.data is Array:
		_errors.append("%s: expected a list of cues" % source_path)
		return
	var entries: Array = json.data
	for i: int in entries.size():
		_add_entry(entries[i], i, base_dir)
	_cues.sort_custom(func(a: MusicCue, b: MusicCue) -> bool: return a.id < b.id)


func get_errors() -> PackedStringArray:
	return _errors


func is_valid() -> bool:
	return _errors.is_empty() and not _cues.is_empty()


## Every cue, by number.
func get_cues() -> Array[MusicCue]:
	return _cues.duplicate()


func size() -> int:
	return _cues.size()


## The cue for a key, number or title; null if there's none.
func get_cue(ref: Variant) -> MusicCue:
	if ref is MusicCue:
		return ref as MusicCue
	if ref is int:
		return _by_id.get(ref as int, null)
	if ref is String or ref is StringName:
		var text: String = str(ref)
		if text.is_empty():
			return null
		if _by_key.has(StringName(text)):
			return _by_key[StringName(text)]
		if text.is_valid_int():
			return _by_id.get(text.to_int(), null)
		for cue: MusicCue in _cues:
			if cue.title == text:
				return cue
	return null


func has_cue(ref: Variant) -> bool:
	return get_cue(ref) != null


## The movements of [param suite_name], in order.
func get_suite(suite_name: String) -> Array[MusicCue]:
	var movements: Array[MusicCue] = []
	for cue: MusicCue in _cues:
		if cue.suite == suite_name:
			movements.append(cue)
	return movements


## The movement after [param cue] in its suite, or null (last, or no suite).
func get_next_movement(cue: MusicCue) -> MusicCue:
	if cue == null or not cue.is_in_suite():
		return null
	var movements: Array[MusicCue] = get_suite(cue.suite)
	var index: int = movements.find(cue)
	return movements[index + 1] if index != -1 and index + 1 < movements.size() else null


## The slowest tempo in a cue's suite; phrase lengths are counted at it, so
## a double-time movement gets twice as many bars per phrase.
func get_suite_base_bpm(suite_name: String) -> float:
	var base: float = 0.0
	for cue: MusicCue in get_suite(suite_name):
		if base == 0.0 or cue.bpm < base:
			base = cue.bpm
	return base


func _add_entry(entry: Variant, index: int, base_dir: String) -> void:
	if not entry is Dictionary:
		_errors.append("cue %d: not an object" % index)
		return
	var data: Dictionary = entry
	for field: String in REQUIRED:
		if not data.has(field):
			_errors.append("cue %d: missing \"%s\"" % [index, field])
			return
	var cue := MusicCue.new()
	cue.id = int(data["id"])
	cue.title = str(data["title"])
	cue.scene = str(data.get("scene", ""))
	cue.bpm = float(data["bpm"])
	cue.bars = int(data["bars"])
	cue.loop = bool(data["loop"])
	cue.beats_per_bar = int(data.get("beats_per_bar", MusicCue.DEFAULT_BEATS_PER_BAR))
	cue.frames = int(data["frames"])
	cue.rate = int(data["rate"])
	cue.path = base_dir.path_join(str(data["ogg"]))
	cue.suite = str(data.get("suite", ""))
	cue.movement = str(data.get("movement", ""))
	cue.movement_title = str(data.get("movement_title", ""))
	cue.key = MusicCue.key_from_path(cue.path)
	if cue.bpm <= 0.0 or cue.bars <= 0 or cue.frames <= 0 or cue.rate <= 0 or cue.beats_per_bar <= 0:
		_errors.append("cue %d (%s): bpm, bars, beats_per_bar, frames and rate must be positive" % [cue.id, cue.title])
		return
	if not ResourceLoader.exists(cue.path):
		_errors.append("cue %d (%s): no imported audio at %s" % [cue.id, cue.title, cue.path])
		return
	if _by_id.has(cue.id):
		_errors.append("cue %d (%s): duplicate number" % [cue.id, cue.title])
		return
	if _by_key.has(cue.key):
		_errors.append("cue %d (%s): duplicate key %s" % [cue.id, cue.title, cue.key])
		return
	_cues.append(cue)
	_by_id[cue.id] = cue
	_by_key[cue.key] = cue
