class_name TitleCard
extends CanvasLayer
## A full-width title card over the game: a dark band with centred lettering
## that fades in, holds and fades out. Dialogue shows one with
## [code]~ do title_card_<id>[/code] (see [DialogueBox]); [method play] is
## awaitable. Ids and their lettering are in [constant TEXTS].

const TEXTS: Dictionary[StringName, String] = {
	&"pinche_gato": "SUBSTORY #01: PINCHE GATO",
	&"substory_complete": "SUBSTORY COMPLETE",
}
const PAPER := Color("#ffebcc")
const OXBLOOD := Color("#a51c30")
const FADE: float = 0.35

## Seconds the lettering stays fully shown. Tests set it to 0.
static var hold_time: float = 2.4

var label: Label


func _init() -> void:
	layer = 80
	name = "TitleCard"


static func text_for(id: StringName) -> String:
	return TEXTS.get(id, "")


## Shows [param text] and frees the card when it has faded out.
func play(text: String) -> void:
	var band := ColorRect.new()
	band.color = Color(0.04, 0.03, 0.08, 0.82)
	band.set_anchors_preset(Control.PRESET_FULL_RECT)
	band.anchor_top = 0.38
	band.anchor_bottom = 0.62
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	label = Label.new()
	label.text = text
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 22)
	label.add_theme_color_override(&"font_color", PAPER)
	label.add_theme_color_override(&"font_outline_color", OXBLOOD)
	label.add_theme_constant_override(&"outline_size", 3)
	band.add_child(label)
	band.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(band, "modulate:a", 1.0, FADE)
	tween.tween_interval(hold_time)
	tween.tween_property(band, "modulate:a", 0.0, FADE)
	await tween.finished
	queue_free()
