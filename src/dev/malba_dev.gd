extends RefCounted
## Development only (docs/DEV_TOOLS.md): look at any year of the Malba estate
## and show where its doors are. Left out of production exports with src/dev.

## &"" follows the story.
const ERAS: Array[StringName] = [&"", &"1990", &"2002", &"after"]
const LABELS: Array[String] = ["from the story", "1990", "2002", "after Ettore"]

static var era_override: StringName = &""
static var show_markers: bool = false


static func reset() -> void:
	era_override = &""
	show_markers = false


static func era_label() -> String:
	return LABELS[ERAS.find(era_override)]


static func cycle_era() -> void:
	era_override = ERAS[(ERAS.find(era_override) + 1) % ERAS.size()]


## A ring on every way out of [param room_id].
static func markers_for(room_id: String) -> Node2D:
	var markers := Node2D.new()
	markers.name = "DevMarkers"
	markers.visible = show_markers
	markers.draw.connect(func() -> void:
		for way: Dictionary in EstatePlan.ways(room_id):
			markers.draw_arc(way["spot"], 8.0, 0.0, TAU, 24, Color("#edb963"), 2.0))
	return markers
