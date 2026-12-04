extends GutTest
## AudioManager autoload (spec 023): pool, music fade, world pause, background
## and missing data. Each test uses a catalog of its own with streams generated
## here, longer than the test, and advance_fade for the fade (plan §5.2, V7);
## the real catalog comes back after each test.

const REAL_CATALOG_PATH := "res://resources/audio/audio_catalog.tres"
const SHOT := &"test_shot"
const UI := &"test_ui"
const BOOM := &"test_boom"
const SILENT := &"test_silent"
const TRACK_A := &"test_track_a"
const TRACK_B := &"test_track_b"
const VOICES := 3
const FADE_S := 2.0
const MAX_DISTANCE_M := 20.0

var _stream: AudioStreamWAV
var _master_muted_before: bool


func before_all() -> void:
	_stream = AudioStreamWAV.new()
	_stream.format = AudioStreamWAV.FORMAT_16_BITS
	_stream.mix_rate = 44100
	var data: PackedByteArray = PackedByteArray()
	data.resize(44100 * 2 * 60)
	_stream.data = data


func before_each() -> void:
	_master_muted_before = AudioServer.is_bus_mute(_master())
	AudioManager.use_catalog(_test_catalog())


func after_each() -> void:
	AudioManager.use_catalog(load(REAL_CATALOG_PATH) as AudioCatalog)
	AudioServer.set_bus_mute(_master(), _master_muted_before)


func _master() -> int:
	return AudioServer.get_bus_index(DeviceSettings.BUS_MASTER)


func _sound(id: StringName, positional: bool, plays_while_frozen: bool) -> SoundData:
	var sound: SoundData = SoundData.new()
	sound.id = id
	sound.stream = _stream
	sound.bus = DeviceSettings.BUS_SFX
	sound.positional = positional
	sound.plays_while_frozen = plays_while_frozen
	sound.unit_size_m = 3.0
	return sound


func _track(id: StringName) -> MusicTrackData:
	var track: MusicTrackData = MusicTrackData.new()
	track.id = id
	track.stream = _stream
	track.bus = DeviceSettings.BUS_MUSIC
	return track


func _test_catalog() -> AudioCatalog:
	var catalog: AudioCatalog = AudioCatalog.new()
	var silent: SoundData = _sound(SILENT, false, false)
	silent.stream = null
	catalog.sounds = [
		_sound(SHOT, false, false), _sound(UI, false, true), _sound(BOOM, true, false), silent,
	] as Array[SoundData]
	catalog.tracks = [_track(TRACK_A), _track(TRACK_B)] as Array[MusicTrackData]
	catalog.config = AudioConfigData.new()
	catalog.config.sfx_voices = VOICES
	catalog.config.music_fade_s = FADE_S
	catalog.config.positional_max_distance_m = MAX_DISTANCE_M
	# The silent sound is reported once when the catalog loads; that is not what these tests check.
	catalog.build_index()
	return catalog


func test_r_023_01_play_sfx_and_music() -> void:
	AudioManager.play_sfx(SHOT)
	assert_eq(AudioManager.get_playing_sfx(), [SHOT] as Array[StringName], "the one-shot plays")
	var player: AudioStreamPlayer = AudioManager.get_sfx_player(SHOT) as AudioStreamPlayer
	assert_true(player != null and player.playing, "on a non-positional player")
	AudioManager.play_music(TRACK_A)
	assert_eq(AudioManager.get_current_track(), TRACK_A, "the music track")
	assert_true(AudioManager.get_music_players()[0].playing, "the music plays")


func test_r_023_01_real_catalog_has_eight_voices() -> void:
	AudioManager.use_catalog(load(REAL_CATALOG_PATH) as AudioCatalog)
	var config: AudioConfigData = AudioManager.get_config()
	assert_not_null(config, "the real catalog has a config")
	if config != null:
		assert_eq(config.sfx_voices, 8, "BALANCE §11: 8 SFX at once")


func test_r_023_03_unknown_sound_errors_and_plays_nothing() -> void:
	AudioManager.play_sfx(&"no_such_sound")
	AudioManager.play_sfx_at(&"no_such_sound", Vector3.ZERO)
	assert_push_error_count(2, "one per unknown id")
	assert_eq(AudioManager.get_playing_sfx(), [] as Array[StringName], "nothing plays")


func test_r_023_03_wrong_kind_errors_and_plays_nothing() -> void:
	AudioManager.play_sfx(BOOM)
	AudioManager.play_sfx_at(SHOT, Vector3.ZERO)
	assert_push_error_count(2, "positional through play_sfx and flat through play_sfx_at")
	assert_eq(AudioManager.get_playing_sfx(), [] as Array[StringName], "nothing plays")


func test_r_023_03_unknown_track_keeps_music() -> void:
	AudioManager.play_music(TRACK_A)
	AudioManager.play_music(&"no_such_track")
	assert_push_error_count(1, "the unknown track is reported")
	assert_eq(AudioManager.get_current_track(), TRACK_A, "the music does not change")


func test_r_023_05_voice_uses_sound_bus() -> void:
	AudioManager.play_sfx(SHOT)
	AudioManager.play_sfx_at(BOOM, Vector3.ZERO)
	AudioManager.play_music(TRACK_A)
	var flat: AudioStreamPlayer = AudioManager.get_sfx_player(SHOT) as AudioStreamPlayer
	var spatial: AudioStreamPlayer3D = AudioManager.get_sfx_player(BOOM) as AudioStreamPlayer3D
	assert_eq(flat.bus, DeviceSettings.BUS_SFX, "flat one-shot on SFX")
	assert_eq(spatial.bus, DeviceSettings.BUS_SFX, "positional one-shot on SFX")
	assert_eq(AudioManager.get_music_players()[0].bus, DeviceSettings.BUS_MUSIC, "music on Music")


func test_r_023_06_pool_size_and_reuse_oldest() -> void:
	AudioManager.play_sfx(SHOT)
	AudioManager.play_sfx_at(BOOM, Vector3.ZERO)
	AudioManager.play_sfx(UI)
	assert_eq(AudioManager.get_playing_sfx().size(), VOICES, "every voice busy, flat and positional alike")
	AudioManager.play_sfx(UI)
	assert_eq(
		AudioManager.get_playing_sfx(), [BOOM, UI, UI] as Array[StringName],
		"the fourth sound reuses the voice that started first"
	)


func test_r_023_07_same_track_not_restarted() -> void:
	AudioManager.play_music(TRACK_A)
	AudioManager.advance_fade(FADE_S)
	var player: AudioStreamPlayer = AudioManager.get_music_players()[0]
	player.seek(10.0)
	AudioManager.play_music(TRACK_A)
	assert_eq(AudioManager.get_music_players()[0], player, "the same player")
	assert_true(player.playing, "still playing")
	assert_gte(player.get_playback_position(), 10.0, "not restarted from the start")
	assert_eq(player.volume_db, 0.0, "still at full gain")


func test_r_023_07_crossfade_over_fade_time() -> void:
	AudioManager.play_music(TRACK_A)
	AudioManager.advance_fade(FADE_S)
	AudioManager.play_music(TRACK_B)
	var incoming: AudioStreamPlayer = AudioManager.get_music_players()[0]
	var outgoing: AudioStreamPlayer = AudioManager.get_music_players()[1]
	assert_eq(incoming.volume_db, AudioManager.SILENT_DB, "the new track starts silent")
	AudioManager.advance_fade(FADE_S / 2.0)
	assert_almost_eq(incoming.volume_db, linear_to_db(0.5), 0.01, "half way in")
	assert_almost_eq(outgoing.volume_db, linear_to_db(0.5), 0.01, "half way out")
	AudioManager.advance_fade(FADE_S / 2.0)
	assert_eq(incoming.volume_db, 0.0, "the new track at full gain")
	assert_false(outgoing.playing, "the old track stops when faded out")


func test_r_023_07_fade_to_silence() -> void:
	AudioManager.play_music(TRACK_A)
	AudioManager.advance_fade(FADE_S)
	AudioManager.play_music(&"")
	assert_eq(AudioManager.get_current_track(), &"", "silence asked for")
	AudioManager.advance_fade(FADE_S)
	for player: AudioStreamPlayer in AudioManager.get_music_players():
		assert_false(player.playing, "no music after the fade")


func test_r_023_29_positional_voice_max_distance() -> void:
	var where: Vector3 = Vector3(3.0, 0.0, -4.0)
	AudioManager.play_sfx_at(BOOM, where)
	var player: AudioStreamPlayer3D = AudioManager.get_sfx_player(BOOM) as AudioStreamPlayer3D
	assert_eq(AudioManager.get_sfx_position(BOOM), where, "at the asked position")
	assert_eq(player.max_distance, MAX_DISTANCE_M, "silent beyond the configured distance")
	assert_eq(player.unit_size, 3.0, "the sound's attenuation (D17)")


func test_r_023_30_world_paused_keeps_interface_and_music() -> void:
	AudioManager.play_music(TRACK_A)
	AudioManager.play_sfx(SHOT)
	AudioManager.play_sfx(UI)
	AudioManager.set_world_paused(true)
	var shot: AudioStreamPlayer = AudioManager.get_sfx_player(SHOT) as AudioStreamPlayer
	var ui: AudioStreamPlayer = AudioManager.get_sfx_player(UI) as AudioStreamPlayer
	assert_true(shot.stream_paused, "the world sound pauses")
	assert_false(ui.stream_paused, "the interface sound goes on")
	assert_false(AudioManager.get_music_players()[0].stream_paused, "the music goes on")
	AudioManager.play_sfx_at(BOOM, Vector3.ZERO)
	assert_false(AudioManager.get_playing_sfx().has(BOOM), "no world sound starts while paused")
	AudioManager.set_world_paused(false)
	assert_false(shot.stream_paused, "the world sound goes on when it thaws")


func test_r_023_31_stop_world_sounds() -> void:
	AudioManager.play_sfx(SHOT)
	AudioManager.play_sfx(UI)
	AudioManager.play_sfx_at(BOOM, Vector3.ZERO)
	AudioManager.stop_world_sounds()
	assert_eq(AudioManager.get_playing_sfx(), [UI] as Array[StringName], "only the interface sound is left")


func test_r_023_32_background_mutes_and_restores() -> void:
	AudioServer.set_bus_mute(_master(), false)
	AudioManager.play_music(TRACK_A)
	AudioManager.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_true(AudioServer.is_bus_mute(_master()), "silent in the background")
	assert_true(AudioManager.get_music_players()[0].playing, "nothing stops")
	AudioManager.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	AudioManager.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_false(AudioServer.is_bus_mute(_master()), "two pauses in a row still restore the sound")
	assert_eq(AudioManager.get_current_track(), TRACK_A, "the music goes on")


func test_r_023_32_background_keeps_options_mute() -> void:
	AudioServer.set_bus_mute(_master(), true)
	AudioManager.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	AudioManager.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_true(AudioServer.is_bus_mute(_master()), "a Master muted at 0 % stays muted")


func test_r_023_36_missing_stream_never_breaks() -> void:
	AudioManager.play_sfx(SILENT)
	assert_push_error_count(1, "the missing stream is reported")
	assert_eq(AudioManager.get_playing_sfx(), [] as Array[StringName], "nothing plays")
	AudioManager.play_sfx(SHOT)
	assert_eq(AudioManager.get_playing_sfx(), [SHOT] as Array[StringName], "the next sound still plays")
