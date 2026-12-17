class_name MusicCue
extends RefCounted
## One soundtrack cue, read from [code]assets/music/cues.json[/code] by
## [MusicManifest]. Read-only metadata; the audio itself is loaded on demand
## from [member path] by the [code]MusicManager[/code].

## Every cue is in 4/4 (the imports use bar_beats=4).
const BEATS_PER_BAR: int = 4

## Cue number in the soundtrack, 1 to 16.
var id: int = 0
## Stable name used in code and data, made from the OGG file name without its
## number: [code]01-150th-Street.ogg[/code] is [code]&"150th_street"[/code].
var key: StringName = &""
var title: String = ""
## What the composer wrote the cue for ("Whitestone", "Regular battle").
var scene: String = ""
var bpm: float = 0.0
var bars: int = 0
## Loops forever when true; plays once and ends in silence when false.
var loop: bool = false
## Length in sample frames at [member rate].
var frames: int = 0
var rate: int = 0
## res:// path of the OGG render.
var path: String = ""
## Name of the suite this cue belongs to, or empty.
var suite: String = ""
## Movement numeral within [member suite] ("I", "II", "III"), or empty.
var movement: String = ""
var movement_title: String = ""


## Length of one pass through the cue, in seconds.
func get_length() -> float:
	return float(frames) / float(rate) if rate > 0 else 0.0


func get_beat_seconds() -> float:
	return 60.0 / bpm if bpm > 0.0 else 0.0


func get_bar_seconds() -> float:
	return get_beat_seconds() * BEATS_PER_BAR


func is_in_suite() -> bool:
	return not suite.is_empty()


## "01  150th Street" for lists.
func get_label() -> String:
	return "%02d  %s" % [id, title]


## The key a cue file gets: number and extension dropped, lower case,
## dashes to underscores.
static func key_from_path(file_path: String) -> StringName:
	var stem: String = file_path.get_file().get_basename()
	var dash: int = stem.find("-")
	if dash > 0 and stem.left(dash).is_valid_int():
		stem = stem.substr(dash + 1)
	return StringName(stem.to_lower().replace("-", "_").replace(" ", "_"))
