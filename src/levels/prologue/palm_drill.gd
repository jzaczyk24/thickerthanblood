class_name PalmDrill
extends Node2D
## Two palms held up for a quick combination (docs/STORY_BIBLE.md, "His
## Father's Hands"): the 1990 boxing lesson in the Morales kitchen and the
## 2002 memory, where Sergio takes his father's side. Shows one prompt per
## press over the palms and waits for each in turn; a wrong direction just
## flashes the prompt. No timer and no failure.
##
## Directors add it at the palms, then [code]await drill.expect(i)[/code]
## for each press and stage what the press does.

const LEFT: StringName = &"move_left"
const RIGHT: StringName = &"move_right"
const PLATE: Color = Color(0.08, 0.09, 0.16, 0.85)
const WAITING: Color = Color(1, 1, 1, 0.55)
const NEXT: Color = Color(1, 0.9, 0.4)
const DONE: Color = Color(0.5, 0.85, 0.5, 0.8)

## The presses, in order.
var sequence: Array[StringName] = []
## Presses seen, in order (for tests and the transcript).
var presses_seen: Array[StringName] = []
var _labels: Array[Label] = []
var _guard := PressGuard.new()


static func make(parent: Node, at: Vector2, presses: Array[StringName]) -> PalmDrill:
	var drill := PalmDrill.new()
	drill.name = "PalmDrill"
	drill.sequence = presses
	drill.position = at
	drill.z_index = 20
	parent.add_child(drill)
	return drill


func _ready() -> void:
	# A dark plate behind the letters, so they read as a prompt and not as
	# stray text over the room.
	var plate := ColorRect.new()
	plate.name = "Plate"
	plate.color = PLATE
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size = Vector2(sequence.size() * 16.0 + 6.0, 18.0)
	plate.position = Vector2(-plate.size.x / 2.0, -16.0)
	add_child(plate)
	for i: int in sequence.size():
		var label := Label.new()
		label.text = "L" if sequence[i] == LEFT else "R"
		label.add_theme_font_size_override(&"font_size", 10)
		label.add_theme_color_override(&"font_outline_color", Color.BLACK)
		label.add_theme_constant_override(&"outline_size", 4)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size = Vector2(14, 14)
		label.position = Vector2(-7 + (i - (sequence.size() - 1) / 2.0) * 16.0, -14)
		add_child(label)
		_labels.append(label)
	reset()
	_guard.arm(LEFT)
	_guard.arm(RIGHT)


## Back to the first press (another try).
func reset() -> void:
	for i: int in _labels.size():
		_labels[i].modulate = NEXT if i == 0 else WAITING


## Waits for press [param index] of the sequence. Other directions are
## ignored (the prompt flashes).
func expect(index: int) -> void:
	_labels[index].modulate = NEXT
	while is_inside_tree():
		await get_tree().physics_frame
		var left: bool = _guard.take(LEFT)
		var right: bool = _guard.take(RIGHT)
		if not left and not right:
			continue
		var got: StringName = LEFT if left else RIGHT
		if got == sequence[index]:
			presses_seen.append(got)
			_labels[index].modulate = DONE
			if index + 1 < _labels.size():
				_labels[index + 1].modulate = NEXT
			return
		_labels[index].modulate = Color(1, 0.4, 0.4)
		await get_tree().create_timer(0.12, false).timeout
		_labels[index].modulate = NEXT
