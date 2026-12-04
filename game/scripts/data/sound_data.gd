class_name SoundData
extends Resource
## One sound effect of the audio catalog (spec 023, R-023-02): code names it by
## id, never by file path.

@export var id: StringName
@export var stream: AudioStream
## DeviceSettings.BUS_SFX for every sound, so the Options volume applies (R-023-05).
@export var bus: StringName
## Mix level of this sound; not balance (BALANCE §11, "Audio"): tuned by ear.
@export var volume_db: float = 0.0
## Played with AudioManager.play_sfx_at or as a 3D loop (spec 023 §3, "Posicional").
@export var positional: bool = false
## Mix of a positional sound: AudioStreamPlayer3D.unit_size (plan 023 D17). Not
## balance: tuned by ear like volume_db.
@export var unit_size_m: float = 3.0
## Interface sounds and the sounds of a fact that freezes the world: never
## paused nor stopped with the world (plan 023 D6).
@export var plays_while_frozen: bool = false
