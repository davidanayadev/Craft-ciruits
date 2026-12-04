class_name MusicTrackData
extends Resource
## One music track of the audio catalog (spec 023, R-023-02).

@export var id: StringName
## An AudioStreamOggVorbis imported with loop = true, so it loops with no gap (R-023-08).
@export var stream: AudioStream
## DeviceSettings.BUS_MUSIC, so the Options volume applies (R-023-05).
@export var bus: StringName
## Mix level of this track; not balance (BALANCE §11, "Audio").
@export var volume_db: float = 0.0
