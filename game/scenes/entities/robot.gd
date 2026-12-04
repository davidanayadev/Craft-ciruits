class_name Robot
extends CharacterBody3D
## Player robot (spec 002): reads PlayerInput, applies LocomotionSystem results
## and moves with real physics. Presentation and wiring only (P3).
## It also feeds its gait to its BatteryComponent every physics frame (spec 003)
## and interacts with the target of its InteractorComponent (spec 004).
## It owns its inventory, sized by its chassis level (spec 005): it gives the
## level table to its ExperienceComponent and grows the inventory on every
## level_changed (spec 014). Experience goes before InventoryComponent in
## robot.tscn: saved parts load in tree order, so on load the inventory already
## has the slots of the loaded level when it reads its own (R-014-16).
## Enemies find it through PLAYER_GROUP and hit it with receive_hit() (spec 006).
## It swings its MeleeAttackComponent, pays each swing with battery and earns
## the XP of the enemies it kills (spec 007), and of the pieces it crafts and
## repairs and the looted stacks it takes (spec 017), all through EventBus
## facts with its player_uid: its inventory claims the loot and the robot
## publishes it as EventBus.loot_claimed (plan 017 D19).
## It asks to throw items and takes its place again after a death, but it does
## not know the dropped items nor the ruleset (spec 008).
## It asks to build at the repair bench, and tells the base grid how much
## floor it covers, so no structure is placed on it (spec 009).
## Its stats come from StatsComponent, computed from the modifiers of its
## EquipmentComponent (spec 015): on every equipment_changed it recomputes them
## and on every stats_changed it hands movement, attack and battery the values
## they use, so none of them reads pieces (R-015-14, plan 015 D5). Equipment is
## the first persistent node of robot.tscn, before BatteryComponent: on load
## the battery already has the maximum of the loaded Core when it reads its
## charge (R-015-38). A hit wears a piece before it takes battery (R-015-54).
## Its memories live in its EngramComponent (spec 017): it learns those of
## each level on level_changed and announces them on level_up (plan 017 D10),
## and the stats add the modifiers of the memories installed in active Core
## slots (plan 017 D12). Experience and Engrams load before BatteryComponent,
## so a charge above the base maximum is admitted by the loaded memories (D13).
## Its SonarComponent (spec 018) pulses on the sonar_pulse action or a HUD tap:
## it asks the sonar first and only then queries the sonar targets of the tree
## once, pays the pulse with battery like a swing and is ready again after a
## death or a travel (R-018-16, R-018-17, R-018-21).
## It publishes its gait as state when it changes (spec 023, plan D5), so the
## footsteps follow the gait it already computes for the battery.

## A hit landed on this robot, after its wear and its battery damage were
## applied (spec 006, spec 015 R-015-54).
signal hit_received(damage: float, attacker: Node3D)
## The player wants quantity of that inventory slot on the ground. Whoever
## owns the dropped items makes the change (spec 008).
signal throw_requested(player: Robot, slot_index: int, quantity: int)
## The player picked a recipe to build; nothing is charged until it is placed
## (R-009-65). Whoever owns the placement flow opens it.
signal build_requested(player: Robot, recipe: RecipeData)
## A request to use a consumable was refused; the HUD shows tr(error_key) (spec 012, plan D19).
signal use_refused(error_key: StringName)
## The gait of the last physics step changed (state, spec 023 plan D5): IDLE,
## WALK or RUN from the intent, as the battery drains.
signal gait_changed(gait: LocomotionSystem.Gait)

## Group of every player entity; set in robot.tscn. Enemies look their target
## up here instead of holding a reference, so co-op needs no change.
const PLAYER_GROUP := &"players"
const ANIMATION_ATTACK := &"attack"

@export var control_config: ControlConfigData
## XP thresholds and inventory slots per chassis level (spec 014); assigned once, here.
@export var chassis_levels: ChassisLevelData
## XP of crafting, repairing and looting (spec 017, BALANCE §6.2); assigned once, here.
@export var xp_rewards: XpRewardData
## Yaw source for camera-relative movement; null falls back to world axes.
@export var camera_rig: Node3D

## Who this player is in kills, saves and, later, the network. A generated one
## until the Profile's player_uuid arrives with set_player_uid() (spec 010).
var player_uid: String = ""

## Movement values of the last stats_changed (plan 015 D5).
var _movement: MovementStatsData = null
## Memory modifiers of the last recompute: engrams_changed and level_changed
## recompute only when these change (plan 017 D12).
var _applied_engram_modifiers: Array[StatModifier] = []
## The gait of the last physics step, published by gait_changed.
var _gait: LocomotionSystem.Gait = LocomotionSystem.Gait.IDLE

@onready var player_input: PlayerInput = %PlayerInput
@onready var battery: BatteryComponent = %BatteryComponent
@onready var interactor: InteractorComponent = %Interactor
@onready var inventory: InventoryComponent = %InventoryComponent
@onready var melee: MeleeAttackComponent = %MeleeAttack
@onready var experience: ExperienceComponent = %Experience
@onready var location: LocationComponent = %Location
@onready var equipment: EquipmentComponent = %Equipment
@onready var stats: StatsComponent = %Stats
@onready var engrams: EngramComponent = %Engrams
@onready var sonar: SonarComponent = %Sonar
@onready var _animation_player: AnimationPlayer = %AnimationPlayer
@onready var _body_shape: CollisionShape3D = %BodyShape


func _ready() -> void:
	player_uid = Uid.generate()
	melee.attacker_uid = player_uid
	melee.swing_started.connect(_on_swing_started)
	sonar.pulsed.connect(_on_sonar_pulsed)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.item_crafted.connect(_on_item_crafted)
	EventBus.piece_repaired.connect(_on_piece_repaired)
	EventBus.loot_claimed.connect(_on_loot_claimed)
	inventory.loot_claimed.connect(_on_inventory_loot_claimed)
	stats.stats_changed.connect(_apply_stats)
	equipment.equipment_changed.connect(_on_equipment_changed)
	engrams.engrams_changed.connect(_recompute_stats_if_engrams_changed)
	# The starting equipment is already on (plan 015 D19); a new robot starts full.
	_on_equipment_changed()
	battery.recharge_full()
	if chassis_levels == null:
		push_error("Robot '%s': chassis_levels must be assigned." % name)
		return
	experience.set_level_table(chassis_levels)
	engrams.set_level_table(chassis_levels)
	experience.level_changed.connect(_on_level_changed)
	experience.level_up.connect(_on_level_up)
	_on_level_changed(experience.get_level())


func _physics_process(delta: float) -> void:
	sonar.tick(delta)
	if player_input.is_interact_just_pressed():
		request_interact()
	if player_input.is_sonar_pulse_just_pressed():
		request_sonar_pulse()
	if player_input.is_use_consumable_just_pressed():
		request_use_consumable()
	_move(delta)
	# After moving and turning: the impact uses the facing of this very step
	# (R-007-14).
	melee.tick(
		delta, player_input.poll_attack(), battery.is_depleted(), player_input.is_input_blocked()
	)


## Interacts with the nearest interactable in range, if any. Both input paths
## end here: the interact action and the HUD button. A robot with a depleted
## battery (R-004-16) or with its input blocked by a screen (R-005-27) does
## nothing.
func request_interact() -> void:
	if battery.is_depleted() or player_input.is_input_blocked():
		return
	interactor.interact_with_target(self)


## Pulses the sonar from here. Both input paths end here: the sonar_pulse
## action and the HUD tap (R-018-16). A refused pulse never walks the tree
## (R-018-17, R-018-19).
func request_sonar_pulse() -> void:
	var blocked: bool = player_input.is_input_blocked()
	var depleted: bool = battery.is_depleted()
	if not sonar.can_pulse(blocked, depleted):
		return
	var candidates: Array[Node] = get_tree().get_nodes_in_group(SonarTargetComponent.GROUP)
	sonar.request_pulse(global_position, candidates, blocked, depleted)


## Yaw of the camera the movement is relative to; 0 without one. The HUD's
## sonar uses it too, so the top of the sonar is the top of the screen (R-018-15).
func get_camera_yaw() -> float:
	return camera_rig.rotation.y if camera_rig != null else 0.0


## Asks to throw quantity of an inventory slot at its feet. A robot with a
## depleted battery asks for nothing.
func request_throw(slot_index: int, quantity: int) -> void:
	if battery.is_depleted():
		return
	throw_requested.emit(self, slot_index, quantity)


## Asks to build what recipe makes. A robot with a depleted battery asks for nothing.
func request_build(recipe: RecipeData) -> void:
	if battery.is_depleted():
		return
	build_requested.emit(self, recipe)


## Uses one unit of the consumable in slot_index: it leaves that slot and its
## battery_points go to the battery through BatteryComponent.add, in one call
## (spec 012, R-012-23). A ConsumableRules.check_use refusal → its key,
## use_refused, no change (R-012-24). A depleted robot → ERR_INVALID_REQUEST,
## nothing else.
func use_consumable(slot_index: int) -> ActionResult:
	if battery.is_depleted():
		return ActionResult.failure(ActionResult.ERR_INVALID_REQUEST)
	var slots: Array[ItemStack] = inventory.get_slots()
	var checked: ActionResult = ConsumableRules.check_use(
		slots, slot_index, battery.get_current(), battery.get_maximum()
	)
	if not checked.ok:
		if checked.error_key != ActionResult.ERR_INVALID_REQUEST:
			use_refused.emit(checked.error_key)
		return checked
	var amounts: Array[int] = []
	amounts.resize(slots.size())
	amounts.fill(0)
	amounts[slot_index] = 1
	var removed: ActionResult = inventory.remove_from_slots(amounts)
	if not removed.ok:
		return removed
	battery.add((slots[slot_index].item as ConsumableData).battery_points)
	return ActionResult.success()


## The use_consumable action and the inventory's "Use" button (R-012-25):
## slot_index, or the first consumable slot when NO_SLOT (plan D4). Without
## one, ERR_NO_PORTABLE_BATTERY through use_refused. A depleted robot asks for nothing.
func request_use_consumable(slot_index: int = ConsumableRules.NO_SLOT) -> void:
	if battery.is_depleted():
		return
	var index: int = slot_index
	if index == ConsumableRules.NO_SLOT:
		index = ConsumableRules.first_consumable_slot(inventory.get_slots())
	use_consumable(index)


## Equips the piece in inventory slot slot_index (R-015-08, R-015-09). A
## depleted robot → ERR_INVALID_REQUEST, no change (R-015-12).
func equip(slot_index: int) -> ActionResult:
	if battery.is_depleted():
		return ActionResult.failure(ActionResult.ERR_INVALID_REQUEST)
	return equipment.equip_from(inventory, slot_index)


## Sends the piece of slot to the inventory (R-015-10, R-015-11). A depleted
## robot → ERR_INVALID_REQUEST, no change (R-015-12).
func unequip(slot: PieceData.SlotType) -> ActionResult:
	if battery.is_depleted():
		return ActionResult.failure(ActionResult.ERR_INVALID_REQUEST)
	return equipment.unequip_to(inventory, slot)


## Core slots whose memories count now: those open by the level and supported
## by the equipped Core, limited to the slots of its EngramComponent (R-017-12,
## plan 017 D12). 0 with no Core or no level table.
func get_active_engram_slots() -> int:
	if chassis_levels == null:
		return 0
	var open_slots: int = chassis_levels.get_open_core_slots(experience.get_level())
	var core: ItemStack = equipment.get_piece(PieceData.SlotType.CORE)
	return mini(EngramRules.active_slot_count(open_slots, core), engrams.get_slot_count())


## Installs a learned memory into slot (R-017-15, R-017-16). Only RepairBench
## calls it (R-017-13); it costs nothing (R-017-19).
func install_engram(slot: int, engram_id: StringName) -> ActionResult:
	return engrams.install(slot, engram_id, get_active_engram_slots())


## Frees slot; the memory stays learned (R-017-17). Only RepairBench calls it.
func uninstall_engram(slot: int) -> ActionResult:
	return engrams.uninstall(slot)


## Radius of the floor circle the robot stands on (R-009-58).
func get_footprint_radius() -> float:
	var capsule: CapsuleShape3D = _body_shape.shape as CapsuleShape3D
	if capsule == null:
		push_error("Robot '%s': its body shape is not a capsule." % name)
		return 0.0
	return capsule.radius


## The Profile's player_uuid (R-010-14); also the attacker uid of its melee.
func set_player_uid(uid: String) -> void:
	player_uid = uid
	melee.attacker_uid = uid


## Arrives in zone_id at world_position, standing still: place_at() plus the
## location it saves (spec 010). ZoneLoader calls it when a travel ends. The
## sonar is ready again (R-018-21).
func enter_zone(zone_id: Vector2i, zone_root: Node3D, world_position: Vector3) -> void:
	place_at(world_position)
	sonar.reset()
	location.enter(zone_id, zone_root)


## Places itself at world_position, standing still: how it arrives in a zone
## after a travel (spec 009).
func place_at(world_position: Vector3) -> void:
	global_position = world_position
	velocity = Vector3.ZERO


## Places itself at world_position, standing still, and charges
## battery_amount points: how a dead robot comes back (spec 008), with the
## sonar ready (R-018-21).
func respawn_at(world_position: Vector3, battery_amount: float) -> void:
	place_at(world_position)
	sonar.reset()
	battery.add(battery_amount)


## Takes a hit: first it wears the first equipped piece (spec 015, R-015-21,
## R-015-54), then damage battery points, 1:1 (BALANCE §3.1), then
## hit_received. A robot with a depleted battery takes none and wears nothing
## (R-006-18, R-015-22). Negative damage → push_error, no change.
func receive_hit(damage: float, attacker: Node3D) -> void:
	if damage < 0.0:
		push_error("Robot '%s': receive_hit() got a negative damage (%f)." % [name, damage])
		return
	if battery.is_depleted():
		return
	equipment.apply_hit_wear(stats.get_stat(StatIds.DURABILITY_PER_HIT))
	battery.consume(damage)
	hit_received.emit(damage, attacker)


func _move(delta: float) -> void:
	var camera_yaw: float = get_camera_yaw()
	var world_dir: Vector3 = LocomotionSystem.world_direction(
		player_input.get_direction(), camera_yaw
	)
	var run_intent: bool = player_input.is_run_intent()
	velocity = LocomotionSystem.horizontal_velocity(world_dir, run_intent, _movement)
	# The gait comes from the intent, not from the real displacement: pushing
	# against a wall drains like walking (plan 003 §7).
	var gait: LocomotionSystem.Gait = LocomotionSystem.gait(world_dir, run_intent, _movement)
	battery.tick(delta, gait)
	_set_gait(gait)
	if world_dir != Vector3.ZERO:
		rotation.y = LocomotionSystem.rotate_toward_yaw(
			rotation.y,
			LocomotionSystem.target_yaw(world_dir),
			control_config.turn_speed_rad,
			delta
		)
	move_and_slide()


func _set_gait(gait: LocomotionSystem.Gait) -> void:
	if gait == _gait:
		return
	_gait = gait
	gait_changed.emit(gait)


## Every swing costs battery, hit or miss (R-007-10). The animation is only
## presentation: the impact moment comes from CombatConfigData.
func _on_swing_started(battery_cost: float) -> void:
	battery.consume(battery_cost)
	_animation_player.stop()
	_animation_player.play(ANIMATION_ATTACK)


## A pulse costs battery like a swing, through consume (R-018-16).
func _on_sonar_pulsed(battery_cost: float, _origin: Vector3, _contacts: Array[SonarContact]) -> void:
	battery.consume(battery_cost)


## A change of the equipment always recomputes (R-015-13): it can change the
## pieces' modifiers and the active Core slots (R-017-24).
func _on_equipment_changed() -> void:
	_recompute_stats()


## The equipped pieces plus the memories of the active slots (R-017-21).
func _recompute_stats() -> void:
	_applied_engram_modifiers = engrams.get_active_modifiers(get_active_engram_slots())
	var modifiers: Array[StatModifier] = equipment.get_modifiers()
	modifiers.append_array(_applied_engram_modifiers)
	stats.recompute(modifiers)


## Learning without installing, or opening an empty slot, changes no stat, so
## it does not recompute (R-017-23, plan 017 D12).
func _recompute_stats_if_engrams_changed() -> void:
	if engrams.get_active_modifiers(get_active_engram_slots()) != _applied_engram_modifiers:
		_recompute_stats()


## Hands each consumer the values it uses (R-015-14, plan 015 D5).
func _apply_stats() -> void:
	_movement = stats.get_movement()
	melee.set_attack(stats.get_attack())
	battery.set_drain_rates(
		stats.get_stat(StatIds.PASSIVE_DRAIN), stats.get_stat(StatIds.WALK_DRAIN),
		stats.get_stat(StatIds.RUN_DRAIN)
	)
	battery.set_base_maximum(stats.get_stat(StatIds.MAX_BATTERY))


## The inventory takes the slots of the level; the same count changes nothing
## (R-014-08). Then the memories of the level are learned, without the fact,
## and a slot it opens may activate an installed memory (R-017-09, R-017-23).
func _on_level_changed(level: int) -> void:
	inventory.set_slot_count(chassis_levels.get_inventory_slots(level))
	engrams.learn_up_to(level)
	_recompute_stats_if_engrams_changed()


## The fact of each memory this gain taught, after the level and the slots
## changed (R-017-10).
func _on_level_up(_new_level: int) -> void:
	engrams.announce_learned()


## Only this robot's kills count: with several players each one earns its own.
func _on_enemy_killed(enemy_id: StringName, killer_uid: String) -> void:
	experience.reward_kill(enemy_id, killer_uid, player_uid, DataRegistry.get_catalog())


## Only this robot's crafts count (R-017-34, R-017-40).
func _on_item_crafted(recipe_id: StringName, crafter_uid: String) -> void:
	experience.reward_craft(recipe_id, crafter_uid, player_uid, DataRegistry.get_catalog(), xp_rewards)


## Only this robot's repairs count (R-017-35, R-017-40).
func _on_piece_repaired(_piece_uid: String, repairer_uid: String) -> void:
	experience.reward_repair(repairer_uid, player_uid, xp_rewards)


## Its inventory claimed a looted stack: the fact goes to the bus with its uid (R-017-36).
func _on_inventory_loot_claimed(item_id: StringName) -> void:
	EventBus.loot_claimed.emit(item_id, player_uid)


## Only this robot's loot counts (R-017-36, R-017-40).
func _on_loot_claimed(_item_id: StringName, looter_uid: String) -> void:
	experience.reward_loot(looter_uid, player_uid, xp_rewards)
