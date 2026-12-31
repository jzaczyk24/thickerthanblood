extends TestCase
## The development build's soundtrack listening mode.

const SCENE: String = "res://src/dev/dev_soundtrack.tscn"


func _screen() -> Control:
	var screen: Control = (load(SCENE) as PackedScene).instantiate()
	scratch.add_child(screen)
	return screen


func after_each() -> void:
	MusicManager.resume()
	MusicManager.stop(0.0)


func test_every_cue_the_game_loads_is_listed() -> void:
	var screen: Control = _screen()
	assert_eq(screen.cues.size(), MusicManager.manifest.size())
	assert_eq(screen.row_text(screen.cues.size()), MusicManager.manifest.get_cues().back().get_label())
	assert_eq(screen.row_text(screen.row_count() - 1), "Back")


func test_choosing_plays_then_pauses_then_resumes() -> void:
	var screen: Control = _screen()
	screen.choose(1)
	assert_eq(MusicManager.get_current_cue(), screen.cues[0])
	screen.choose(1)
	assert_true(MusicManager.is_paused(), "again pauses")
	screen.choose(1)
	assert_true(not MusicManager.is_paused(), "and again resumes")
	screen.choose(2)
	assert_eq(MusicManager.get_current_cue(), screen.cues[1], "another row switches")


func test_play_all_moves_on_after_one_pass_and_wraps() -> void:
	var screen: Control = _screen()
	screen.choose(screen.cues.size())
	screen.advance(screen.cues.back().get_length())
	assert_eq(screen.get_playing(), screen.cues.back(), "off: it stays")
	screen.choose(0)
	assert_true(screen.is_playing_all())
	screen.advance(0.0)
	assert_eq(screen.get_playing(), screen.cues[0], "wraps to the first")
	assert_eq(screen.get_selected(), 1)


func test_the_slice_list_opens_it() -> void:
	var select: Control = (load("res://src/dev/dev_select.tscn") as PackedScene).instantiate()
	scratch.add_child(select)
	var labels: Array = select.rows.map(func(row: Dictionary) -> String: return row["label"])
	assert_true(labels.has("Soundtrack"), str(labels))
