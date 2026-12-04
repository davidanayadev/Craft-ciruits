extends GutTest
## EnemyVoice (spec 023): the death sound of each enemy's data at its position
## (R-023-16) and the groans of a zombie at seeded random intervals that stop
## with its death (R-023-28). A test catalog with a generated stream keeps the
## voices deterministic; time advances by hand through advance() (P13).

const REAL_CATALOG_PATH := "res://resources/audio/audio_catalog.tres"
const ZOMBIE_SCENE := preload("res://scenes/entities/zombie.tscn")
const HOSTILE_ROBOT_SCENE := preload("res://scenes/entities/hostile_robot.tscn")
const SLOW_PATH := "res://resources/enemies/zombie_slow.tres"
const HOSTILE_PATH := "res://resources/enemies/hostile_robot_basic.tres"
const HOME := Vector3(6.0, 0.0, -3.0)
const BRAIN_SEED := 11
const DROP_SEED := 22
const GROAN_MIN_S := 6.0
const GROAN_MAX_S := 12.0
const STEP_S := 0.25


func before_each() -> void:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 44100
	var data: PackedByteArray = PackedByteArray()
	data.resize(44100 * 2 * 60)
	stream.data = data
	var catalog: AudioCatalog = AudioCatalog.new()
	for id: StringName in [AudioIds.ZOMBIE_GROAN, AudioIds.ZOMBIE_DEATH, AudioIds.MACHINE_DEATH]:
		var sound: SoundData = SoundData.new()
		sound.id = id
		sound.stream = stream
		sound.bus = DeviceSettings.BUS_SFX
		sound.positional = true
		catalog.sounds.append(sound)
	catalog.config = AudioConfigData.new()
	catalog.config.sfx_voices = 32
	catalog.config.groan_interval_min_s = GROAN_MIN_S
	catalog.config.groan_interval_max_s = GROAN_MAX_S
	catalog.config.positional_max_distance_m = 20.0
	AudioManager.use_catalog(catalog)


func after_each() -> void:
	AudioManager.use_catalog(load(REAL_CATALOG_PATH) as AudioCatalog)


func _enemy(scene: PackedScene, data_path: String, brain_seed: int = BRAIN_SEED) -> Enemy:
	var enemy: Enemy = scene.instantiate() as Enemy
	add_child_autofree(enemy)
	enemy.activate(load(data_path) as EnemyData, HOME, brain_seed, DROP_SEED)
	enemy.set_physics_process(false)
	return enemy


func _voice(enemy: Enemy) -> EnemyVoice:
	return enemy.get_node("%EnemyVoice") as EnemyVoice


func _count(id: StringName) -> int:
	return AudioManager.get_playing_sfx().count(id)


## The seconds at which the voice groans over total_s, advanced by STEP_S.
func _groan_times(voice: EnemyVoice, total_s: float) -> Array[float]:
	var times: Array[float] = []
	var elapsed: float = 0.0
	while elapsed < total_s:
		var before: int = _count(AudioIds.ZOMBIE_GROAN)
		voice.advance(STEP_S)
		elapsed += STEP_S
		if _count(AudioIds.ZOMBIE_GROAN) > before:
			times.append(elapsed)
	return times


func test_r_023_16_death_sound_of_enemy_data_at_position() -> void:
	var zombie: Enemy = _enemy(ZOMBIE_SCENE, SLOW_PATH)
	zombie.get_health().take_damage(zombie.get_health().get_maximum())
	assert_eq(_count(AudioIds.ZOMBIE_DEATH), 1, "the zombie's death sounds once")
	assert_eq(AudioManager.get_sfx_position(AudioIds.ZOMBIE_DEATH), HOME, "where it died")
	var robot: Enemy = _enemy(HOSTILE_ROBOT_SCENE, HOSTILE_PATH)
	robot.get_health().take_damage(robot.get_health().get_maximum())
	assert_eq(_count(AudioIds.MACHINE_DEATH), 1, "the hostile robot sounds as a machine")


func test_r_023_28_groans_repeat_and_stop_on_death() -> void:
	var zombie: Enemy = _enemy(ZOMBIE_SCENE, SLOW_PATH)
	var times: Array[float] = _groan_times(_voice(zombie), GROAN_MAX_S * 3.0)
	assert_gte(times.size(), 3, "it groans again and again: %s" % [times])
	var previous: float = 0.0
	for time: float in times:
		assert_between(time - previous, GROAN_MIN_S, GROAN_MAX_S + STEP_S, "each interval inside the range")
		previous = time
	zombie.get_health().take_damage(zombie.get_health().get_maximum())
	assert_eq(_groan_times(_voice(zombie), GROAN_MAX_S * 2.0).size(), 0, "a dead zombie never groans")


func test_r_023_28_groan_plays_at_the_zombie() -> void:
	var zombie: Enemy = _enemy(ZOMBIE_SCENE, SLOW_PATH)
	_groan_times(_voice(zombie), GROAN_MAX_S)
	assert_eq(AudioManager.get_sfx_position(AudioIds.ZOMBIE_GROAN), HOME, "positional, at the zombie")


func test_r_023_28_hostile_robot_never_groans() -> void:
	var robot: Enemy = _enemy(HOSTILE_ROBOT_SCENE, HOSTILE_PATH)
	_groan_times(_voice(robot), GROAN_MAX_S * 3.0)
	assert_eq(AudioManager.get_playing_sfx(), [] as Array[StringName], "no idle sound in its data")


func test_r_023_28_same_seed_same_intervals() -> void:
	var first: Array[float] = _groan_times(_voice(_enemy(ZOMBIE_SCENE, SLOW_PATH)), GROAN_MAX_S * 4.0)
	AudioManager.stop_all()
	var second: Array[float] = _groan_times(_voice(_enemy(ZOMBIE_SCENE, SLOW_PATH)), GROAN_MAX_S * 4.0)
	assert_eq(first, second, "the same brain seed groans at the same times")
	AudioManager.stop_all()
	var other: Array[float] = _groan_times(_voice(_enemy(ZOMBIE_SCENE, SLOW_PATH, BRAIN_SEED + 1)), GROAN_MAX_S * 4.0)
	assert_ne(first, other, "another seed, other times")


func test_r_023_28_frozen_world_stops_the_count() -> void:
	var world: Node3D = Node3D.new()
	add_child_autofree(world)
	var zombie: Enemy = ZOMBIE_SCENE.instantiate() as Enemy
	world.add_child(zombie)
	zombie.activate(load(SLOW_PATH) as EnemyData, HOME, BRAIN_SEED, DROP_SEED)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	assert_false(_voice(zombie).can_process(), "the voice does not count while World is frozen")
