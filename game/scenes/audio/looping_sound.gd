class_name LoopingSound
extends Node3D
## A looping sound of the catalog with its own player (spec 023, plan D8): the
## wind of a zone (non-positional) or the hum of a generator (positional, at
## this node). It lives in its scene, so it goes with it when the zone unloads
## (R-023-31), and it pauses with World itself: a player started inside a
## frozen branch would not pause, so it waits for the thaw (plan §7, V1).

@export var sound_id: StringName
## The zone's wind starts in _ready; the generator's hum waits for start().
@export var autostart: bool = true

var _flat: AudioStreamPlayer = null
var _spatial: AudioStreamPlayer3D = null
## start() was asked for and stop() was not.
var _wanted: bool = false


func _ready() -> void:
	_create_player()
	if autostart:
		start()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_set_paused(true)
	elif what == NOTIFICATION_UNPAUSED and _wanted:
		if _is_player_playing():
			_set_paused(false)
		else:
			_play()


## Plays the loop now, or when its branch thaws.
func start() -> void:
	_wanted = true
	if can_process():
		_play()


func stop() -> void:
	_wanted = false
	if _flat != null:
		_flat.stop()
	if _spatial != null:
		_spatial.stop()


## Sounding: started, not stopped and not paused with World.
func is_playing() -> bool:
	if not _is_player_playing():
		return false
	return not (_flat.stream_paused if _flat != null else _spatial.stream_paused)


## A sound that cannot play (unknown id, no stream) is reported and stays silent (R-023-36).
func _create_player() -> void:
	var sound: SoundData = AudioManager.get_sound(sound_id)
	if sound == null:
		return
	if sound.stream == null:
		push_error("LoopingSound '%s': '%s' has no stream; it stays silent." % [name, sound_id])
		return
	if sound.positional:
		_spatial = AudioStreamPlayer3D.new()
		SoundPlayerSetup.configure_spatial(_spatial, sound, _max_distance_m())
		add_child(_spatial)
	else:
		_flat = AudioStreamPlayer.new()
		SoundPlayerSetup.configure_flat(_flat, sound)
		add_child(_flat)


func _max_distance_m() -> float:
	var config: AudioConfigData = AudioManager.get_config()
	return 0.0 if config == null else config.positional_max_distance_m


func _play() -> void:
	if _flat != null:
		_flat.play()
	if _spatial != null:
		_spatial.play()


func _is_player_playing() -> bool:
	if _flat != null:
		return _flat.playing
	return _spatial != null and _spatial.playing


func _set_paused(paused: bool) -> void:
	if _flat != null:
		_flat.stream_paused = paused
	if _spatial != null:
		_spatial.stream_paused = paused
