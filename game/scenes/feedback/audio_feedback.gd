class_name AudioFeedback
extends Node
## Audio feedback of the local player (spec 023): the one place that turns the
## facts of the local robot and of the EventBus, the travels, the footsteps and
## the zone's music into AudioManager requests (plan 023 §1). It only listens
## and asks: never battery, XP nor any rule (R-023-33). Facts only, never state
## signals, so loading a World plays nothing (R-023-21).

var _robot: Robot = null
var _zone_loader: ZoneLoader = null
var _cadence: StepCadence = null
var _gait: LocomotionSystem.Gait = LocomotionSystem.Gait.IDLE
var _world_frozen: bool = false


## Hooks the local robot (R-023-34) and the zone loader. Missing data →
## push_error, no change.
func bind(robot: Robot, zone_loader: ZoneLoader) -> void:
	var config: AudioConfigData = AudioManager.get_config()
	if robot == null or zone_loader == null or config == null:
		push_error("AudioFeedback '%s': bind() needs a robot, a zone loader and the audio config." % name)
		return
	_robot = robot
	_zone_loader = zone_loader
	_cadence = StepCadence.new(config.step_interval_walk_s, config.step_interval_run_s)
	_connect_robot(robot)
	_connect_world(zone_loader)


## Main calls it on every freeze change (plan D6): pauses the world voices and
## the steps. Works before bind(): a newer save freezes World in Main._ready.
func set_world_frozen(frozen: bool) -> void:
	_world_frozen = frozen
	AudioManager.set_world_paused(frozen)
	if frozen and _cadence != null:
		_cadence.reset()


func _physics_process(delta: float) -> void:
	if _cadence == null or _world_frozen:
		return
	if _cadence.advance(delta, _gait):
		AudioManager.play_sfx(AudioIds.FOOTSTEP)


## Exit to menu frees Main: no sound of the zone outlives it (R-023-31), and the
## autoload is not left paused for the next game.
func _exit_tree() -> void:
	AudioManager.set_world_paused(false)
	AudioManager.stop_world_sounds()


func _connect_robot(robot: Robot) -> void:
	robot.melee.swing_started.connect(_on_swing_started)
	robot.melee.hit_dealt.connect(_on_hit_dealt)
	robot.hit_received.connect(_on_hit_received)
	robot.battery.battery_low.connect(_on_battery_low)
	robot.equipment.piece_broken.connect(_on_piece_broken)
	robot.experience.level_up.connect(_on_level_up)
	robot.sonar.pulsed.connect(_on_sonar_pulsed)
	robot.gait_changed.connect(_on_gait_changed)


func _connect_world(zone_loader: ZoneLoader) -> void:
	zone_loader.travel_started.connect(_on_travel_started)
	EventBus.zone_changed.connect(_on_zone_changed)
	EventBus.player_died.connect(_on_player_died)
	EventBus.item_crafted.connect(_on_item_crafted)
	EventBus.piece_repaired.connect(_on_piece_repaired)
	EventBus.structure_built.connect(_on_structure_built)


## Hit or miss (R-023-13).
func _on_swing_started(_battery_cost: float) -> void:
	AudioManager.play_sfx(AudioIds.ATTACK_SWING)


## Once per enemy hit, at that enemy (R-023-14). hit_dealt comes after the
## damage: an enemy it killed sounds only as its death, which the impact would mask.
func _on_hit_dealt(target: HurtboxComponent) -> void:
	if not target.is_alive():
		return
	AudioManager.play_sfx_at(AudioIds.HIT_IMPACT, target.global_position)


func _on_hit_received(_damage: float, _attacker: Node3D) -> void:
	AudioManager.play_sfx(AudioIds.PLAYER_HURT)


func _on_battery_low() -> void:
	AudioManager.play_sfx(AudioIds.BATTERY_LOW)


func _on_piece_broken(_piece_uid: String, _slot: PieceData.SlotType, _piece: PieceData) -> void:
	AudioManager.play_sfx(AudioIds.PIECE_BROKEN)


func _on_level_up(_new_level: int) -> void:
	AudioManager.play_sfx(AudioIds.LEVEL_UP)


func _on_sonar_pulsed(_battery_cost: float, _origin: Vector3, _contacts: Array[SonarContact]) -> void:
	AudioManager.play_sfx(AudioIds.SONAR_PULSE)


func _on_gait_changed(gait: LocomotionSystem.Gait) -> void:
	_gait = gait


## Leaving a loaded zone stops its one-shots and sounds the travel; the first
## travel at start-up leaves no zone (plan D15).
func _on_travel_started(_zone_id: Vector2i) -> void:
	if _zone_loader.get_current_zone() == null:
		return
	AudioManager.stop_world_sounds()
	AudioManager.play_sfx(AudioIds.TRAVEL)


## The zone's track; the previous one went on through the loading screen (R-023-10).
func _on_zone_changed(zone_id: Vector2i) -> void:
	var zone: ZoneData = DataRegistry.get_zone(zone_id)
	if zone == null:
		return
	if zone.music_track_id.is_empty():
		push_error("AudioFeedback: zone %s has no music_track_id; the music does not change." % zone_id)
		return
	AudioManager.play_music(zone.music_track_id)


## The local death sounds and fades the music; the respawn travel brings the
## base's track back (R-023-11, R-023-17).
func _on_player_died(player_uid: String) -> void:
	if player_uid != _robot.player_uid:
		return
	AudioManager.play_sfx(AudioIds.PLAYER_DEATH)
	AudioManager.play_music(&"")


func _on_item_crafted(_recipe_id: StringName, player_uid: String) -> void:
	if player_uid == _robot.player_uid:
		AudioManager.play_sfx(AudioIds.CRAFT_SUCCESS)


func _on_piece_repaired(_piece_uid: String, player_uid: String) -> void:
	if player_uid == _robot.player_uid:
		AudioManager.play_sfx(AudioIds.CRAFT_SUCCESS)


## structure_built has no player_uid yet; in co-op another player's build would
## sound here (plan D15).
func _on_structure_built(_structure_uid: String) -> void:
	AudioManager.play_sfx(AudioIds.CRAFT_SUCCESS)
