extends TestCase
## Music: the V3 manifest and all 17 cues, the MusicManager's playback rules
## (duplicates, crossfades and their interruption, overrides, one-shots,
## aligned final boss phases, settings) and the audition panel.
##
## Most tests use a fresh MusicManagerNode with processing off and move time
## with advance(), so fades and countdowns are exact. Playback positions are
## real: the headless dummy audio driver plays in real time.

const STREET: String = "res://src/levels/whitestone_150th_st/whitestone_150th_st.tscn"
const SETTINGS: String = "user://test_music_settings.cfg"
const SUITE: String = "Thicker Than Blood"
const LOOPING: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12, 17]
## Suite movements that play once: I leads into II, III resolves.
const ONE_SHOTS: Array[int] = [14, 15, 16]
const ONCE: Array[int] = [11, 13]
const V3: String = "res://assets/music/v3"
const TITLES: Dictionary[int, String] = {
	1: "150th Street", 2: "Cash Only", 3: "Last Stop on the N", 4: "Sutphin",
	5: "Eminent Domain", 6: "Under My Roof", 7: "Roosevelt After Five", 8: "On Sight",
	9: "You Got a Problem?", 10: "Across the River",
	11: "Thicker Than Blood · I. Just Business",
	12: "Thicker Than Blood · II. Collateral Damage",
	13: "Thicker Than Blood · III. His Father's Son",
	14: "Should've Been Home by Now", 15: "Continue", 16: "Return to Title",
	17: "Before Eleven",
}

var music: MusicManagerNode
var _started: Array[StringName] = []
var _finished: Array[StringName] = []
var _fired: Array[StringName] = []


func before_each() -> void:
	music = MusicManagerNode.new()
	music.settings_path = ""
	scratch.add_child(music)
	music.set_process(false)
	music.cue_started.connect(func(key: StringName) -> void: _started.append(key))
	music.one_shot_finished.connect(func(key: StringName) -> void: _finished.append(key))
	music.transition_fired.connect(func(key: StringName) -> void: _fired.append(key))


func after_each() -> void:
	if tree.current_scene != null:
		tree.current_scene.free()
		tree.current_scene = null
	MusicManager.stop(0.0)
	MusicManager.clear_overrides()
	MusicManager.load_settings()
	GameState.reset()


func _count(list: Array[StringName], key: StringName) -> int:
	return list.count(key)


# ---- manifest ------------------------------------------------------------------

func test_manifest_loads_all_17_cues() -> void:
	var manifest: MusicManifest = MusicManifest.load_from()
	assert_eq(manifest.get_errors(), PackedStringArray(), "manifest errors")
	assert_eq(manifest.size(), 17, "cue count")
	assert_true(manifest.get_errors().is_empty(), str(manifest.get_errors()))
	for id: int in TITLES:
		var cue: MusicCue = manifest.get_cue(id)
		assert_true(cue != null, "cue %d" % id)
		if cue == null:
			continue
		assert_eq(cue.title, TITLES[id], "title of %d" % id)
		assert_eq(cue.loop, id in LOOPING, "loop flag of %d" % id)
		assert_true(cue.path.begins_with(V3 + "/OGG/") and cue.path.ends_with(".ogg"), "OGG render for %d" % id)


func test_cues_resolve_by_key_number_and_title() -> void:
	var manifest: MusicManifest = music.manifest
	var street: MusicCue = manifest.get_cue(1)
	assert_eq(street.key, &"150th_street")
	assert_eq(manifest.get_cue(&"150th_street"), street, "by key")
	assert_eq(manifest.get_cue("150th Street"), street, "by title")
	assert_eq(manifest.get_cue("1"), street, "by number as text")
	assert_eq(manifest.get_cue(&"on_sight").id, 8)
	assert_eq(manifest.get_cue(&"you_got_a_problem").id, 9)
	assert_eq(manifest.get_cue(&"shouldve_been_home_by_now").id, 14)
	assert_eq(manifest.get_cue(&"continue").id, 15)
	assert_eq(manifest.get_cue(&"return_to_title").id, 16)
	assert_eq(manifest.get_cue(&"before_eleven").id, 17)
	assert_eq(manifest.get_cue(&"thicker_than_blood_ii_collateral_damage").id, 12)
	assert_eq(MusicCue.key_from_path("res://x/09-You-Got-a-Problem.ogg"), &"you_got_a_problem")


func test_config_roles_name_real_cues() -> void:
	var config: MusicConfig = music.config
	for role: StringName in [config.title_cue, config.battle_cue, config.boss_cue,
			config.game_over_cue, config.continue_cue, config.return_to_title_cue]:
		assert_true(music.manifest.has_cue(role), "config names unknown cue %s" % role)
	assert_eq(music.manifest.get_cue(config.title_cue).id, 31, "title plays the Refinement")
	assert_true(config.title_volume_db < 0.0, "title plays quieter")
	assert_eq(music.manifest.get_cue(config.battle_cue).id, 8)


func test_all_17_audio_resources_load_with_their_import_settings() -> void:
	for cue: MusicCue in music.manifest.get_cues():
		var stream: AudioStreamOggVorbis = load(cue.path) as AudioStreamOggVorbis
		assert_true(stream != null, "%s loads as Ogg Vorbis" % cue.path)
		if stream == null:
			continue
		assert_eq(stream.loop, cue.loop, "import loop flag of %d" % cue.id)
		assert_almost_eq(stream.bpm, cue.bpm, 0.01, "import BPM of %d" % cue.id)
		assert_eq(stream.bar_beats, cue.beats_per_bar, "bar beats of %d" % cue.id)
		assert_eq(stream.beat_count, cue.bars * cue.beats_per_bar, "beat count of %d" % cue.id)
		assert_eq(stream.loop_offset, 0.0, "loop offset of %d" % cue.id)
		assert_almost_eq(stream.get_length(), cue.get_length(), 0.05, "length of %d" % cue.id)
		assert_almost_eq(cue.bars * cue.get_bar_seconds(), cue.get_length(), 0.05, "bars fill cue %d" % cue.id)


func test_midi_and_listening_files_stay_out_of_the_game() -> void:
	for folder: String in ["MIDI", "Breaks", "listening"]:
		assert_true(FileAccess.file_exists(V3.path_join(folder).path_join(".gdignore")), "%s ignored" % folder)
	assert_true(not ResourceLoader.exists(V3 + "/listening/02-150th-Street.mp3"), "MP3 not imported")
	assert_true(not FileAccess.file_exists(V3 + "/listening/02-150th-Street.mp3.import"))
	assert_true(not FileAccess.file_exists(V3 + "/MIDI/01-150th-Street.mid.import"))
	assert_true(not ResourceLoader.exists(V3 + "/Breaks/01-record.wav"), "source recordings not imported")
	# The earlier renders stay in the repo but out of the game.
	assert_true(FileAccess.file_exists("res://assets/music/OGG/.gdignore"), "pre-V3 renders ignored")
	assert_true(not ResourceLoader.exists("res://assets/music/OGG/01-150th-Street.ogg"))


func test_suite_movements_in_order() -> void:
	var movements: Array[MusicCue] = music.manifest.get_suite(SUITE)
	assert_eq(movements.size(), 3)
	assert_eq(movements.map(func(c: MusicCue) -> int: return c.id), [11, 12, 13])
	assert_eq(movements.map(func(c: MusicCue) -> float: return c.bpm), [86.0, 172.0, 86.0])
	assert_eq(music.manifest.get_suite_base_bpm(SUITE), 86.0)
	assert_eq(movements.map(func(c: MusicCue) -> int: return c.beats_per_bar), [4, 4, 3], "III is in 3/4")
	assert_eq(music.manifest.get_next_movement(movements[0]), movements[1])
	assert_eq(music.manifest.get_next_movement(movements[2]), null)
	assert_eq(music.manifest.get_next_movement(music.manifest.get_cue(1)), null, "outside a suite")


func test_invalid_manifests_report_errors_and_keep_good_cues() -> void:
	var broken := MusicManifest.new()
	broken.parse("{not json", V3)
	assert_eq(broken.size(), 0)
	assert_true(broken.get_errors().size() == 1 and not broken.is_valid(), "bad JSON reported")

	var missing: MusicManifest = MusicManifest.load_from("res://assets/music/nope.json")
	assert_true(not missing.get_errors().is_empty(), "missing file reported")

	var mixed := MusicManifest.new()
	mixed.parse(JSON.stringify([
		{"id": 1, "title": "Good", "bpm": 90, "bars": 16, "loop": true, "frames": 1881600, "rate": 44100, "ogg": "OGG/01-150th-Street.ogg"},
		{"id": 2, "title": "No bpm", "bars": 16, "loop": true, "frames": 1, "rate": 44100, "ogg": "OGG/02-Cash-Only.ogg"},
		{"id": 3, "title": "No file", "bpm": 90, "bars": 1, "loop": true, "frames": 1, "rate": 44100, "ogg": "OGG/99-Nothing.ogg"},
		{"id": 1, "title": "Same number", "bpm": 90, "bars": 1, "loop": true, "frames": 1, "rate": 44100, "ogg": "OGG/08-On-Sight.ogg"},
		{"id": 4, "title": "Zero tempo", "bpm": 0, "bars": 1, "loop": true, "frames": 1, "rate": 44100, "ogg": "OGG/04-Sutphin.ogg"},
		"not a cue",
	]), V3)
	assert_eq(mixed.size(), 1, "only the good cue")
	assert_eq(mixed.get_errors().size(), 5, "every bad entry reported: %s" % str(mixed.get_errors()))
	assert_true(mixed.has_cue(&"150th_street"))


# ---- playback rules ----------------------------------------------------------------

func test_music_bus_exists_and_players_use_it() -> void:
	assert_true(AudioServer.get_bus_index(MusicManagerNode.BUS) != -1, "Music bus")
	for player: AudioStreamPlayer in music.get_players():
		assert_eq(player.bus, MusicManagerNode.BUS)
	assert_eq(music.get_players().size(), 2, "two players for crossfades")


func test_unknown_cues_change_nothing() -> void:
	music.play(&"150th_street", 0.0)
	assert_true(not music.play(&"no_such_cue"), "unknown key refused")
	assert_true(not music.play(99), "unknown number refused")
	assert_true(not music.play(&""), "empty refused")
	assert_true(not music.play_one_shot(&"nope"))
	assert_true(not music.push_override(&"nope"))
	assert_true(not music.queue_transition(&"nope"))
	assert_eq(music.get_current_key(), &"150th_street", "still playing")
	assert_eq(music.get_override_depth(), 0)
	assert_true(not music.has_pending_transition())
	assert_eq(music.get_busy_channel_count(), 1)
	assert_true(music.play_area(&""), "empty area keeps the music")
	assert_eq(music.get_current_key(), &"150th_street")


func test_duplicate_requests_never_restart() -> void:
	music.play(&"150th_street", 0.0)
	music.seek(5.0)
	await tree.process_frame
	for i: int in 3:
		music.play(&"150th_street")
		music.play_area(&"150th_street")
		music.play(1)
	assert_eq(_count(_started, &"150th_street"), 1, "started once")
	assert_eq(music.get_busy_channel_count(), 1, "one player")
	assert_true(music.get_position() >= 5.0, "not rewound: %f" % music.get_position())


func test_crossfade_moves_volume_between_players() -> void:
	music.play(&"150th_street", 0.0)
	music.play(&"cash_only", 1.0)
	assert_eq(music.get_busy_channel_count(), 2, "both during the fade")
	music.advance(0.5)
	assert_almost_eq(music.get_current_gain(), 0.5, 0.01, "halfway in")
	music.advance(0.6)
	assert_eq(music.get_busy_channel_count(), 1, "old one stopped")
	assert_almost_eq(music.get_current_gain(), 1.0, 0.001)
	assert_eq(music.get_current_key(), &"cash_only")


func test_interrupted_crossfade_reclaims_the_old_cue() -> void:
	music.play(&"150th_street", 0.0)
	music.play(&"cash_only", 1.0)
	music.advance(0.4)
	music.play(&"150th_street", 1.0)
	assert_eq(_count(_started, &"150th_street"), 1, "brought back, not restarted")
	assert_eq(music.get_current_key(), &"150th_street")
	music.advance(1.1)
	assert_eq(music.get_busy_channel_count(), 1)
	assert_almost_eq(music.get_current_gain(), 1.0, 0.001)


func test_third_request_mid_fade_cuts_the_oldest() -> void:
	music.play(&"150th_street", 0.0)
	music.play(&"cash_only", 1.0)
	music.advance(0.3)
	music.play(&"sutphin", 1.0)
	assert_eq(music.get_busy_channel_count(), 2, "never more than two players")
	assert_eq(music.get_current_key(), &"sutphin")
	music.advance(1.1)
	assert_eq(music.get_busy_channel_count(), 1)
	assert_eq(music.get_current_key(), &"sutphin")


func test_stop_pause_and_resume() -> void:
	music.play(&"150th_street", 0.0)
	music.play(&"cash_only", 1.0)
	music.pause()
	music.advance(5.0)
	assert_eq(music.get_busy_channel_count(), 2, "fade frozen while paused")
	assert_true(music.is_paused())
	music.resume()
	music.advance(1.1)
	assert_eq(music.get_busy_channel_count(), 1)
	music.stop(0.5)
	assert_eq(music.get_current_cue(), null, "silence requested")
	music.advance(0.6)
	assert_eq(music.get_busy_channel_count(), 0, "faded out")


func test_title_then_game_crossfades_into_the_street() -> void:
	music.play_title()
	music.advance(5.0)
	assert_eq(music.get_current_key(), &"before_eleven_refinement")
	assert_almost_eq(music.get_current_gain(), db_to_linear(music.config.title_volume_db), 0.01, "subdued")
	music.play_area(&"150th_street")
	assert_eq(music.get_busy_channel_count(), 2, "crossfade, not a cut")
	music.advance(music.config.crossfade + 0.05)
	assert_eq(music.get_current_key(), &"150th_street")
	assert_eq(music.get_busy_channel_count(), 1)
	assert_almost_eq(music.get_current_gain(), 1.0, 0.001, "full volume in the game")


func test_same_cue_asked_louder_ramps_without_restarting() -> void:
	music.play(&"150th_street", 0.0, -9.0)
	music.play_area(&"150th_street")
	music.advance(5.0)
	assert_almost_eq(music.get_current_gain(), 1.0, 0.001)
	assert_eq(_count(_started, &"150th_street"), 1, "same performance carries on")


func test_interior_override_and_back_resumes_the_street() -> void:
	music.play_area(&"150th_street")
	music.seek(8.0)
	await tree.process_frame
	music.play_area(&"under_my_roof")
	music.advance(2.0)
	music.play_area(&"150th_street")
	assert_true(music.get_position() >= 8.0 and music.get_position() < 12.0,
			"street resumes near 8 s: %f" % music.get_position())


# ---- combat --------------------------------------------------------------------

func test_battle_saves_and_restores_exploration_position() -> void:
	music.play(&"150th_street", 0.0)
	music.seek(10.0)
	await tree.process_frame
	music.enter_battle()
	assert_eq(music.get_current_key(), &"on_sight", "regular battle cue")
	assert_eq(music.get_override_depth(), 1)
	assert_eq(music.get_saved_cue().key, &"150th_street")
	music.advance(music.config.battle_fade + 0.05)
	assert_eq(music.get_busy_channel_count(), 1, "exploration out quickly")
	music.end_battle(true)
	assert_eq(music.get_current_key(), &"150th_street")
	assert_eq(music.get_override_depth(), 0)
	assert_true(music.get_position() >= 10.0 and music.get_position() < 11.0,
			"from where it was: %f" % music.get_position())
	assert_almost_eq(music.get_current_gain(), 0.0, 0.01, "fades back in")
	music.advance(music.config.victory_fade)
	assert_almost_eq(music.get_current_gain(), 1.0, 0.001)


func test_encounter_can_name_its_own_music() -> void:
	music.play(&"150th_street", 0.0)
	music.enter_battle(music.config.boss_cue)
	assert_eq(music.get_current_key(), &"you_got_a_problem")
	var fight := EncounterData.new()
	assert_eq(fight.music_cue, &"", "regular battle music by default")
	assert_true(fight.restore_music_after)


func test_defeat_goes_straight_to_game_over() -> void:
	music.play(&"150th_street", 0.0)
	music.enter_battle()
	music.advance(1.0)
	music.end_battle(false)
	assert_eq(music.get_current_key(), music.config.game_over_cue)
	assert_eq(music.get_override_depth(), 0, "exploration forgotten")
	music.play_game_over()
	music.advance(1.0)
	assert_eq(_count(_started, &"150th_street"), 1, "exploration never restarted")
	assert_eq(_count(_started, music.config.game_over_cue), 1, "game over started once")


func test_final_battle_can_end_in_silence() -> void:
	music.play(&"150th_street", 0.0)
	music.enter_battle(11)
	music.end_battle(true, false)
	assert_eq(music.get_current_cue(), null, "silence")
	assert_eq(music.get_override_depth(), 0, "nothing to restore")
	music.advance(1.0)
	assert_eq(music.get_busy_channel_count(), 0)
	assert_eq(_count(_started, &"150th_street"), 1, "no exploration restore")


# ---- one-shots -------------------------------------------------------------------

func test_one_shot_plays_once_then_silence() -> void:
	music.play(&"150th_street", 0.0)
	music.play_game_over()
	var length: float = music.get_current_cue().get_length()
	music.advance(length / 2.0)
	music.play_game_over()
	assert_eq(_count(_started, music.config.game_over_cue), 1, "asking again doesn't restart")
	music.advance(length / 2.0 + 0.05)
	assert_eq(_finished, [music.config.game_over_cue] as Array[StringName], "finished once")
	assert_eq(music.get_current_cue(), null, "silence after the piano")
	assert_eq(music.get_busy_channel_count(), 0)
	music.advance(30.0)
	assert_eq(_count(_started, music.config.game_over_cue), 1, "never loops")


func test_confirmation_cue_holds_the_next_scene_music() -> void:
	music.play_game_over()
	music.advance(2.0)
	music.play_confirmation(music.config.return_to_title_cue)
	assert_eq(music.get_current_key(), music.config.return_to_title_cue)
	music.advance(music.config.confirmation_fade + 0.01)
	assert_eq(music.get_busy_channel_count(), 1, "game over piano faded in 120 ms")
	music.play_title()
	assert_eq(music.get_current_key(), music.config.return_to_title_cue, "title waits")
	assert_eq(music.get_held_cue().key, music.config.title_cue)
	music.advance(music.manifest.get_cue(music.config.return_to_title_cue).get_length() + 0.05)
	assert_eq(_finished, [music.config.return_to_title_cue] as Array[StringName])
	assert_eq(music.get_current_key(), music.config.title_cue, "title starts afterwards")
	assert_eq(music.get_held_cue(), null)


func test_return_to_title_hands_over_before_its_silent_tail() -> void:
	music.play_confirmation(music.config.return_to_title_cue)
	music.play_title()
	music.advance(music.config.return_to_title_handover - 0.1)
	assert_eq(music.get_current_key(), music.config.return_to_title_cue, "still sounding")
	music.advance(0.2)
	assert_eq(music.get_current_key(), music.config.title_cue, "title comes in, no gap")
	music.advance(music.manifest.get_cue(music.config.return_to_title_cue).get_length())
	assert_eq(_finished, [music.config.return_to_title_cue] as Array[StringName], "finished once")


func test_continue_cue_is_supported() -> void:
	assert_true(music.play_confirmation(music.config.continue_cue))
	music.advance(music.get_current_cue().get_length() + 0.05)
	assert_eq(_finished, [&"continue"] as Array[StringName])


# ---- final boss suite ------------------------------------------------------------------

func test_phrase_lengths_follow_the_double_time() -> void:
	var movements: Array[MusicCue] = music.manifest.get_suite(SUITE)
	assert_eq(music.get_phrase_bars(movements[0]), 4, "I: four bars")
	assert_eq(music.get_phrase_bars(movements[1]), 8, "II: eight bars")
	assert_eq(music.get_phrase_bars(movements[2]), 4, "III: four bars")
	var phrase_i: float = music.get_boundary_seconds(movements[0], MusicManagerNode.Align.PHRASE)
	var phrase_ii: float = music.get_boundary_seconds(movements[1], MusicManagerNode.Align.PHRASE)
	assert_almost_eq(phrase_i, 4 * 4 * 60.0 / 86.0, 0.001)
	assert_almost_eq(phrase_ii, phrase_i, 0.001, "same length in time")
	assert_eq(music.get_phrase_bars(music.manifest.get_cue(1)), 4, "outside a suite")


func test_movement_i_builds_into_ii_which_loops() -> void:
	var movements: Array[MusicCue] = music.manifest.get_suite(SUITE)
	music.enter_battle(movements[0])
	assert_true(not movements[0].loop, "I plays once")
	music.advance(movements[0].get_length() - 0.1)
	assert_eq(music.get_current_cue(), movements[0], "I to the end")
	music.advance(0.2)
	assert_eq(music.get_current_cue(), movements[1], "straight into II")
	assert_eq(_fired, [movements[1].key] as Array[StringName])
	assert_almost_eq(music.get_current_gain(), 1.0, 0.001, "no fade in")
	music.advance(300.0)
	assert_eq(music.get_current_cue(), movements[1], "II loops until asked to change")


func test_movement_iii_resolves_into_silence() -> void:
	var movements: Array[MusicCue] = music.manifest.get_suite(SUITE)
	music.play(&"150th_street", 0.0)
	music.enter_battle(movements[2])
	music.advance(movements[2].get_length() + 0.1)
	assert_eq(music.get_current_cue(), null, "III plays once and ends")
	assert_eq(music.get_busy_channel_count(), 0)
	assert_eq(_count(_started, &"150th_street"), 1, "nothing comes back by itself")


func test_final_boss_phases_switch_on_phrase_boundaries() -> void:
	var movements: Array[MusicCue] = music.manifest.get_suite(SUITE)
	music.play(&"150th_street", 0.0)
	music.enter_battle(movements[0])
	music.advance(0.5)
	music.seek(3.0)
	await tree.process_frame
	var phrase: float = music.get_boundary_seconds(movements[0], MusicManagerNode.Align.PHRASE)
	music.queue_transition(movements[1])
	var wait: float = music.get_pending_delay()
	assert_almost_eq(wait, phrase - music.get_position(), 0.02, "to the four-bar line")
	music.queue_transition(movements[1])
	assert_almost_eq(music.get_pending_delay(), wait, 0.0001, "repeat keeps the timing")
	music.advance(wait - 0.1)
	assert_eq(music.get_current_cue(), movements[0], "not yet")
	music.advance(0.2)
	assert_eq(music.get_current_cue(), movements[1], "II on the downbeat")
	assert_eq(_fired, [movements[1].key] as Array[StringName])

	music.seek(2.0)
	await tree.process_frame
	music.queue_transition(movements[2])
	var bar_ii: float = movements[1].get_bar_seconds()
	assert_almost_eq(music.get_pending_delay() + music.get_position(), 8 * bar_ii, 0.02, "eight bars of II")
	music.advance(music.get_pending_delay() + 0.01)
	assert_eq(music.get_current_cue(), movements[2], "III")

	music.end_battle(true, false)
	assert_eq(music.get_current_cue(), null, "ends in silence")
	assert_eq(_count(_started, &"150th_street"), 1, "exploration not restored")


func test_later_phase_request_replaces_earlier_and_can_cancel() -> void:
	var movements: Array[MusicCue] = music.manifest.get_suite(SUITE)
	music.enter_battle(movements[0])
	music.seek(1.0)
	music.queue_transition(movements[1])
	music.queue_transition(movements[2])
	assert_eq(music.get_pending_cue(), movements[2], "latest wins")
	music.queue_transition(movements[0])
	assert_true(not music.has_pending_transition(), "asking for what plays cancels")
	music.queue_transition(movements[1], MusicManagerNode.Align.BAR)
	assert_true(music.get_pending_delay() <= movements[0].get_bar_seconds(), "bar alignment")
	music.cancel_transition()
	music.advance(30.0)
	assert_eq(music.get_current_cue(), movements[0])


func test_queued_transition_waits_while_paused() -> void:
	var movements: Array[MusicCue] = music.manifest.get_suite(SUITE)
	music.enter_battle(movements[0])
	music.seek(1.0)
	music.queue_transition(movements[1])
	music.pause()
	music.advance(60.0)
	assert_eq(music.get_current_cue(), movements[0], "held while paused")
	music.resume()
	music.advance(music.get_pending_delay() + 0.01)
	assert_eq(music.get_current_cue(), movements[1])


# ---- settings ------------------------------------------------------------------------

func test_volume_and_mute_persist() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	music.settings_path = SETTINGS
	music.set_music_volume(0.5)
	music.set_muted(true)
	var bus: int = AudioServer.get_bus_index(MusicManagerNode.BUS)
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), linear_to_db(0.5), 0.01)
	assert_true(AudioServer.is_bus_mute(bus))
	var again := MusicManagerNode.new()
	again.settings_path = SETTINGS
	scratch.add_child(again)
	assert_almost_eq(again.music_volume, 0.5, 0.001, "volume saved")
	assert_true(again.muted, "mute saved")
	again.set_music_volume(7.0)
	assert_eq(again.music_volume, 1.0, "clamped")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))


# ---- the game ------------------------------------------------------------------------

func _await_scene(path: String, frames: int = 90) -> Node:
	for i: int in frames:
		if tree.current_scene != null and tree.current_scene.scene_file_path == path:
			await physics_frames(2)
			return tree.current_scene
		await tree.process_frame
	fail("never reached %s" % path)
	return null


func test_levels_choose_music() -> void:
	var street: Level = (load(STREET) as PackedScene).instantiate() as Level
	assert_eq(street.music_cue, &"150th_street", "Whitestone")
	street.free()
	for interior: String in ["res://src/levels/pizzeria/pizzeria.tscn",
			"res://src/levels/bodega/bodega.tscn", "res://src/levels/clothing_shop/clothing_shop.tscn"]:
		var level: Level = (load(interior) as PackedScene).instantiate() as Level
		assert_eq(level.music_cue, &"", "%s keeps the street's music" % interior)
		level.free()


func test_street_music_carries_through_doors() -> void:
	var started: Array[StringName] = []
	var count := func(key: StringName) -> void: started.append(key)
	MusicManager.cue_started.connect(count)
	GameState.set_location(STREET, &"")
	tree.change_scene_to_file(STREET)
	await _await_scene(STREET)
	assert_eq(MusicManager.get_current_key(), &"150th_street", "street music")
	await tree.create_timer(0.3).timeout
	var before: float = MusicManager.get_position()
	GameState.set_location("res://src/levels/pizzeria/pizzeria.tscn", &"entrance")
	tree.change_scene_to_file("res://src/levels/pizzeria/pizzeria.tscn")
	await _await_scene("res://src/levels/pizzeria/pizzeria.tscn")
	assert_eq(MusicManager.get_current_key(), &"150th_street", "inside Freddy's")
	GameState.set_location(STREET, &"pizzeria_front")
	tree.change_scene_to_file(STREET)
	await _await_scene(STREET)
	assert_eq(MusicManager.get_current_key(), &"150th_street", "back outside")
	assert_true(MusicManager.get_position() > before, "kept going: %f > %f" % [MusicManager.get_position(), before])
	assert_eq(started.count(&"150th_street"), 1, "never restarted")
	MusicManager.cue_started.disconnect(count)


func test_combat_from_the_map_switches_and_restores() -> void:
	var fight: EncounterData = load("res://data/encounters/pizzeria_street.tres")
	GameState.set_location(STREET, &"")
	MusicManager.play(&"150th_street", 0.0)
	GameState.start_encounter(fight, Vector2.ZERO, Vector2.DOWN)
	var combat: CombatScene = (load(GameState.COMBAT_SCENE) as PackedScene).instantiate() as CombatScene
	combat.turn_delay = 0.0
	scratch.add_child(combat)
	assert_eq(MusicManager.get_current_key(), &"on_sight", "battle music")
	assert_eq(MusicManager.get_saved_cue().key, &"150th_street")
	MusicManager.end_battle(true)
	assert_eq(MusicManager.get_current_key(), &"150th_street", "restored after a win")
	GameState.encounter = null


func test_defeat_in_combat_reaches_game_over_music_once() -> void:
	var fight: EncounterData = load("res://data/encounters/pizzeria_street.tres")
	var started: Array[StringName] = []
	var count := func(key: StringName) -> void: started.append(key)
	GameState.set_location(STREET, &"")
	MusicManager.play(&"150th_street", 0.0)
	MusicManager.cue_started.connect(count)
	GameState.start_encounter(fight, Vector2.ZERO, Vector2.DOWN)
	tree.change_scene_to_file(GameState.COMBAT_SCENE)
	var combat: CombatScene = await _await_scene(GameState.COMBAT_SCENE) as CombatScene
	combat.call(&"_leave", Battle.Outcome.DEFEAT)
	assert_eq(MusicManager.get_current_key(), &"shouldve_been_home_by_now", "game over at once")
	await _await_scene(GameState.GAME_OVER_SCENE)
	assert_eq(MusicManager.get_current_key(), &"shouldve_been_home_by_now")
	assert_eq(started.count(&"shouldve_been_home_by_now"), 1, "exactly once")
	assert_eq(started.count(&"150th_street"), 0, "exploration never came back")
	(tree.current_scene as GameOverScreen).to_title()
	assert_eq(MusicManager.get_current_key(), &"return_to_title", "confirmation cue")
	await _await_scene(GameState.TITLE_SCENE)
	assert_eq(MusicManager.get_current_key(), &"return_to_title", "carries over the change to the title")
	assert_eq(MusicManager.get_held_cue().key, MusicManager.config.title_cue, "title music after it")
	MusicManager.cue_started.disconnect(count)


# ---- audition panel --------------------------------------------------------------------

func test_audition_panel_lists_every_cue_and_reports() -> void:
	var panel := SoundtrackPanel.new()
	panel.music = music
	scratch.add_child(panel)
	var buttons: Array[Node] = panel.find_children("*", "Button", true, false)
	var labels := PackedStringArray()
	for node: Node in buttons:
		labels.append((node as Button).text)
	for cue: MusicCue in music.manifest.get_cues():
		assert_true(cue.get_label() in labels, "button for %s" % cue.title)
	for control: String in ["Play", "Pause", "Resume", "Stop", "> Combat", "Victory", "Defeat", "I", "> II", "> III"]:
		assert_true(control in labels, "has %s" % control)
	assert_true(panel.describe().contains("silence"))
	music.play(&"on_sight", 0.0)
	var text: String = panel.describe()
	assert_true(text.contains("On Sight") and text.contains("96 BPM") and text.contains("24 bars") and text.contains("loops"), text)
	assert_true(not panel.visible, "starts hidden")


func test_debug_overlay_hosts_the_panel_in_debug_builds() -> void:
	var overlay: DebugOverlay = (load("res://src/debug/debug_overlay.tscn") as PackedScene).instantiate() as DebugOverlay
	scratch.add_child(overlay)
	assert_eq(overlay.soundtrack_panel != null, OS.is_debug_build(), "panel only in debug builds")
	assert_true(InputMap.has_action(&"debug_toggle_music"), "F4 action")
