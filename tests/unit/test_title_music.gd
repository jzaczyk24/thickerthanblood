extends TestCase
## The title theme: Before Eleven (Refinement), cue 31, approved by James on
## 2027-01-01. Cue 17 stays in the soundtrack.

const DIR: String = "res://assets/music/title/"


func test_render_is_the_approved_file_and_loops_from_the_start() -> void:
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string(DIR + "cues.json")) as Array
	assert_eq(entries.size(), 1)
	var entry: Dictionary = entries[0]
	var path: String = DIR + str(entry["ogg"])
	assert_eq(FileAccess.get_sha256(path), str(entry["sha256"]), "%s is unchanged" % path)
	var stream: AudioStreamOggVorbis = load(path) as AudioStreamOggVorbis
	assert_true(stream != null, path)
	assert_true(stream.loop, "loops")
	assert_almost_eq(stream.loop_offset, 0.0, 0.001, "from sample zero")
	assert_almost_eq(stream.bpm, 76.0, 0.01)
	assert_eq(stream.beat_count, 34 * 4)
	assert_eq(stream.bar_beats, 4)
	assert_almost_eq(stream.get_length(), 34.0 * 4.0 * 60.0 / 76.0, 0.001, "whole bars")


func test_the_title_role_and_the_soundtrack_list() -> void:
	var music := MusicManagerNode.new()
	music.settings_path = ""
	scratch.add_child(music)
	music.set_process(false)
	assert_eq(music.manifest.get_errors(), PackedStringArray())
	assert_eq(music.config.title_cue, &"before_eleven_refinement")
	var cue: MusicCue = music.manifest.get_cue(music.config.title_cue)
	assert_eq(cue.id, 31)
	assert_eq(cue.title, "Before Eleven (Refinement)")
	assert_true(music.manifest.has_cue(17), "Before Eleven is kept")
