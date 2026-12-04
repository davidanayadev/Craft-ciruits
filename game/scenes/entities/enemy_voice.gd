class_name EnemyVoice
extends Node3D
## The voice of one enemy (spec 023): its groan at random intervals drawn from
## an RNG it is given (R-023-28) and its death sound at its position
## (R-023-16), both through AudioManager's pool. It has no player of its own:
## the enemy leaves the tree when it goes back to its ObjectPool (plan D10). It
## lives under World, so it stops counting while World is frozen.

## Its died ends the groans and sounds the death.
@export var health: HealthComponent

var _data: EnemyData = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _seconds_to_groan: float = 0.0
var _active: bool = false


func _ready() -> void:
	set_process(false)
	if health == null:
		push_error("EnemyVoice '%s': health must be assigned." % name)
		return
	# Connected before the enemy's own handler (children are ready first), so
	# the death sounds before the enemy goes back to its pool.
	health.died.connect(_on_died)


func _process(delta: float) -> void:
	advance(delta)


## A new life: groans of data.idle_sound_id (none if empty), the first one an
## interval after now, drawn from an RNG seeded with voice_seed.
func start(data: EnemyData, voice_seed: int) -> void:
	if data == null:
		push_error("EnemyVoice '%s': start() needs an EnemyData." % name)
		return
	_data = data
	_rng.seed = voice_seed
	_active = true
	var groans: bool = not data.idle_sound_id.is_empty()
	if groans:
		_seconds_to_groan = _next_interval_s()
	set_process(groans)


func stop() -> void:
	_active = false
	set_process(false)


## Counts down to the next groan; _process calls it, tests call it with a fixed delta (P13).
func advance(delta: float) -> void:
	if not _active or _data.idle_sound_id.is_empty():
		return
	_seconds_to_groan -= delta
	if _seconds_to_groan > 0.0:
		return
	AudioManager.play_sfx_at(_data.idle_sound_id, global_position)
	_seconds_to_groan = _next_interval_s()


func _next_interval_s() -> float:
	var config: AudioConfigData = AudioManager.get_config()
	if config == null:
		return INF
	return AudioRules.next_groan_interval_s(_rng, config.groan_interval_min_s, config.groan_interval_max_s)


func _on_died() -> void:
	if not _active:
		return
	stop()
	if not _data.death_sound_id.is_empty():
		AudioManager.play_sfx_at(_data.death_sound_id, global_position)
