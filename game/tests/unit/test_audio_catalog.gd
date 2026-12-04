extends GutTest
## AudioCatalog and audio_catalog.tres (spec 023, R-023-02, R-023-04, R-023-05,
## R-023-08). The id lists are the spec §3 tables written here, not read from
## AudioIds, so a missing constant is caught too.

const CATALOG_PATH := "res://resources/audio/audio_catalog.tres"
const SPEC_SOUND_IDS: Array[StringName] = [
	&"attack_swing", &"hit_impact", &"player_hurt", &"zombie_death", &"machine_death", &"player_death",
	&"ui_click", &"ui_open", &"craft_success", &"footstep", &"travel", &"ambient_wind",
	&"generator_hum", &"zombie_groan", &"battery_low", &"piece_broken", &"level_up", &"sonar_pulse",
]
const SPEC_TRACK_IDS: Array[StringName] = [&"menu", &"base", &"farm"]
## Spec §3, column "Posicional".
const POSITIONAL_IDS: Array[StringName] = [
	&"hit_impact", &"zombie_death", &"machine_death", &"generator_hum", &"zombie_groan",
]
## Plan D6: interface sounds and the facts that freeze the world.
const PLAYS_WHILE_FROZEN_IDS: Array[StringName] = [
	&"ui_click", &"ui_open", &"craft_success", &"travel", &"player_death",
]
## R-023-08 and R-023-26/27: the music and the two ambient loops.
const LOOPING_SOUND_IDS: Array[StringName] = [&"ambient_wind", &"generator_hum"]


func _catalog() -> AudioCatalog:
	return load(CATALOG_PATH) as AudioCatalog


func _sound(id: StringName, positional: bool = false) -> SoundData:
	var sound: SoundData = SoundData.new()
	sound.id = id
	sound.stream = AudioStreamWAV.new()
	sound.positional = positional
	return sound


func test_r_023_02_ids_unique_and_indexed() -> void:
	var catalog: AudioCatalog = AudioCatalog.new()
	catalog.sounds = [_sound(&"a"), _sound(&"a"), null, _sound(&"")] as Array[SoundData]
	catalog.config = AudioConfigData.new()
	var problems: PackedStringArray = catalog.build_index()
	assert_eq(problems.size(), 3, "a repeated id, an empty slot and a missing id: %s" % [problems])
	assert_true(catalog.has_sound(&"a"), "the first resource keeps its id")
	assert_eq(catalog.get_sound(&"a"), catalog.sounds[0], "indexed by id")
	assert_null(catalog.get_sound(&"nope"), "unknown id → null")
	assert_false(catalog.has_track(&"nope"), "no tracks")


func test_r_023_02_missing_stream_and_config_reported() -> void:
	var catalog: AudioCatalog = AudioCatalog.new()
	var silent: SoundData = _sound(&"silent")
	silent.stream = null
	catalog.sounds = [silent] as Array[SoundData]
	var problems: PackedStringArray = catalog.build_index()
	assert_eq(problems.size(), 2, "no stream and no config: %s" % [problems])


func test_r_023_04_every_spec_id_has_a_stream() -> void:
	var catalog: AudioCatalog = _catalog()
	assert_not_null(catalog, "audio_catalog.tres is an AudioCatalog")
	if catalog == null:
		return
	assert_eq(catalog.build_index(), PackedStringArray(), "no problems in the catalog")
	assert_eq(catalog.sounds.size(), SPEC_SOUND_IDS.size(), "the 18 sounds of spec §3, no more")
	assert_eq(catalog.tracks.size(), SPEC_TRACK_IDS.size(), "the 3 tracks, no more")
	for id: StringName in SPEC_SOUND_IDS:
		assert_true(catalog.has_sound(id), "sound '%s' is in the catalog" % id)
		if catalog.has_sound(id):
			assert_not_null(catalog.get_sound(id).stream, "sound '%s' has a stream" % id)
	for id: StringName in SPEC_TRACK_IDS:
		assert_true(catalog.has_track(id), "track '%s' is in the catalog" % id)
		if catalog.has_track(id):
			assert_not_null(catalog.get_track(id).stream, "track '%s' has a stream" % id)


func test_r_023_04_audio_ids_name_the_catalog() -> void:
	for id: StringName in [AudioIds.ATTACK_SWING, AudioIds.SONAR_PULSE, AudioIds.ZOMBIE_GROAN]:
		assert_true(SPEC_SOUND_IDS.has(id), "AudioIds.%s is a spec id" % id)
	assert_eq(
		[AudioIds.TRACK_MENU, AudioIds.TRACK_BASE, AudioIds.TRACK_FARM] as Array[StringName],
		SPEC_TRACK_IDS, "track ids"
	)


func test_r_023_04_positional_and_frozen_flags() -> void:
	var catalog: AudioCatalog = _catalog()
	for id: StringName in SPEC_SOUND_IDS:
		var sound: SoundData = catalog.get_sound(id)
		if sound == null:
			continue
		assert_eq(sound.positional, POSITIONAL_IDS.has(id), "'%s' positional as in spec §3" % id)
		assert_eq(sound.plays_while_frozen, PLAYS_WHILE_FROZEN_IDS.has(id), "'%s' plays_while_frozen (D6)" % id)
		if sound.positional:
			assert_gt(sound.unit_size_m, 0.0, "'%s' has an attenuation unit (D17)" % id)


func test_r_023_05_sounds_on_sfx_tracks_on_music() -> void:
	var catalog: AudioCatalog = _catalog()
	for sound: SoundData in catalog.sounds:
		assert_eq(sound.bus, DeviceSettings.BUS_SFX, "'%s' on the SFX bus" % sound.id)
	for track: MusicTrackData in catalog.tracks:
		assert_eq(track.bus, DeviceSettings.BUS_MUSIC, "'%s' on the Music bus" % track.id)


func test_r_023_05_config_matches_balance() -> void:
	var config: AudioConfigData = _catalog().config
	assert_not_null(config, "the catalog has its config")
	if config == null:
		return
	assert_eq(config.sfx_voices, 8, "SFX a la vez (BALANCE §11, Audio)")
	assert_eq(config.music_fade_s, 1.5, "fundido de música")
	assert_eq(config.step_interval_walk_s, 0.5, "pasos al andar")
	assert_eq(config.step_interval_run_s, 0.33, "pasos al correr")
	assert_eq(config.groan_interval_min_s, 6.0, "gemido mínimo")
	assert_eq(config.groan_interval_max_s, 12.0, "gemido máximo")
	assert_eq(config.positional_max_distance_m, 20.0, "distancia máxima")


func test_r_023_08_tracks_and_loops_loop() -> void:
	var catalog: AudioCatalog = _catalog()
	for track: MusicTrackData in catalog.tracks:
		var ogg: AudioStreamOggVorbis = track.stream as AudioStreamOggVorbis
		assert_not_null(ogg, "track '%s' is OGG Vorbis" % track.id)
		if ogg != null:
			assert_true(ogg.loop, "track '%s' loops" % track.id)
	for id: StringName in LOOPING_SOUND_IDS:
		var sound: SoundData = catalog.get_sound(id)
		var ogg: AudioStreamOggVorbis = null if sound == null else sound.stream as AudioStreamOggVorbis
		assert_not_null(ogg, "'%s' is OGG Vorbis" % id)
		if ogg != null:
			assert_true(ogg.loop, "'%s' loops" % id)
