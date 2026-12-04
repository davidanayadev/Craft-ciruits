extends Node
## Autoload "AudioManager" (spec 023, architecture §5): plays what it is asked
## to and never decides when something sounds (R-023-01, plan D1). One-shots
## go through a fixed pool of voices created once (R-023-06), each an
## AudioStreamPlayer and an AudioStreamPlayer3D (plan D14); the music crossfades
## between two players (R-023-07). Volumes are the buses' (R-023-05). No
## class_name: it would clash with the autoload name.

const CATALOG_PATH := "res://resources/audio/audio_catalog.tres"
## Volume of a player whose fade gain is 0: inaudible, but still a number.
const SILENT_DB := -80.0

var _catalog: AudioCatalog
var _config: AudioConfigData
var _flat_players: Array[AudioStreamPlayer] = []
var _spatial_players: Array[AudioStreamPlayer3D] = []
## Per voice: the sound it plays (null when free) and when it started. A voice is
## busy from its play until its player's finished or a stop (V7): the pool keeps
## its own record and never asks the driver.
var _voice_sounds: Array[SoundData] = []
var _voice_busy: Array[bool] = []
var _voice_started_at: Array[int] = []
var _next_stamp: int = 0
var _world_paused: bool = false
var _music_players: Array[AudioStreamPlayer] = []
## Index in _music_players of the player of the incoming track; the other one fades out.
var _incoming_player: int = 0
var _crossfade: MusicCrossfade = MusicCrossfade.new(0.0)
## In the background, and whether Master was already muted before (plan D3).
var _backgrounded: bool = false
var _master_was_muted: bool = false


func _ready() -> void:
	# Music and interface sounds go on whatever the game pauses (R-023-12).
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in 2:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_music_players.append(player)
	use_catalog(load(CATALOG_PATH) as AudioCatalog)


func _process(delta: float) -> void:
	advance_fade(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_enter_background()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_leave_background()


## Loads a catalog and rebuilds the pool from its config: start-up, and tests
## that need sounds of their own. Stops whatever sounds. A missing catalog or
## any problem in it → push_error; what is valid still plays.
func use_catalog(catalog: AudioCatalog) -> void:
	stop_all()
	_catalog = catalog
	_config = null if catalog == null else catalog.config
	if catalog == null:
		push_error("AudioManager: no audio catalog; nothing will sound.")
	else:
		for problem: String in catalog.build_index():
			push_error("AudioManager: %s." % problem)
	_crossfade = MusicCrossfade.new(0.0 if _config == null else _config.music_fade_s)
	_build_pool(0 if _config == null else _config.sfx_voices)


## Non-positional one-shot on its sound's bus (R-023-01, R-023-05). Unknown id
## or a positional sound → push_error, nothing plays (R-023-03).
func play_sfx(sound_id: StringName) -> void:
	var sound: SoundData = get_sound(sound_id)
	if sound == null:
		return
	if sound.positional:
		push_error("AudioManager: '%s' is positional; play it with play_sfx_at()." % sound_id)
		return
	_play(sound, Vector3.INF)


## Positional one-shot at world_position, heard from the current listener
## (R-023-29). Unknown id or a non-positional sound → push_error, nothing plays.
func play_sfx_at(sound_id: StringName, world_position: Vector3) -> void:
	var sound: SoundData = get_sound(sound_id)
	if sound == null:
		return
	if not sound.positional:
		push_error("AudioManager: '%s' is not positional; play it with play_sfx()." % sound_id)
		return
	_play(sound, world_position)


## Same track → nothing; another → crossfade; &"" → fade to silence (R-023-07).
## Unknown id → push_error and the music does not change (R-023-03).
func play_music(track_id: StringName) -> void:
	if not track_id.is_empty() and (_catalog == null or not _catalog.has_track(track_id)):
		push_error("AudioManager: unknown music track '%s'; the music does not change." % track_id)
		return
	var change: MusicCrossfade.Change = _crossfade.request(track_id)
	if change == MusicCrossfade.Change.CROSSFADE or change == MusicCrossfade.Change.FADE_OUT:
		_incoming_player = 1 - _incoming_player
	if change == MusicCrossfade.Change.FADE_OUT:
		# The track it drops (plan D13) stops at once.
		_music_players[_incoming_player].stop()
	if change == MusicCrossfade.Change.FADE_IN or change == MusicCrossfade.Change.CROSSFADE:
		_start_track(_music_players[_incoming_player], _catalog.get_track(track_id))
	_apply_music_gains()


## Advances the music fade; _process calls it, tests call it with a fixed delta (P13).
func advance_fade(delta: float) -> void:
	_crossfade.advance(delta)
	_apply_music_gains()


## Pauses (true) or resumes (false) every voice of a world sound (R-023-30);
## music and the sounds with plays_while_frozen go on. A world sound asked for
## while paused does not play (plan D6).
func set_world_paused(paused: bool) -> void:
	_world_paused = paused
	for voice: int in _voice_busy.size():
		if _voice_busy[voice] and not _voice_sounds[voice].plays_while_frozen:
			_flat_players[voice].stream_paused = paused
			_spatial_players[voice].stream_paused = paused


## Stops at once every voice of a world sound (R-023-31).
func stop_world_sounds() -> void:
	for voice: int in _voice_busy.size():
		if _voice_busy[voice] and not _voice_sounds[voice].plays_while_frozen:
			_stop_voice(voice)


## For LoopingSound and EnemyVoice. Unknown id → push_error and null (R-023-03).
func get_sound(sound_id: StringName) -> SoundData:
	if _catalog == null or not _catalog.has_sound(sound_id):
		push_error("AudioManager: unknown sound '%s'; nothing plays." % sound_id)
		return null
	return _catalog.get_sound(sound_id)


## null when no catalog is loaded (already reported).
func get_config() -> AudioConfigData:
	return _config


## For tests: the ids of the busy voices, in start order.
func get_playing_sfx() -> Array[StringName]:
	var ids: Array[StringName] = []
	for voice: int in _busy_voices_in_start_order():
		ids.append(_voice_sounds[voice].id)
	return ids


## For tests: where the latest one-shot of sound_id plays; Vector3.INF if none
## or not positional.
func get_sfx_position(sound_id: StringName) -> Vector3:
	var voice: int = _latest_voice_of(sound_id)
	if voice == AudioRules.NO_VOICE or not _voice_sounds[voice].positional:
		return Vector3.INF
	return _spatial_players[voice].global_position


## For tests: the player of the latest one-shot of sound_id, null if none.
func get_sfx_player(sound_id: StringName) -> Node:
	var voice: int = _latest_voice_of(sound_id)
	if voice == AudioRules.NO_VOICE:
		return null
	return _spatial_players[voice] if _voice_sounds[voice].positional else _flat_players[voice]


## For tests: the player of the incoming music track and the one fading out.
func get_music_players() -> Array[AudioStreamPlayer]:
	return [_music_players[_incoming_player], _music_players[1 - _incoming_player]]


## The track asked for last; &"" in silence.
func get_current_track() -> StringName:
	return _crossfade.get_track()


## Stops every voice and the music at once, and lifts the world pause: start-up
## of a catalog and tests.
func stop_all() -> void:
	for voice: int in _voice_busy.size():
		_stop_voice(voice)
	for player: AudioStreamPlayer in _music_players:
		player.stop()
	_world_paused = false
	_crossfade = MusicCrossfade.new(0.0 if _config == null else _config.music_fade_s)


func _build_pool(size: int) -> void:
	for player: AudioStreamPlayer in _flat_players:
		player.queue_free()
	for player: AudioStreamPlayer3D in _spatial_players:
		player.queue_free()
	_flat_players.clear()
	_spatial_players.clear()
	_voice_sounds.clear()
	_voice_busy.clear()
	_voice_started_at.clear()
	for voice: int in size:
		var flat: AudioStreamPlayer = AudioStreamPlayer.new()
		var spatial: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		add_child(flat)
		add_child(spatial)
		flat.finished.connect(_on_voice_finished.bind(voice))
		spatial.finished.connect(_on_voice_finished.bind(voice))
		_flat_players.append(flat)
		_spatial_players.append(spatial)
		_voice_sounds.append(null)
		_voice_busy.append(false)
		_voice_started_at.append(0)


## Plays sound on a voice of the pool; world_position is only for a positional sound.
func _play(sound: SoundData, world_position: Vector3) -> void:
	if sound.stream == null:
		push_error("AudioManager: '%s' has no stream; nothing plays." % sound.id)
		return
	if _world_paused and not sound.plays_while_frozen:
		return
	var voice: int = AudioRules.pick_voice(_voice_busy, _voice_started_at)
	if voice == AudioRules.NO_VOICE:
		push_error("AudioManager: the pool has no voices; '%s' does not play." % sound.id)
		return
	_stop_voice(voice)
	if sound.positional:
		var spatial: AudioStreamPlayer3D = _spatial_players[voice]
		SoundPlayerSetup.configure_spatial(spatial, sound, _config.positional_max_distance_m)
		spatial.global_position = world_position
		spatial.play()
	else:
		SoundPlayerSetup.configure_flat(_flat_players[voice], sound)
		_flat_players[voice].play()
	_voice_sounds[voice] = sound
	_voice_busy[voice] = true
	_voice_started_at[voice] = _next_stamp
	_next_stamp += 1


func _stop_voice(voice: int) -> void:
	_flat_players[voice].stop()
	_spatial_players[voice].stop()
	_flat_players[voice].stream_paused = false
	_spatial_players[voice].stream_paused = false
	_voice_busy[voice] = false
	_voice_sounds[voice] = null


func _on_voice_finished(voice: int) -> void:
	_voice_busy[voice] = false
	_voice_sounds[voice] = null


func _busy_voices_in_start_order() -> Array[int]:
	var voices: Array[int] = []
	for voice: int in _voice_busy.size():
		if _voice_busy[voice]:
			voices.append(voice)
	voices.sort_custom(func(a: int, b: int) -> bool: return _voice_started_at[a] < _voice_started_at[b])
	return voices


func _latest_voice_of(sound_id: StringName) -> int:
	var latest: int = AudioRules.NO_VOICE
	for voice: int in _busy_voices_in_start_order():
		if _voice_sounds[voice].id == sound_id:
			latest = voice
	return latest


func _start_track(player: AudioStreamPlayer, track: MusicTrackData) -> void:
	player.stop()
	player.stream = track.stream
	player.bus = track.bus
	player.play()


## Each player's volume is its track's mix plus the fade gain; a finished fade
## out stops its player.
func _apply_music_gains() -> void:
	var incoming: AudioStreamPlayer = _music_players[_incoming_player]
	var outgoing: AudioStreamPlayer = _music_players[1 - _incoming_player]
	incoming.volume_db = _track_db(_crossfade.get_track(), _crossfade.get_incoming_gain())
	outgoing.volume_db = _track_db(_crossfade.get_outgoing_track(), _crossfade.get_outgoing_gain())
	if _crossfade.is_outgoing_done() and outgoing.playing:
		outgoing.stop()


func _track_db(track_id: StringName, gain: float) -> float:
	if track_id.is_empty() or gain <= 0.0 or _catalog == null or not _catalog.has_track(track_id):
		return SILENT_DB
	return _catalog.get_track(track_id).volume_db + linear_to_db(gain)


## Silences the game without stopping anything, and remembers whether Master was
## already muted (the Options 0 %), once per stay in the background (plan D3).
func _enter_background() -> void:
	if _backgrounded:
		return
	_backgrounded = true
	var master: int = AudioServer.get_bus_index(DeviceSettings.BUS_MASTER)
	_master_was_muted = AudioServer.is_bus_mute(master)
	AudioServer.set_bus_mute(master, true)


func _leave_background() -> void:
	if not _backgrounded:
		return
	_backgrounded = false
	AudioServer.set_bus_mute(AudioServer.get_bus_index(DeviceSettings.BUS_MASTER), _master_was_muted)
