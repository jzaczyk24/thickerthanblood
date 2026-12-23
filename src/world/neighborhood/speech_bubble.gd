class_name SpeechBubble
extends Label
## A line floating over someone's head that fades by itself (overheard
## talk, "GAME ON!" through a car window). Never waits for a button.

static func show_over(target: Node2D, text: String, seconds: float = 2.5, height: float = 70.0) -> SpeechBubble:
	var bubble := SpeechBubble.new()
	bubble.text = text
	bubble.add_theme_font_size_override(&"font_size", 10)
	bubble.add_theme_color_override(&"font_color", Color.WHITE)
	bubble.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	bubble.add_theme_constant_override(&"outline_size", 4)
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble.size = Vector2(160, 28)
	bubble.position = Vector2(-80, -height * MapScale.CHARACTER - 28)
	bubble.z_index = 60
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.add_child(bubble)
	var tween: Tween = bubble.create_tween()
	tween.tween_interval(maxf(seconds - 0.4, 0.1))
	tween.tween_property(bubble, ^"modulate:a", 0.0, 0.4)
	tween.tween_callback(bubble.queue_free)
	return bubble
