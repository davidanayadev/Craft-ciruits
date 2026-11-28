extends GutTest
## The robot with its memories (spec 017): it learns by level and announces on
## level-up (R-017-09, R-017-10), the active slots follow the level and the
## Core (R-017-12, R-017-24), the stats add the memories of active slots once
## per change (R-017-21, R-017-23) and the battery keeps or caps its charge
## (R-017-25). Values come from the real .tres files (BALANCE §4.2, §6.1, §6.3).

const ROBOT_SCENE := preload("res://scenes/entities/robot.tscn")
const CHASSIS_LEVELS_PATH := "res://resources/progression/chassis_levels.tres"
const BASIC_ARMS_PATH := "res://resources/pieces/basic_arms.tres"
const BASIC_CORE_PATH := "res://resources/pieces/basic_core.tres"
const BASE_STATS_PATH := "res://resources/robot/robot_base_stats.tres"
const ARMS := PieceData.SlotType.ARMS
const LEGS := PieceData.SlotType.LEGS
const CORE := PieceData.SlotType.CORE
const TOLERANCE := 0.0001
const FAR := Vector3(-80.0, 0.0, 80.0)

var _robot: Robot
var _levels: ChassisLevelData
var _base: RobotBaseStatsData
var _events: Array[String] = []


func before_each() -> void:
	_levels = load(CHASSIS_LEVELS_PATH) as ChassisLevelData
	_base = load(BASE_STATS_PATH) as RobotBaseStatsData
	_events = []
	_robot = _new_robot()


func _new_robot(levels: ChassisLevelData = null) -> Robot:
	var robot: Robot = ROBOT_SCENE.instantiate() as Robot
	if levels != null:
		robot.chassis_levels = levels
	add_child_autofree(robot)
	robot.global_position = FAR
	return robot


func _reach(level: int) -> void:
	var missing: int = _levels.get_xp_required(level) - _robot.experience.get_total()
	_robot.experience.add_xp(missing)


func _ids(engrams: Array[EngramData]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for engram: EngramData in engrams:
		ids.append(&"" if engram == null else engram.id)
	return ids


func _passive_drain() -> float:
	return _robot.battery.drain_per_second(LocomotionSystem.Gait.IDLE)


func _core_stat(stat: StringName) -> float:
	for modifier: StatModifier in (load(BASIC_CORE_PATH) as PieceData).modifiers:
		if modifier.stat == stat:
			return modifier.value
	return 0.0


## Unequips the legs and hits until the Core breaks (the arms are not equipped).
func _break_core() -> void:
	assert_true(_robot.unequip(LEGS).ok, "legs off, so the Core takes the wear")
	var hits: int = ceili(float((load(BASIC_CORE_PATH) as PieceData).durability_max) / _base.durability_per_hit)
	for i: int in hits:
		_robot.receive_hit(0.0, null)
	assert_null(_robot.equipment.get_piece(CORE), "the Core broke")


func test_r_017_27_engrams_node_on_robot() -> void:
	assert_not_null(_robot.engrams, "the robot has an EngramComponent")
	assert_true(_robot.engrams.is_in_group(&"persistent"), "it is saved with the World")


func test_r_017_30_persistent_order() -> void:
	var order: Array[StringName] = []
	for child: Node in _robot.get_children():
		if child.is_in_group(&"persistent"):
			order.append(child.name)
	assert_eq(
		order, [&"Equipment", &"Experience", &"Engrams", &"BatteryComponent", &"InventoryComponent", &"Location"],
		"memories and level load before the battery (plan 017 D13)"
	)


func test_r_017_09_new_robot_knows_level_1_and_no_slot() -> void:
	assert_eq(_ids(_robot.engrams.get_learned()), [&"efficient_cell"], "level 1 teaches efficient cell")
	assert_eq(_robot.get_active_engram_slots(), 0, "no Core slot open at level 1")
	assert_eq(_ids(_robot.engrams.get_installed()), [&"", &"", &""], "nothing installed")


func test_r_017_09_level_2_opens_one_slot() -> void:
	_reach(2)
	assert_eq(_robot.get_active_engram_slots(), 1, "level 2 opens the first slot")
	assert_true(_robot.install_engram(0, &"efficient_cell").ok, "installs into it")
	assert_false(_robot.install_engram(1, &"efficient_cell").ok, "the second slot is closed")


func test_r_017_10_gain_across_levels_learns_each() -> void:
	watch_signals(_robot.engrams)
	_reach(5)
	assert_signal_emit_count(_robot.engrams, "engram_learned", 3, "levels 3, 4 and 5 teach one each")
	assert_eq(_robot.engrams.get_learned().size(), 4, "four learned")


func test_r_017_10_fact_after_level_and_slots() -> void:
	_robot.experience.level_changed.connect(func(_level: int) -> void: _events.append("level_changed"))
	_robot.engrams.engram_learned.connect(
		func(_engram: EngramData) -> void:
			_events.append("learned at %d slots" % _robot.inventory.get_slot_count())
	)
	_reach(5)
	assert_eq(_events, ["level_changed", "learned at 6 slots", "learned at 6 slots", "learned at 6 slots"],
		"the facts come after the level and the inventory slots")


func test_r_017_10_new_robot_level_2_announces_nothing() -> void:
	watch_signals(_robot.engrams)
	_reach(2)
	assert_signal_not_emitted(_robot.engrams, "engram_learned", "level 1's memory was learned at start, not now")


func test_r_017_11_core_break_and_xp_reset_keep_learned() -> void:
	_reach(3)
	_break_core()
	_robot.experience.reset()
	assert_push_error("goes down")
	assert_eq(_ids(_robot.engrams.get_learned()), [&"efficient_cell", &"agile_servos"], "still learned")


func test_r_017_12_invalid_rewards_no_active_slots() -> void:
	var broken: ChassisLevelData = _levels.duplicate() as ChassisLevelData
	var no_engrams: Array[EngramData] = []
	no_engrams.resize(broken.get_level_count())
	broken.level_engrams = no_engrams
	var robot: Robot = _new_robot(broken)
	assert_push_error("invalid level rewards")
	robot.experience.add_xp(broken.get_xp_required(2))
	assert_eq(robot.engrams.get_slot_count(), 0, "no slots with invalid rewards")
	assert_eq(robot.get_active_engram_slots(), 0, "the table opens one, but the component has none")


func test_r_017_21_learned_not_installed_changes_nothing() -> void:
	var drain: float = _passive_drain()
	_reach(2)
	assert_almost_eq(_passive_drain(), drain, TOLERANCE, "efficient cell learned, not installed")


func test_r_017_21_installed_changes_passive_drain() -> void:
	_reach(2)
	assert_true(_robot.install_engram(0, &"efficient_cell").ok, "installed")
	assert_almost_eq(_passive_drain(), 0.08, TOLERANCE, "0.1 → 0.08 (BALANCE §6.3)")
	assert_true(_robot.uninstall_engram(0).ok, "uninstalled")
	assert_almost_eq(_passive_drain(), _core_stat(StatIds.PASSIVE_DRAIN), TOLERANCE, "back to the Core's")


func test_r_017_23_one_stats_changed_per_install() -> void:
	_reach(2)
	watch_signals(_robot.stats)
	_robot.install_engram(0, &"efficient_cell")
	assert_signal_emit_count(_robot.stats, "stats_changed", 1, "install")
	_reach(3)
	assert_signal_emit_count(_robot.stats, "stats_changed", 1, "learning agile servos changes no stat")
	_robot.install_engram(0, &"agile_servos")
	assert_signal_emit_count(_robot.stats, "stats_changed", 2, "replace")
	_robot.uninstall_engram(0)
	assert_signal_emit_count(_robot.stats, "stats_changed", 3, "uninstall")


func test_r_017_23_one_stats_changed_per_core_change() -> void:
	_reach(2)
	_robot.install_engram(0, &"efficient_cell")
	watch_signals(_robot.stats)
	assert_true(_robot.unequip(CORE).ok, "Core off")
	assert_signal_emit_count(_robot.stats, "stats_changed", 1, "unequip")
	assert_true(_robot.equip(0).ok, "Core on again")
	assert_signal_emit_count(_robot.stats, "stats_changed", 2, "equip")


func test_r_017_23_level_up_activating_installed_recomputes_once() -> void:
	_reach(5)
	_robot.engrams.from_save_data({"learned": [], "installed": [null, "agile_servos", null]})
	var speed: float = _robot.stats.get_stat(StatIds.WALK_SPEED)
	watch_signals(_robot.stats)
	_reach(6)
	assert_signal_emit_count(_robot.stats, "stats_changed", 1, "level 6 opens slot 2 and activates agile servos")
	assert_almost_eq(_robot.stats.get_stat(StatIds.WALK_SPEED), speed * 1.1, TOLERANCE, "now active")


func test_r_017_23_learning_without_install_recomputes_nothing() -> void:
	watch_signals(_robot.stats)
	_reach(10)
	assert_signal_not_emitted(_robot.stats, "stats_changed", "learning and opening empty slots change no stat")


func test_r_017_23_consumers_get_new_values() -> void:
	_reach(10)
	var arms: ItemStack = CraftingSystem.create_result(load(BASIC_ARMS_PATH) as PieceData)
	assert_true(_robot.inventory.add_stacks([arms]).ok, "arms in the inventory")
	assert_true(_robot.equip(0).ok, "arms equipped")
	assert_true(_robot.install_engram(0, &"agile_servos").ok, "slot 1")
	assert_true(_robot.install_engram(1, &"economic_strike").ok, "slot 2")
	assert_true(_robot.install_engram(2, &"reinforced_chassis").ok, "slot 3")
	assert_almost_eq(_robot.stats.get_movement().walk_speed, 3.3, TOLERANCE, "movement: 3 × 1.1")
	assert_almost_eq(_robot.melee.attack.battery_cost, 0.5, TOLERANCE, "attack: 1 × 0.5")
	assert_almost_eq(
		_robot.battery.drain_per_second(LocomotionSystem.Gait.WALK), 0.1 + 0.055, TOLERANCE,
		"battery: passive 0.1 + walking 0.05 × 1.1"
	)
	var before: int = _robot.equipment.get_piece(ARMS).durability
	_robot.receive_hit(0.0, null)
	assert_eq(_robot.equipment.get_piece(ARMS).durability, before - 4, "wear: 5 - 1 (BALANCE §6.3)")


func test_r_017_24_core_break_deactivates_keeps_installed() -> void:
	_reach(2)
	_robot.install_engram(0, &"efficient_cell")
	_break_core()
	assert_eq(_robot.get_active_engram_slots(), 0, "no Core, no active slot")
	assert_almost_eq(_passive_drain(), _base.passive_drain, TOLERANCE, "the no-Core value (BALANCE §4.2)")
	assert_eq(_ids(_robot.engrams.get_installed()), [&"efficient_cell", &"", &""], "still installed")


func test_r_017_24_new_core_reactivates() -> void:
	_reach(2)
	_robot.install_engram(0, &"efficient_cell")
	_break_core()
	var core: ItemStack = CraftingSystem.create_result(load(BASIC_CORE_PATH) as PieceData)
	assert_true(_robot.inventory.add_stacks([core]).ok, "a new Core in the inventory")
	var slot: int = InventoryRules.index_of_uid(_robot.inventory.get_slots(), core.uid)
	assert_true(_robot.equip(slot).ok, "new Core equipped")
	assert_almost_eq(_passive_drain(), 0.08, TOLERANCE, "active again without installing it again")


func test_r_017_25_raising_max_keeps_charge() -> void:
	_reach(7)
	_robot.battery.consume(10.0)
	var charge: float = _robot.battery.get_current()
	assert_true(_robot.install_engram(0, &"extended_battery").ok, "installed")
	assert_almost_eq(_robot.battery.get_maximum(), 115.0, TOLERANCE, "100 + 15")
	assert_almost_eq(_robot.battery.get_current(), charge, TOLERANCE, "the charge does not change")


func test_r_017_25_lowering_max_caps_charge() -> void:
	_reach(7)
	_robot.install_engram(0, &"extended_battery")
	_robot.battery.recharge_full()
	assert_almost_eq(_robot.battery.get_current(), 115.0, TOLERANCE, "full at 115")
	_robot.uninstall_engram(0)
	assert_almost_eq(_robot.battery.get_maximum(), 100.0, TOLERANCE, "back to 100")
	assert_almost_eq(_robot.battery.get_current(), 100.0, TOLERANCE, "capped at the new maximum")


func test_r_017_29_stats_any_load_order() -> void:
	_reach(7)
	_robot.install_engram(0, &"extended_battery")
	var equipment_part: Dictionary = _robot.equipment.to_save_data()
	var experience_part: Dictionary = _robot.experience.to_save_data()
	var engrams_part: Dictionary = _robot.engrams.to_save_data()
	var expected: float = _robot.battery.get_maximum()
	var forward: Robot = _new_robot()
	forward.equipment.from_save_data(equipment_part)
	forward.experience.from_save_data(experience_part)
	forward.engrams.from_save_data(engrams_part)
	assert_almost_eq(forward.battery.get_maximum(), expected, TOLERANCE, "tree order")
	var reverse: Robot = _new_robot()
	reverse.engrams.from_save_data(engrams_part)
	reverse.experience.from_save_data(experience_part)
	reverse.equipment.from_save_data(equipment_part)
	assert_almost_eq(reverse.battery.get_maximum(), expected, TOLERANCE, "reverse order")
