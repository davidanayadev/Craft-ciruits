extends GutTest
## The robot's sonar (spec 018) with the real robot scene and, for the zones,
## the real Main. Covers R-018-16 (the tap and the action charge the pulse cost
## through the battery), R-018-17 (a refused pulse changes nothing), R-018-18
## (enemies, boxes and dropped items of the zone), R-018-19 (one walk of the
## targets per pulse, none on a refused one), R-018-20 (no other robots, only
## the loaded zone, the base too) and R-018-21 (ready after a death or a
## travel, frozen with World, never saved).

const ROBOT_SCENE := preload("res://scenes/entities/robot.tscn")
const MAIN_SCENE := preload("res://scenes/main.tscn")
const SONAR_PATH := "res://resources/config/sonar.tres"
const GREEN_ZONE_ID := Vector2i(0, 0)
const BASE_ZONE_ID := Vector2i(0, -1)
const TRAVEL_TIMEOUT_S := 10.0
const TOLERANCE := 0.0001
const SCRAP_ID := &"scrap"


## A target that counts how often the sonar asks whether it is detectable.
class CountingTarget:
	extends SonarTargetComponent
	var asked: int = 0

	func is_detectable() -> bool:
		asked += 1
		return super()


var _robot: Robot
var _config: SonarConfigData
var _main: Node


func before_each() -> void:
	_config = load(SONAR_PATH) as SonarConfigData
	_robot = null
	_main = null


func after_each() -> void:
	Input.action_release(&"sonar_pulse")
	if _main != null:
		GameManager.clear_visit_counts()
		SaveTestSupport.reset()


func _add_robot() -> Robot:
	var robot: Robot = ROBOT_SCENE.instantiate() as Robot
	add_child_autofree(robot)
	robot.set_physics_process(false)
	return robot


func _contacts(robot: Robot) -> Array[SonarContact]:
	var params: Array = get_signal_parameters(robot.sonar, "pulsed")
	if params == null or params.is_empty():
		return []
	var contacts: Array[SonarContact] = params[2]
	return contacts


func test_r_018_16_tap_and_action_charge_battery() -> void:
	_robot = _add_robot()
	var before: float = _robot.battery.get_current()
	_robot.player_input.press_sonar_pulse()
	# delta 0: no passive drain, only the pulse.
	_robot._physics_process(0.0)
	assert_almost_eq(_robot.battery.get_current(), before - _config.pulse_cost, TOLERANCE, "the HUD tap")
	assert_false(_robot.sonar.is_ready(), "the cooldown runs")
	_robot.sonar.reset()
	before = _robot.battery.get_current()
	Input.action_press(&"sonar_pulse")
	_robot._physics_process(0.0)
	Input.action_release(&"sonar_pulse")
	assert_almost_eq(_robot.battery.get_current(), before - _config.pulse_cost, TOLERANCE, "the R action")


func test_r_018_17_refused_pulse_keeps_battery() -> void:
	_robot = _add_robot()
	_robot.request_sonar_pulse()
	var before: float = _robot.battery.get_current()
	watch_signals(_robot.sonar)
	_robot.request_sonar_pulse()
	assert_signal_not_emitted(_robot.sonar, "pulsed", "on cooldown")
	_robot.sonar.reset()
	_robot.player_input.set_input_blocked(true, PlayerInput.REASON_SCREEN)
	_robot.request_sonar_pulse()
	assert_signal_not_emitted(_robot.sonar, "pulsed", "blocked")
	_robot.player_input.set_input_blocked(false, PlayerInput.REASON_SCREEN)
	_robot.battery.consume(_robot.battery.get_current())
	_robot.request_sonar_pulse()
	assert_signal_not_emitted(_robot.sonar, "pulsed", "depleted")
	assert_true(_robot.sonar.is_ready(), "no cooldown started")
	assert_almost_eq(_robot.battery.get_current(), 0.0, TOLERANCE, "nothing charged while depleted")
	assert_gt(before, 0.0, "the battery had charge before")


func test_r_018_19_one_query_per_pulse() -> void:
	_robot = _add_robot()
	var target: CountingTarget = CountingTarget.new()
	target.category = SonarContact.Category.LOOT
	add_child_autofree(target)
	_robot.player_input.set_input_blocked(true, PlayerInput.REASON_SCREEN)
	_robot.request_sonar_pulse()
	assert_eq(target.asked, 0, "a refused pulse does not walk the targets")
	_robot.player_input.set_input_blocked(false, PlayerInput.REASON_SCREEN)
	_robot.request_sonar_pulse()
	assert_eq(target.asked, 1, "one look per pulse")
	_robot.request_sonar_pulse()
	assert_eq(target.asked, 1, "nothing on cooldown")


func test_r_018_20_other_robot_not_marked() -> void:
	_robot = _add_robot()
	var other: Robot = _add_robot()
	other.global_position = _robot.global_position + Vector3(2.0, 0.0, 0.0)
	watch_signals(_robot.sonar)
	_robot.request_sonar_pulse()
	assert_eq(_contacts(_robot).size(), 0, "another player's robot is never marked")


func test_r_018_21_ready_after_respawn_and_travel() -> void:
	_robot = _add_robot()
	_robot.request_sonar_pulse()
	_robot.respawn_at(Vector3.ZERO, 10.0)
	assert_true(_robot.sonar.is_ready(), "ready after a death")
	_robot.request_sonar_pulse()
	var zone_root: Node3D = Node3D.new()
	add_child_autofree(zone_root)
	_robot.enter_zone(Vector2i(3, 3), zone_root, Vector3.ZERO)
	assert_true(_robot.sonar.is_ready(), "ready after a travel")


func test_r_018_21_cooldown_stops_while_world_frozen() -> void:
	var world: Node3D = Node3D.new()
	add_child_autofree(world)
	_robot = ROBOT_SCENE.instantiate() as Robot
	world.add_child(_robot)
	_robot.request_sonar_pulse()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	var frozen_left: float = _robot.sonar.get_cooldown_left()
	await wait_physics_frames(5)
	assert_eq(_robot.sonar.get_cooldown_left(), frozen_left, "the cooldown waits while frozen")
	world.process_mode = Node.PROCESS_MODE_INHERIT
	await wait_physics_frames(5)
	assert_lt(_robot.sonar.get_cooldown_left(), frozen_left, "and runs again")


func test_r_018_21_sonar_not_persistent() -> void:
	_robot = _add_robot()
	assert_false(_robot.sonar.is_in_group(&"persistent"), "the sonar is never saved")
	assert_false(_robot.sonar.has_method(&"to_save_data"), "it has no save data")
	assert_eq(_robot.sonar.config, _config, "its numbers come from sonar.tres")


# --- With Main: zones -------------------------------------------------------


func _start_main() -> void:
	GameManager.clear_visit_counts()
	SaveTestSupport.start_world()
	_main = MAIN_SCENE.instantiate()
	add_child_autofree(_main)
	_robot = _main.get_node("World/Players/Robot") as Robot


func _loader() -> ZoneLoader:
	return _main.get_node("%ZoneLoader") as ZoneLoader


func _travel_to(zone_id: Vector2i) -> void:
	if _loader().is_travelling():
		await wait_for_signal(_loader().travel_finished, TRAVEL_TIMEOUT_S)
	_loader().travel_to(zone_id)
	await wait_for_signal(_loader().travel_finished, TRAVEL_TIMEOUT_S)


func _targets(category: SonarContact.Category) -> Array[SonarTargetComponent]:
	var found: Array[SonarTargetComponent] = []
	for node: Node in get_tree().get_nodes_in_group(SonarTargetComponent.GROUP):
		var target: SonarTargetComponent = node as SonarTargetComponent
		if target.category == category and target.is_detectable():
			found.append(target)
	return found


## Pulses from next to at and returns the contacts.
func _pulse_next_to(at: Vector3) -> Array[SonarContact]:
	_robot.sonar.reset()
	_robot.global_position = at + Vector3(1.0, 0.0, 0.0)
	watch_signals(_robot.sonar)
	_robot.request_sonar_pulse()
	return _contacts(_robot)


func _has_contact_at(contacts: Array[SonarContact], category: SonarContact.Category, at: Vector3) -> bool:
	for contact: SonarContact in contacts:
		if contact.category == category and contact.world_position.is_equal_approx(at):
			return true
	return false


func test_r_018_18_marks_zone_enemies_boxes_and_dropped_items() -> void:
	_start_main()
	await _travel_to(GREEN_ZONE_ID)
	var enemies: Array[SonarTargetComponent] = _targets(SonarContact.Category.ENEMY)
	var loot: Array[SonarTargetComponent] = _targets(SonarContact.Category.LOOT)
	assert_gt(enemies.size(), 0, "the green zone has enemies")
	assert_gt(loot.size(), 0, "and boxes")
	if enemies.is_empty() or loot.is_empty():
		return
	var enemy_at: Vector3 = enemies[0].global_position
	assert_true(
		_has_contact_at(_pulse_next_to(enemy_at), SonarContact.Category.ENEMY, enemy_at), "an enemy in red"
	)
	var box_at: Vector3 = loot[0].global_position
	assert_true(_has_contact_at(_pulse_next_to(box_at), SonarContact.Category.LOOT, box_at), "a box in yellow")
	var spawner: DroppedItemSpawner = _main.get_node("World/DroppedItems") as DroppedItemSpawner
	var stacks: Array[ItemStack] = [ItemStack.new(DataRegistry.get_item(SCRAP_ID), 1)]
	var dropped_at: Vector3 = _robot.global_position + Vector3(-3.0, 0.0, 2.0)
	var item: DroppedItem = spawner.drop_stacks(stacks, dropped_at)
	assert_not_null(item, "an item was dropped")
	if item == null:
		return
	var item_target: SonarTargetComponent = item.find_children("*", "SonarTargetComponent", true, false)[0]
	var contacts: Array[SonarContact] = _pulse_next_to(item_target.global_position)
	assert_true(
		_has_contact_at(contacts, SonarContact.Category.LOOT, item_target.global_position),
		"a dropped item in yellow"
	)
	for contact: SonarContact in contacts:
		assert_true(
			SonarRules.is_in_range(contact.world_position, _robot.global_position, _config.range_m),
			"every mark is in range"
		)


func test_r_018_20_unloaded_zone_items_not_marked_and_works_in_base() -> void:
	_start_main()
	await _travel_to(GREEN_ZONE_ID)
	var spawner: DroppedItemSpawner = _main.get_node("World/DroppedItems") as DroppedItemSpawner
	var stacks: Array[ItemStack] = [ItemStack.new(DataRegistry.get_item(SCRAP_ID), 1)]
	var dropped_at: Vector3 = _robot.global_position + Vector3(2.0, 0.0, 0.0)
	assert_not_null(spawner.drop_stacks(stacks, dropped_at), "an item was dropped in the green zone")
	await _travel_to(BASE_ZONE_ID)
	assert_eq(_targets(SonarContact.Category.LOOT).size(), 0, "nothing of the green zone in the tree")
	watch_signals(_robot.sonar)
	_robot.request_sonar_pulse()
	assert_signal_emitted(_robot.sonar, "pulsed", "the sonar works in the base")
	assert_eq(_contacts(_robot).size(), 0, "with nothing of the green zone marked")
