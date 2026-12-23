@tool
class_name BusStop
extends StreetProp
## A New York City bus stop pole. The sign is art; the routes on its panel
## come from the street table (ADR 0027).

const FONT_SIZE: int = 8
## Middle of the blank route panel, from the foot of the pole.
const PANEL_CENTRE: Vector2 = Vector2(0.0, -51.5)

@export var routes: PackedStringArray = []:
	set(value):
		routes = value
		_apply()


func _apply() -> void:
	super()
	if not is_node_ready():
		return
	var label: Label = get_node_or_null(^"Route") as Label
	if label == null:
		label = Label.new()
		label.name = "Route"
		label.add_theme_font_size_override(&"font_size", FONT_SIZE)
		label.add_theme_color_override(&"font_color", Color("1c1a26"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	label.text = " ".join(routes)
	label.size = Vector2(24.0, 12.0)
	label.position = PANEL_CENTRE - label.size / 2.0


## The [InteractPrompt] sits above the sign.
func get_prompt_anchor() -> Vector2:
	return global_position + Vector2(0.0, -float(base.y))
