class_name SoundPlayerSetup
extends RefCounted
## Sets up an audio player from a SoundData (spec 023): stream, bus and mix,
## and for a 3D player its attenuation (plan D17) and the maximum distance of
## BALANCE §11 (R-023-29). AudioManager's pool and LoopingSound share it.


static func configure_flat(player: AudioStreamPlayer, sound: SoundData) -> void:
	player.stream = sound.stream
	player.bus = sound.bus
	player.volume_db = sound.volume_db


static func configure_spatial(player: AudioStreamPlayer3D, sound: SoundData, max_distance_m: float) -> void:
	player.stream = sound.stream
	player.bus = sound.bus
	player.volume_db = sound.volume_db
	player.unit_size = sound.unit_size_m
	player.max_distance = max_distance_m
