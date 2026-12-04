class_name MusicCrossfade
extends RefCounted
## Which music track plays and the linear gains of its fade (spec 023,
## R-023-07). Two tracks at most: the incoming one and the one fading out (plan
## D13). Pure: AudioManager applies the gains to its two players (P3, P13).

enum Change { NONE, FADE_IN, CROSSFADE, FADE_OUT }

var _fade_s: float
var _track: StringName = &""
var _incoming_gain: float = 0.0
var _outgoing_track: StringName = &""
var _outgoing_gain: float = 0.0


## fade_s <= 0 makes every change instant.
func _init(fade_s: float) -> void:
	_fade_s = fade_s


## What a play_music(track_id) must do; &"" asks for silence. The track already
## incoming → NONE. A request during a fade: the incoming track becomes the
## outgoing one from its current gain and the older outgoing one is dropped.
## From silence the new track fades in and a track still fading out goes on.
func request(track_id: StringName) -> Change:
	if track_id == _track:
		return Change.NONE
	var change: Change = _change_for(track_id)
	# From silence a track still fading out keeps fading: there is nothing newer to drop it for.
	if _track != &"":
		_outgoing_track = _track
		_outgoing_gain = _incoming_gain
	_track = track_id
	_incoming_gain = 0.0
	if _fade_s <= 0.0:
		advance(0.0)
	return change


## Moves both gains by delta / fade_s, clamped to 0..1.
func advance(delta: float) -> void:
	var step: float = 1.0 if _fade_s <= 0.0 else delta / _fade_s
	if _track != &"":
		_incoming_gain = minf(_incoming_gain + step, 1.0)
	_outgoing_gain = maxf(_outgoing_gain - step, 0.0)


## The incoming (or current) track; &"" in silence.
func get_track() -> StringName:
	return _track


## The track fading out, or the last one that faded; &"" when none.
func get_outgoing_track() -> StringName:
	return _outgoing_track


func get_incoming_gain() -> float:
	return _incoming_gain


func get_outgoing_gain() -> float:
	return _outgoing_gain


func is_outgoing_done() -> bool:
	return _outgoing_track == &"" or _outgoing_gain <= 0.0


func _change_for(track_id: StringName) -> Change:
	if track_id == &"":
		return Change.FADE_OUT
	if _track == &"":
		return Change.FADE_IN
	return Change.CROSSFADE
