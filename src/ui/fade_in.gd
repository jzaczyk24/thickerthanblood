class_name FadeIn
extends CanvasLayer
## A short fade up from black over a scene that has just loaded, so doors,
## fights and the walk back aren't hard cuts. Purely visual: it never blocks
## input or delays the scene, and frees itself when done.

const SECONDS: float = 0.25


static func over(parent: Node) -> FadeIn:
	var fade := FadeIn.new()
	fade.name = "FadeIn"
	fade.layer = 100
	parent.add_child(fade)
	return fade


func _ready() -> void:
	var rect := ColorRect.new()
	rect.color = Color.BLACK
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(rect)
	var tween: Tween = create_tween()
	tween.tween_property(rect, ^"color:a", 0.0, SECONDS)
	tween.finished.connect(queue_free)
