@tool
class_name LampSign
extends Node2D
## The street-name blades on a corner lamp, in the look of the "150 ST" one
## painted on the art pack's lamp (assets/environment/whitestone/props/
## lamp_150.png). The words come from the street table (ADR 0027). Child of
## the lamp's [StreetProp], so its origin is the foot of the pole.
##
## The left blade covers the painted one, unless this corner really is on
## 150th Street: then the painted blade is right as it is.

## What the lamp's own art says.
const PAINTED: String = "150 ST"
const FILL: Color = Color("0f4a35")
const EDGE: Color = Color("06231a")
const RIM: Color = Color("7fb59a")
const INK: Color = Color("f4f1e4")
const FONT_SIZE: int = 9
## Blade rows measured from the foot, and the pole's half width.
const LEFT_TOP: float = -91.0
const RIGHT_TOP: float = -110.0
const HEIGHT: float = 18.0
const POLE: float = 5.0
## Enough to hide the painted blade.
const MIN_WIDTH: float = 40.0

## The north-south street's sign text.
@export var left_text: String = "":
	set(value):
		left_text = value
		queue_redraw()
## The cross street's, on the other side of the pole, "" for none.
@export var right_text: String = "":
	set(value):
		right_text = value
		queue_redraw()


## Every name this lamp shows, painted or drawn.
func names() -> PackedStringArray:
	var out := PackedStringArray([left_text])
	if right_text != "":
		out.append(right_text)
	return out


func _draw() -> void:
	if left_text != PAINTED:
		_blade(left_text, true, LEFT_TOP)
	if right_text != "":
		_blade(right_text, false, RIGHT_TOP)


func _blade(text: String, leftwards: bool, top: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var words: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	var width: float = ceilf(maxf(words + 8.0, MIN_WIDTH))
	var rect := Rect2(-POLE - width if leftwards else POLE, top, width, HEIGHT)
	draw_rect(rect, EDGE)
	draw_rect(rect.grow(-1.0), RIM)
	draw_rect(rect.grow(-2.0), FILL)
	draw_string(font, Vector2(roundf(rect.position.x + (width - words) / 2.0), top + 12.5), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, INK)
