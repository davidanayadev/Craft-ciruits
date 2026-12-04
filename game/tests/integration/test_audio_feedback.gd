extends GutTest
## AudioFeedback (spec 023): what the local robot, the EventBus and the zone
## loader turn into sounds and music. Covers R-023-10 to R-023-15, R-023-17 to
## R-023-23, R-023-31 and R-023-34.
## The catalog is a copy of the real one (same ids, same positional and
## plays_while_frozen flags) with a generated stream longer than any test and
## enough voices that nothing is evicted, so no test depends on the length or
## the mix of the placeholder files. Light tests use a bare AudioFeedback with a
## robot and a loader that never travels; the ones about zones, the pause and
## loading a World start the real Main. Facts are emitted through the real
## paths when cheap and by hand otherwise.

const MAIN_SCENE := preload("res://scenes/main.tscn")
const ROBOT_SCENE := preload("res://scenes/entities/robot.tscn")
const REAL_CATALOG_PATH := "res://resources/audio/audio_catalog.tres"
const WORLD_PATH := "res://tests/fixtures/saves/world_v1.json"
const PROFILE_PATH := "res://tests/fixtures/saves/profile_v1.json"
const WORLD_ID := "0f1e2d3c4b5a69788796a5b4c3d2e1f0"
const PLAYER_UID := "a1b2c3d4e5f60718293a4b5c6d7e8f90"
const CRAFT_RECIPE_PATH := "res://resources/recipes/basic_arms.tres"
const GREEN_ZONE_ID := Vector2i(0, 0)
const TRAVEL_TIMEOUT_S := 10.0
const TEST_VOICES := 32
const STREAM_SECONDS := 60
const SAVED_XP := 2000
const SAVED_BATTERY := 15.0
const ONE_FRAME_S := 0.016
const HIT_POSITION_A := Vector3(3.0, 0.0, -4.0)
const HIT_POSITION_B := Vector3(-6.0, 0.0, 2.0)
const HUGE_WEAR := 100000.0
const ENEMY_HP := 20
const OTHER_UID := "ffffffffffffffffffffffffffffffff"

var _stream: AudioStreamWAV
var _robot: Robot
var _feedback: AudioFeedback
var _loader: ZoneLoader
var _main: Main


func before_all() -> void:
	_stream = AudioStreamWAV.new()
	_stream.format = AudioStreamWAV.FORMAT_16_BITS
	_stream.mix_rate = 44100
	var data: PackedByteArray = PackedByteArray()
	data.resize(44100 * 2 * STREAM_SECONDS)
	_stream.data = data


func before_each() -> void:
	GameManager.clear_visit_counts()
	SaveTestSupport.reset()
	AudioManager.use_catalog(_full_catalog())
	AudioManager.stop_all()


func after_each() -> void:
	GameManager.clear_visit_counts()
	SaveTestSupport.reset()
	AudioManager.use_catalog(load(REAL_CATALOG_PATH) as AudioCatalog)


# --- Setups ---------------------------------------------------------------------


func _full_catalog() -> AudioCatalog:
	var real: AudioCatalog = load(REAL_CATALOG_PATH) as AudioCatalog
	var catalog: AudioCatalog = AudioCatalog.new()
	for sound: SoundData in real.sounds:
		var copy: SoundData = sound.duplicate() as SoundData
		copy.stream = _stream
		catalog.sounds.append(copy)
	for track: MusicTrackData in real.tracks:
		var copy: MusicTrackData = track.duplicate() as MusicTrackData
		copy.stream = _stream
		catalog.tracks.append(copy)
	var config: AudioConfigData = real.config.duplicate() as AudioConfigData
	config.sfx_voices = TEST_VOICES
	catalog.config = config
	return catalog


func _new_robot() -> Robot:
	var robot: Robot = ROBOT_SCENE.instantiate() as Robot
	add_child_autofree(robot)
	# Nothing moves, drains or ticks unless the test makes it.
	robot.set_physics_process(false)
	return robot


## A bare AudioFeedback bound to a robot and a loader that never travels.
func _bare() -> void:
	_robot = _new_robot()
	_loader = ZoneLoader.new()
	add_child_autofree(_loader)
	_feedback = AudioFeedback.new()
	add_child_autofree(_feedback)
	_feedback.set_physics_process(false)
	_feedback.bind(_robot, _loader)


## The real Main on a new World, ready in the base.
func _start_main() -> void:
	SaveTestSupport.start_world()
	_main = MAIN_SCENE.instantiate() as Main
	add_child_autofree(_main)
	await _arrive()


func _arrive() -> void:
	var loader: ZoneLoader = _main_loader()
	if loader.is_travelling():
		await wait_for_signal(loader.travel_finished, TRAVEL_TIMEOUT_S)


func _main_loader() -> ZoneLoader:
	return _main.get_node("%ZoneLoader") as ZoneLoader


func _main_robot() -> Robot:
	return _main.get_node("%Robot") as Robot


func _count(sound_id: StringName) -> int:
	return AudioManager.get_playing_sfx().count(sound_id)


func _base_id() -> Vector2i:
	return DataRegistry.get_base_zone().zone_id


func _hurtbox_at(where: Vector3) -> HurtboxComponent:
	var health: HealthComponent = HealthComponent.new()
	add_child_autofree(health)
	health.reset(ENEMY_HP)
	var hurtbox: HurtboxComponent = HurtboxComponent.new()
	hurtbox.health = health
	hurtbox.position = where
	add_child_autofree(hurtbox)
	return hurtbox


# --- R-023-10 .. R-023-12: music ------------------------------------------------


func test_r_023_10_track_by_zone_kind() -> void:
	_bare()
	EventBus.zone_changed.emit(_base_id())
	assert_eq(AudioManager.get_current_track(), AudioIds.TRACK_BASE, "the base sounds its track")
	assert_true(AudioManager.get_music_players()[0].playing, "and it plays")
	EventBus.zone_changed.emit(GREEN_ZONE_ID)
	assert_eq(AudioManager.get_current_track(), AudioIds.TRACK_FARM, "a farm zone sounds the farm track")


func test_r_023_10_track_kept_during_loading() -> void:
	await _start_main()
	assert_eq(AudioManager.get_current_track(), AudioIds.TRACK_BASE, "the base track plays in the base")
	_main_loader().travel_to(GREEN_ZONE_ID)
	assert_true(_main_loader().is_travelling(), "the travel is loading")
	assert_eq(AudioManager.get_current_track(), AudioIds.TRACK_BASE, "the previous track goes on while loading")
	await wait_for_signal(_main_loader().travel_finished, TRAVEL_TIMEOUT_S)
	assert_eq(AudioManager.get_current_track(), AudioIds.TRACK_FARM, "the farm track once the zone is placed")


func test_r_023_11_death_fades_music_respawn_brings_base() -> void:
	_bare()
	EventBus.zone_changed.emit(GREEN_ZONE_ID)
	EventBus.player_died.emit(_robot.player_uid)
	assert_eq(AudioManager.get_current_track(), &"", "the music fades to silence on death")
	AudioManager.advance_fade(AudioManager.get_config().music_fade_s)
	for player: AudioStreamPlayer in AudioManager.get_music_players():
		assert_false(player.playing, "no music after the fade")
	EventBus.zone_changed.emit(_base_id())
	assert_eq(AudioManager.get_current_track(), AudioIds.TRACK_BASE, "the respawn in the base brings its track back")


func test_r_023_12_game_menu_keeps_music() -> void:
	await _start_main()
	var hud: Hud = _main.get_node("%Hud") as Hud
	hud.menu_pressed.emit()
	assert_false(_main_robot().can_process(), "the menu froze World")
	assert_eq(AudioManager.get_current_track(), AudioIds.TRACK_BASE, "the track does not change")
	var music: AudioStreamPlayer = AudioManager.get_music_players()[0]
	assert_true(music.playing, "the music plays")
	assert_false(music.stream_paused, "and is not paused")


# --- R-023-13 .. R-023-15: combat -----------------------------------------------


func test_r_023_13_swing_sounds_also_on_miss() -> void:
	_bare()
	_robot.melee.swing_started.emit(1.0)
	assert_eq(_count(AudioIds.ATTACK_SWING), 1, "a swing sounds once")
	assert_eq(_count(AudioIds.HIT_IMPACT), 0, "with no hit there is no impact")
	_robot.melee.swing_started.emit(1.0)
	assert_eq(_count(AudioIds.ATTACK_SWING), 2, "each swing sounds, hit or miss")


func test_r_023_14_hit_impact_at_each_enemy() -> void:
	_bare()
	var first: HurtboxComponent = _hurtbox_at(HIT_POSITION_A)
	var second: HurtboxComponent = _hurtbox_at(HIT_POSITION_B)
	_robot.melee.hit_dealt.emit(first)
	assert_eq(_count(AudioIds.HIT_IMPACT), 1, "one impact for one enemy")
	assert_eq(AudioManager.get_sfx_position(AudioIds.HIT_IMPACT), first.global_position, "at that enemy")
	_robot.melee.hit_dealt.emit(second)
	assert_eq(_count(AudioIds.HIT_IMPACT), 2, "one impact per enemy hit")
	assert_eq(AudioManager.get_sfx_position(AudioIds.HIT_IMPACT), second.global_position, "at the second enemy")


func test_r_023_14_killing_hit_has_no_impact() -> void:
	_bare()
	var survivor: HurtboxComponent = _hurtbox_at(HIT_POSITION_A)
	var killed: HurtboxComponent = _hurtbox_at(HIT_POSITION_B)
	# hit_dealt comes after the damage, as MeleeAttackComponent.apply_impact emits it.
	survivor.receive_attack(ENEMY_HP - 1, OTHER_UID)
	_robot.melee.hit_dealt.emit(survivor)
	killed.receive_attack(ENEMY_HP, OTHER_UID)
	_robot.melee.hit_dealt.emit(killed)
	assert_eq(_count(AudioIds.HIT_IMPACT), 1, "only the enemy that survives sounds as an impact")
	assert_eq(AudioManager.get_sfx_position(AudioIds.HIT_IMPACT), survivor.global_position, "at the survivor")


func test_r_023_15_hit_received_sounds() -> void:
	_bare()
	_robot.receive_hit(5.0, null)
	assert_eq(_count(AudioIds.PLAYER_HURT), 1, "a received hit sounds once")


func test_r_023_15_depleted_robot_hit_is_silent() -> void:
	_bare()
	_robot.battery.consume(_robot.battery.get_maximum())
	AudioManager.stop_all()
	_robot.receive_hit(5.0, null)
	assert_eq(_count(AudioIds.PLAYER_HURT), 0, "a dead robot takes no hit and sounds nothing")


# --- R-023-17 .. R-023-21: facts -------------------------------------------------


func test_r_023_17_player_death_once_local_only() -> void:
	_bare()
	EventBus.player_died.emit(OTHER_UID)
	assert_eq(_count(AudioIds.PLAYER_DEATH), 0, "another player's death is silent")
	EventBus.player_died.emit(_robot.player_uid)
	assert_eq(_count(AudioIds.PLAYER_DEATH), 1, "the local death sounds once")


func test_r_023_18_battery_low() -> void:
	_bare()
	var battery: BatteryComponent = _robot.battery
	var threshold: float = battery.get_maximum() * battery.config.low_threshold_ratio
	battery.consume(battery.get_current() - threshold + 1.0)
	assert_true(battery.is_low(), "the charge is below the threshold")
	assert_eq(_count(AudioIds.BATTERY_LOW), 1, "the warning sounds once")
	battery.consume(1.0)
	assert_eq(_count(AudioIds.BATTERY_LOW), 1, "going lower does not repeat it")


func test_r_023_18_piece_broken() -> void:
	_bare()
	_robot.equipment.apply_hit_wear(HUGE_WEAR)
	assert_eq(_count(AudioIds.PIECE_BROKEN), 1, "a broken piece sounds once")
	assert_eq(_count(AudioIds.LEVEL_UP), 0, "and nothing else")


func test_r_023_18_level_up() -> void:
	_bare()
	var second_level_xp: int = _robot.chassis_levels.xp_required[1]
	_robot.experience.add_xp(second_level_xp)
	assert_eq(_count(AudioIds.LEVEL_UP), 1, "a level up sounds once")
	_robot.experience.add_xp(1)
	assert_eq(_count(AudioIds.LEVEL_UP), 1, "XP without a new level is silent")


func test_r_023_19_sonar_pulse() -> void:
	_bare()
	_robot.request_sonar_pulse()
	assert_eq(_count(AudioIds.SONAR_PULSE), 1, "a pulse sounds once")
	_robot.request_sonar_pulse()
	assert_eq(_count(AudioIds.SONAR_PULSE), 1, "a refused pulse (cooldown) is silent")


func test_r_023_20_craft_repair_build_sound_once() -> void:
	_bare()
	var recipe: RecipeData = load(CRAFT_RECIPE_PATH) as RecipeData
	EventBus.item_crafted.emit(recipe.id, _robot.player_uid)
	assert_eq(_count(AudioIds.CRAFT_SUCCESS), 1, "a craft sounds once")
	AudioManager.stop_all()
	EventBus.piece_repaired.emit("a_piece", _robot.player_uid)
	assert_eq(_count(AudioIds.CRAFT_SUCCESS), 1, "a repair sounds once")
	AudioManager.stop_all()
	EventBus.structure_built.emit("a_structure")
	assert_eq(_count(AudioIds.CRAFT_SUCCESS), 1, "a build sounds once")


func test_r_023_20_other_player_craft_and_repair_silent() -> void:
	_bare()
	var recipe: RecipeData = load(CRAFT_RECIPE_PATH) as RecipeData
	EventBus.item_crafted.emit(recipe.id, OTHER_UID)
	EventBus.piece_repaired.emit("a_piece", OTHER_UID)
	assert_eq(_count(AudioIds.CRAFT_SUCCESS), 0, "what another player makes is silent")


func test_r_023_21_loading_a_world_plays_no_fact_sound() -> void:
	var store: MemorySaveStore = SaveTestSupport.reset()
	store.put("profile", ISaveStore.Copy.MAIN, FileAccess.get_file_as_bytes(PROFILE_PATH))
	store.put("world_" + WORLD_ID, ISaveStore.Copy.MAIN, _world_with_high_xp_low_battery_and_gear())
	_main = MAIN_SCENE.instantiate() as Main
	add_child_autofree(_main)
	await _arrive()
	var robot: Robot = _main_robot()
	assert_eq(robot.player_uid, PLAYER_UID, "the robot is the player of the file")
	assert_eq(robot.experience.get_total(), SAVED_XP, "the high XP loaded")
	assert_true(robot.experience.get_level() > 1, "to a high level")
	assert_true(robot.battery.is_low(), "the low battery loaded")
	assert_not_null(robot.equipment.get_piece(PieceData.SlotType.ARMS), "the equipment loaded")
	assert_eq(_count(AudioIds.LEVEL_UP), 0, "no level up sound")
	assert_eq(_count(AudioIds.BATTERY_LOW), 0, "no low battery sound")
	assert_eq(_count(AudioIds.PIECE_BROKEN), 0, "no broken piece sound")


## The v1 fixture's bytes with the player's XP, battery and equipment changed.
func _world_with_high_xp_low_battery_and_gear() -> PackedByteArray:
	var document: Dictionary = SaveCodec.decode(FileAccess.get_file_as_bytes(WORLD_PATH))
	var players: Dictionary = document["players"]
	var player: Dictionary = players[PLAYER_UID]
	player["experience"] = {"total": SAVED_XP}
	player["battery"] = {"current": SAVED_BATTERY}
	player["equipment"] = {
		"slots":
		{
			"arms": _saved_piece(&"basic_arms", 1, "e1e2e3e4e5e6e7e8e9eaebecedeeef01"),
			"legs": _saved_piece(&"basic_legs", 3, "e1e2e3e4e5e6e7e8e9eaebecedeeef02"),
			"core": _saved_piece(&"basic_core", 5, "e1e2e3e4e5e6e7e8e9eaebecedeeef03"),
		}
	}
	return SaveCodec.encode(document)


func _saved_piece(item_id: StringName, durability: int, uid: String) -> Dictionary:
	return {"item_id": String(item_id), "durability": durability, "uid": uid}


# --- R-023-22: footsteps ---------------------------------------------------------


func test_r_023_22_steps_sound_while_walking() -> void:
	_bare()
	_robot.gait_changed.emit(LocomotionSystem.Gait.WALK)
	_feedback._physics_process(ONE_FRAME_S)
	assert_eq(_count(AudioIds.FOOTSTEP), 1, "the first step sounds as the robot starts to walk")
	_feedback._physics_process(AudioManager.get_config().step_interval_walk_s)
	assert_eq(_count(AudioIds.FOOTSTEP), 2, "the next one a walking interval later")


func test_r_023_22_no_steps_when_idle() -> void:
	_bare()
	_robot.gait_changed.emit(LocomotionSystem.Gait.IDLE)
	_feedback._physics_process(AudioManager.get_config().step_interval_run_s)
	assert_eq(_count(AudioIds.FOOTSTEP), 0, "a robot standing still makes no step")


func test_r_023_22_no_steps_while_frozen() -> void:
	_bare()
	_robot.gait_changed.emit(LocomotionSystem.Gait.WALK)
	_feedback.set_world_frozen(true)
	_feedback._physics_process(ONE_FRAME_S)
	_feedback._physics_process(AudioManager.get_config().step_interval_walk_s)
	assert_eq(_count(AudioIds.FOOTSTEP), 0, "no step while World is frozen")
	_feedback.set_world_frozen(false)
	_feedback._physics_process(ONE_FRAME_S)
	assert_eq(_count(AudioIds.FOOTSTEP), 1, "the walk goes on with a step once it thaws")


func test_r_023_22_frozen_before_bind_is_safe() -> void:
	var feedback: AudioFeedback = AudioFeedback.new()
	add_child_autofree(feedback)
	feedback.set_physics_process(false)
	feedback.set_world_frozen(true)
	feedback._physics_process(ONE_FRAME_S)
	AudioManager.play_sfx(AudioIds.FOOTSTEP)
	assert_eq(_count(AudioIds.FOOTSTEP), 0, "the world's voices are paused even before bind()")
	AudioManager.play_sfx(AudioIds.UI_CLICK)
	assert_eq(_count(AudioIds.UI_CLICK), 1, "an interface sound still plays")
	feedback.set_world_frozen(false)
	AudioManager.play_sfx(AudioIds.FOOTSTEP)
	assert_eq(_count(AudioIds.FOOTSTEP), 1, "and the world sounds again when it thaws")


# --- R-023-23: travel ------------------------------------------------------------


func test_r_023_23_travel_sounds_once() -> void:
	await _start_main()
	assert_eq(_count(AudioIds.TRAVEL), 0, "nothing sounded yet")
	_main_loader().travel_to(GREEN_ZONE_ID)
	assert_eq(_count(AudioIds.TRAVEL), 1, "leaving the base sounds the travel once")
	await wait_for_signal(_main_loader().travel_finished, TRAVEL_TIMEOUT_S)
	assert_eq(_count(AudioIds.TRAVEL), 1, "and arriving does not sound it again")


func test_r_023_23_no_travel_sound_at_start_up() -> void:
	await _start_main()
	assert_eq(_count(AudioIds.TRAVEL), 0, "the first placement is not a travel")


# --- R-023-31: world voices stop -------------------------------------------------


func test_r_023_31_travel_stops_world_voices() -> void:
	await _start_main()
	assert_true(AudioManager.get_sound(AudioIds.UI_CLICK).plays_while_frozen, "the click is an interface sound")
	AudioManager.play_sfx(AudioIds.FOOTSTEP)
	AudioManager.play_sfx(AudioIds.ATTACK_SWING)
	AudioManager.play_sfx(AudioIds.UI_CLICK)
	_main_loader().travel_to(GREEN_ZONE_ID)
	assert_eq(_count(AudioIds.FOOTSTEP), 0, "the step stops with the travel")
	assert_eq(_count(AudioIds.ATTACK_SWING), 0, "so does the swing")
	assert_eq(_count(AudioIds.UI_CLICK), 1, "the interface sound goes on")
	await wait_for_signal(_main_loader().travel_finished, TRAVEL_TIMEOUT_S)


func test_r_023_31_exit_to_menu_stops_world_voices() -> void:
	await _start_main()
	var double: SceneSwitchDouble = SceneSwitchDouble.new(self, _main)
	_main.change_scene = double.as_callable()
	AudioManager.play_sfx(AudioIds.FOOTSTEP)
	assert_eq(_count(AudioIds.FOOTSTEP), 1, "a step sounds in the game")
	(_main.get_node("%Hud") as Hud).menu_pressed.emit()
	(_main.get_node("%GameMenuFlow") as GameMenuFlow).exit_to_menu_requested.emit()
	await wait_process_frames(3)
	assert_false(is_instance_valid(_main), "Main is freed")
	assert_eq(_count(AudioIds.FOOTSTEP), 0, "no sound of the zone outlives it")
	AudioManager.play_sfx(AudioIds.FOOTSTEP)
	assert_eq(_count(AudioIds.FOOTSTEP), 1, "the audio is not left paused for the next game")
	double.free_current()


# --- R-023-34: only the local robot ----------------------------------------------


func test_r_023_34_other_robot_facts_silent() -> void:
	_bare()
	EventBus.zone_changed.emit(_base_id())
	var other: Robot = _new_robot()
	other.melee.hit_dealt.emit(_hurtbox_at(HIT_POSITION_A))
	other.receive_hit(5.0, null)
	other.experience.add_xp(other.chassis_levels.xp_required[1])
	other.equipment.apply_hit_wear(HUGE_WEAR)
	other.request_sonar_pulse()
	other.battery.consume(other.battery.get_maximum() * 0.9)
	EventBus.player_died.emit(other.player_uid)
	assert_eq(AudioManager.get_playing_sfx(), [] as Array[StringName], "nothing of another robot sounds")
	assert_eq(AudioManager.get_current_track(), AudioIds.TRACK_BASE, "and its death leaves the music alone")
