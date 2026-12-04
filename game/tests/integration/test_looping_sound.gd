extends GutTest
## LoopingSound (spec 023): the wind of each zone (R-023-26), the hum of a placed
## generator and not of its preview (R-023-27), the pause with a frozen World
## (R-023-30, plan V1) and nothing left after the zone goes (R-023-31).

const REAL_CATALOG_PATH := "res://resources/audio/audio_catalog.tres"
const BASE_SCENE := preload("res://scenes/base/base.tscn")
const GREEN_ZONE_SCENE := preload("res://scenes/farm_zone/farm_zone_green.tscn")
const GENERATOR_SCENE := preload("res://scenes/base/wind_generator.tscn")
const LOOP_FLAT := &"test_loop_flat"
const LOOP_SPATIAL := &"test_loop_spatial"


func after_each() -> void:
	AudioManager.use_catalog(load(REAL_CATALOG_PATH) as AudioCatalog)


## A catalog with a flat and a positional loop of a generated stream, longer than the test.
func _use_test_catalog() -> void:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 44100
	var data: PackedByteArray = PackedByteArray()
	data.resize(44100 * 2 * 60)
	stream.data = data
	var catalog: AudioCatalog = AudioCatalog.new()
	for id: StringName in [LOOP_FLAT, LOOP_SPATIAL]:
		var sound: SoundData = SoundData.new()
		sound.id = id
		sound.stream = stream
		sound.bus = DeviceSettings.BUS_SFX
		sound.positional = id == LOOP_SPATIAL
		catalog.sounds.append(sound)
	catalog.config = AudioConfigData.new()
	catalog.config.sfx_voices = 1
	catalog.config.positional_max_distance_m = 20.0
	AudioManager.use_catalog(catalog)


func _loop(sound_id: StringName, autostart: bool) -> LoopingSound:
	var loop: LoopingSound = LoopingSound.new()
	loop.sound_id = sound_id
	loop.autostart = autostart
	return loop


func _wind_of(zone: Node) -> LoopingSound:
	return zone.get_node_or_null("%AmbientWind") as LoopingSound


func test_r_023_26_each_zone_has_wind_playing() -> void:
	for scene: PackedScene in [BASE_SCENE, GREEN_ZONE_SCENE]:
		var zone: Node = scene.instantiate()
		add_child_autofree(zone)
		var wind: LoopingSound = _wind_of(zone)
		assert_not_null(wind, "%s has its %%AmbientWind" % zone.name)
		if wind != null:
			assert_eq(wind.sound_id, AudioIds.AMBIENT_WIND, "%s plays the wind" % zone.name)
			assert_true(wind.is_playing(), "%s: the wind loops while the zone is loaded" % zone.name)


func test_r_023_26_wind_gone_after_unload() -> void:
	var zone: Node = BASE_SCENE.instantiate()
	add_child(zone)
	var players: Array[Node] = _wind_of(zone).find_children("*", "AudioStreamPlayer", true, false)
	assert_eq(players.size(), 1, "the wind has one player")
	zone.free()
	assert_false(is_instance_valid(players[0]), "the wind's player goes with the zone")


func test_r_023_27_placed_generator_hums() -> void:
	var generator: WindGenerator = GENERATOR_SCENE.instantiate() as WindGenerator
	add_child_autofree(generator)
	var hum: LoopingSound = generator.get_node("%Hum") as LoopingSound
	assert_eq(hum.sound_id, AudioIds.GENERATOR_HUM, "the generator's loop")
	assert_false(hum.is_playing(), "silent until it is bound")
	var state: WindGeneratorComponent = autofree(WindGeneratorComponent.new())
	generator.bind_state(state, GameManager.get_time_service())
	assert_true(hum.is_playing(), "a placed generator hums")


func test_r_023_27_preview_does_not_hum() -> void:
	var preview: WindGenerator = GENERATOR_SCENE.instantiate() as WindGenerator
	add_child_autofree(preview)
	await wait_physics_frames(2)
	assert_false((preview.get_node("%Hum") as LoopingSound).is_playing(), "the placement preview is silent")


func test_r_023_30_loop_pauses_with_world() -> void:
	_use_test_catalog()
	for sound_id: StringName in [LOOP_FLAT, LOOP_SPATIAL]:
		var world: Node3D = Node3D.new()
		add_child_autofree(world)
		var loop: LoopingSound = _loop(sound_id, true)
		world.add_child(loop)
		await wait_physics_frames(2)
		assert_true(loop.is_playing(), "%s plays" % sound_id)
		world.process_mode = Node.PROCESS_MODE_DISABLED
		assert_false(loop.is_playing(), "%s pauses with World" % sound_id)
		world.process_mode = Node.PROCESS_MODE_INHERIT
		await wait_physics_frames(2)
		assert_true(loop.is_playing(), "%s goes on when it thaws" % sound_id)


func test_r_023_30_loop_started_while_frozen_waits() -> void:
	_use_test_catalog()
	for sound_id: StringName in [LOOP_FLAT, LOOP_SPATIAL]:
		var world: Node3D = Node3D.new()
		world.process_mode = Node.PROCESS_MODE_DISABLED
		add_child_autofree(world)
		var loop: LoopingSound = _loop(sound_id, true)
		world.add_child(loop)
		await wait_physics_frames(2)
		assert_false(loop.is_playing(), "%s waits while the zone loads frozen" % sound_id)
		world.process_mode = Node.PROCESS_MODE_INHERIT
		await wait_physics_frames(2)
		assert_true(loop.is_playing(), "%s plays when World thaws" % sound_id)


func test_r_023_30_stopped_loop_stays_stopped_on_thaw() -> void:
	_use_test_catalog()
	var world: Node3D = Node3D.new()
	add_child_autofree(world)
	var loop: LoopingSound = _loop(LOOP_FLAT, true)
	world.add_child(loop)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	loop.stop()
	world.process_mode = Node.PROCESS_MODE_INHERIT
	assert_false(loop.is_playing(), "a stopped loop does not come back")
