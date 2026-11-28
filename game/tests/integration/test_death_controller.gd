extends GutTest
## DeathController (spec 008): the death reaction follows the fields of the
## ruleset (R-008-03), a death counts one visit of the zone (R-008-07),
## player_died comes once per death whatever emptied the battery (R-008-25),
## the inventory falls where the robot died (R-008-26), an empty one creates
## nothing (R-008-27), XP and slots stay with the NORMAL ruleset (R-008-28),
## respawn restores the battery and announces itself once (R-008-31), every
## death makes its own item (R-008-32), and the controller holds no player
## state (R-008-34).
## Spec 009: only zones that count visits (FARM) count a death; the base does
## not (R-009-52). ZONE_ID is the green zone, so the catalog knows it.
## Spec 011: a piece keeps its durability and uid when it falls and is recovered (R-011-09).
## Spec 012: the respawn charge uses the maximum with the generator bonus (R-012-13).
## Spec 014: with normal.tres the robot keeps its chassis level and slots (R-014-12).
## Spec 015: equipped arms and legs fall with the inventory, one slot per stack,
## and the Core stays when the ruleset keeps it (R-015-25 to R-015-28, R-015-47,
## R-015-51); the lethal hit wears the arms first (R-015-54).
## The robot's physics is switched off: its battery only moves when the test says.

const ROBOT_SCENE := preload("res://scenes/entities/robot.tscn")
const ITEM_SCENE := preload("res://scenes/entities/dropped_item.tscn")
const CONFIG_PATH := "res://resources/config/dropped_items.tres"
const ZONE_ID := Vector2i(0, 0)
const OTHER_ZONE_ID := Vector2i(-1, 4)
const ZONE_ORIGIN := Vector3(10.0, 0.0, 5.0)
const DEATH_POSITION := Vector3(4.0, 0.0, -3.0)
const RESPAWN_POSITION := Vector3(7.0, 0.0, 2.0)
const START_TIME := 1_000_000
const LATER_SECONDS := 120
const SCRAP := &"scrap"
const IRON := &"iron"
const CABLES := &"cables"
const SCRAP_EXTRA := 5
const IRON_AMOUNT := 20
const CABLES_AMOUNT := 7
const XP_AMOUNT := 40
const CUSTOM_RATIO := 0.5
const EXPECTED_VARIABLES: PackedStringArray = ["dropped_items", "ruleset"]

var _robot: Robot
var _pool: ObjectPool
var _spawner: DroppedItemSpawner
var _controller: DeathController
var _clock: FakeTimeService
var _zone_root: Node3D
var _listener_saw_empty_inventory: bool = false
var _listener_saw_items: int = -1


func before_each() -> void:
	GameManager.clear_visit_counts()
	_clock = FakeTimeService.new()
	_clock.now = START_TIME
	_robot = ROBOT_SCENE.instantiate() as Robot
	add_child_autofree(_robot)
	_robot.set_physics_process(false)
	_robot.global_position = DEATH_POSITION
	_zone_root = Node3D.new()
	add_child_autofree(_zone_root)
	_zone_root.global_position = ZONE_ORIGIN
	_pool = ObjectPool.new()
	_pool.scene = ITEM_SCENE
	add_child_autofree(_pool)
	_spawner = DroppedItemSpawner.new()
	_spawner.pool = _pool
	_spawner.config = load(CONFIG_PATH) as DroppedItemConfigData
	_spawner.time_service = _clock
	add_child_autofree(_spawner)
	_spawner.bind_zone(ZONE_ID, _zone_root)
	_controller = _new_controller(DataRegistry.get_ruleset(&"normal"))


func after_each() -> void:
	if EventBus.player_died.is_connected(_on_player_died):
		EventBus.player_died.disconnect(_on_player_died)
	GameManager.clear_visit_counts()


func _new_controller(ruleset: RulesetData) -> DeathController:
	var controller: DeathController = DeathController.new()
	controller.dropped_items = _spawner
	controller.ruleset = ruleset
	add_child_autofree(controller)
	controller.bind(_robot)
	return controller


func _ruleset(drops: bool, keeps_xp: bool, ratio: float) -> RulesetData:
	var ruleset: RulesetData = RulesetData.new()
	ruleset.id = &"test_mode"
	ruleset.drops_inventory = drops
	ruleset.keeps_xp = keeps_xp
	ruleset.respawn_battery_ratio = ratio
	return ruleset


func _fill_inventory() -> void:
	var scrap_max: int = DataRegistry.get_item(SCRAP).stack_max
	_robot.inventory.add(SCRAP, scrap_max + SCRAP_EXTRA)
	_robot.inventory.add(IRON, IRON_AMOUNT)
	_robot.inventory.add(CABLES, CABLES_AMOUNT)


func _equip_new(item_id: StringName) -> ItemStack:
	var piece: ItemStack = CraftingSystem.create_result(DataRegistry.get_item(item_id))
	var offered: Array[ItemStack] = [piece]
	assert_true(_robot.inventory.add_stacks(offered).ok, "the piece entered the inventory")
	var slot: int = InventoryRules.index_of_uid(_robot.inventory.get_slots(), piece.uid)
	assert_true(_robot.equip(slot).ok, "%s equipped" % item_id)
	return piece


## Durability one hit takes (BALANCE §4.1, a stat).
func _wear() -> int:
	return roundi(_robot.stats.get_stat(StatIds.DURABILITY_PER_HIT))


func _uids_in(item: DroppedItem) -> Array[String]:
	var uids: Array[String] = []
	for stack: ItemStack in item.get_contents().get_slots():
		if stack != null and not stack.uid.is_empty():
			uids.append(stack.uid)
	return uids


func _kill_by_consume() -> void:
	_robot.battery.consume(_robot.battery.get_current())


func _on_player_died(_player_uid: String) -> void:
	_listener_saw_empty_inventory = _robot.inventory.is_empty()
	_listener_saw_items = _spawner.get_items().size()


func test_r_008_03_reaction_follows_ruleset() -> void:
	var custom: RulesetData = _ruleset(false, false, CUSTOM_RATIO)
	_controller.ruleset = custom
	_fill_inventory()
	_robot.experience.add_xp(XP_AMOUNT)
	var scrap_before: int = _robot.inventory.count(SCRAP)
	_kill_by_consume()
	assert_push_error("Experience")
	assert_eq(_robot.inventory.count(SCRAP), scrap_before, "the inventory stays")
	assert_eq(_robot.inventory.count(IRON), IRON_AMOUNT, "every item")
	assert_eq(_spawner.get_items().size(), 0, "nothing falls")
	assert_eq(_robot.experience.get_total(), 0, "the XP is lost")
	_controller.respawn(_robot, RESPAWN_POSITION)
	assert_almost_eq(
		_robot.battery.get_current(),
		_robot.battery.get_maximum() * CUSTOM_RATIO,
		0.001,
		"the battery follows the ratio of the ruleset"
	)


func test_r_008_07_death_counts_one_visit() -> void:
	assert_eq(GameManager.get_visit_count(ZONE_ID), ZonePopulation.FIRST_VISIT, "no visit yet")
	_kill_by_consume()
	assert_eq(GameManager.get_visit_count(ZONE_ID), ZonePopulation.FIRST_VISIT + 1, "one visit")
	assert_eq(
		GameManager.get_visit_count(OTHER_ZONE_ID), ZonePopulation.FIRST_VISIT, "other zones stay"
	)


func test_r_008_25_died_once_by_drain() -> void:
	watch_signals(EventBus)
	var gait: LocomotionSystem.Gait = LocomotionSystem.Gait.IDLE
	var rate: float = _robot.battery.drain_per_second(gait)
	var seconds: float = _robot.battery.get_maximum() / rate + 1.0
	_robot.battery.tick(seconds, gait)
	_robot.battery.tick(seconds, gait)
	assert_true(_robot.battery.is_depleted(), "the drain emptied the battery")
	assert_signal_emit_count(EventBus, "player_died", 1, "announced once")
	assert_signal_emitted_with_parameters(EventBus, "player_died", [_robot.player_uid])


func test_r_008_25_died_once_by_swing() -> void:
	var cost: float = _robot.melee.attack.battery_cost
	_robot.battery.consume(_robot.battery.get_current() - cost * 0.5)
	assert_false(_robot.battery.is_depleted(), "some battery left, less than a swing costs")
	watch_signals(EventBus)
	_robot.melee.tick(0.0, true, false, false)
	assert_true(_robot.battery.is_depleted(), "the swing emptied the battery")
	assert_signal_emit_count(EventBus, "player_died", 1, "announced once")
	assert_signal_emitted_with_parameters(EventBus, "player_died", [_robot.player_uid])


func test_r_008_25_died_once_by_hit() -> void:
	var attacker: Node3D = Node3D.new()
	add_child_autofree(attacker)
	watch_signals(EventBus)
	_robot.receive_hit(_robot.battery.get_current() + 10.0, attacker)
	_robot.receive_hit(10.0, attacker)
	assert_true(_robot.battery.is_depleted(), "the hit emptied the battery")
	assert_signal_emit_count(EventBus, "player_died", 1, "announced once")
	assert_signal_emitted_with_parameters(EventBus, "player_died", [_robot.player_uid])


func test_r_008_26_inventory_falls_where_it_died() -> void:
	_fill_inventory()
	var scrap_total: int = _robot.inventory.count(SCRAP)
	EventBus.player_died.connect(_on_player_died)
	_kill_by_consume()
	var items: Array[DroppedItem] = _spawner.get_items()
	assert_eq(items.size(), 1, "one dropped item")
	if items.size() != 1:
		return
	var contents: InventoryComponent = items[0].get_contents()
	assert_almost_eq(items[0].global_position, DEATH_POSITION, Vector3.ONE * 0.001, "where it died")
	assert_eq(contents.count(SCRAP), scrap_total, "all the scrap")
	assert_eq(contents.count(IRON), IRON_AMOUNT, "all the iron")
	assert_eq(contents.count(CABLES), CABLES_AMOUNT, "all the cables")
	assert_true(_robot.inventory.is_empty(), "the robot carries nothing")
	assert_true(_listener_saw_empty_inventory, "listeners of player_died see it already empty")
	assert_eq(_listener_saw_items, 1, "and the item already on the ground")


func test_r_008_27_empty_inventory_creates_nothing() -> void:
	# Nothing equipped that falls either (R-015-51).
	var _taken: Array[ItemStack] = _robot.equipment.take_slots(
		[PieceData.SlotType.ARMS, PieceData.SlotType.LEGS]
	)
	watch_signals(EventBus)
	_kill_by_consume()
	assert_eq(_spawner.get_items().size(), 0, "no dropped item")
	assert_false(_spawner.is_checking_expiry(), "nothing to expire")
	assert_signal_emit_count(EventBus, "player_died", 1, "the death is still announced")


func test_r_008_28_xp_and_slots_unchanged() -> void:
	_fill_inventory()
	_robot.experience.add_xp(XP_AMOUNT)
	var slots: int = _robot.inventory.get_slot_count()
	_kill_by_consume()
	assert_eq(_robot.experience.get_total(), XP_AMOUNT, "the XP stays")
	assert_eq(_robot.inventory.get_slot_count(), slots, "the slots stay")
	_controller.respawn(_robot, RESPAWN_POSITION)
	assert_eq(_robot.experience.get_total(), XP_AMOUNT, "also after the respawn")
	assert_eq(_robot.inventory.get_slot_count(), slots, "and its slots")


func test_r_014_12_death_keeps_level_and_slots() -> void:
	var levels: ChassisLevelData = _robot.chassis_levels
	var last_level: int = levels.get_level_count()
	_robot.experience.add_xp(levels.get_xp_required(last_level))
	var slots: int = levels.get_inventory_slots(last_level)
	assert_gt(slots, levels.get_inventory_slots(ChassisLevelData.FIRST_LEVEL), "more slots than level 1")
	assert_eq(_robot.inventory.get_slot_count(), slots, "the robot has the slots of the last level")
	_fill_inventory()
	_kill_by_consume()
	_controller.respawn(_robot, RESPAWN_POSITION)
	assert_eq(_robot.experience.get_level(), last_level, "the level stays after the respawn")
	assert_eq(_robot.inventory.get_slot_count(), slots, "and so do its slots")
	assert_true(_robot.inventory.is_empty(), "the inventory fell where the robot died")
	assert_eq(_spawner.get_items().size(), 1, "as one dropped item")


func test_r_008_31_respawn_restores_battery_and_emits_once() -> void:
	var custom: RulesetData = _ruleset(true, true, CUSTOM_RATIO)
	_controller.ruleset = custom
	_kill_by_consume()
	_robot.velocity = Vector3(3.0, 0.0, 3.0)
	watch_signals(EventBus)
	_controller.respawn(_robot, RESPAWN_POSITION)
	assert_almost_eq(_robot.global_position, RESPAWN_POSITION, Vector3.ONE * 0.001, "at the point")
	assert_eq(_robot.velocity, Vector3.ZERO, "standing still")
	assert_almost_eq(
		_robot.battery.get_current(),
		_robot.battery.get_maximum() * CUSTOM_RATIO,
		0.001,
		"battery = maximum x ratio"
	)
	assert_signal_emit_count(EventBus, "player_respawned", 1, "announced once")
	assert_signal_emitted_with_parameters(EventBus, "player_respawned", [_robot.player_uid])


func test_r_008_31_respawn_of_living_robot_reports_error() -> void:
	_robot.battery.consume(10.0)
	var battery_before: float = _robot.battery.get_current()
	watch_signals(EventBus)
	_controller.respawn(_robot, RESPAWN_POSITION)
	assert_push_error("DeathController")
	assert_almost_eq(_robot.global_position, DEATH_POSITION, Vector3.ONE * 0.001, "not moved")
	assert_eq(_robot.battery.get_current(), battery_before, "battery unchanged")
	assert_signal_not_emitted(EventBus, "player_respawned")


func test_r_008_32_second_death_makes_its_own_item() -> void:
	_fill_inventory()
	_kill_by_consume()
	_controller.respawn(_robot, RESPAWN_POSITION)
	_robot.inventory.add(IRON, CABLES_AMOUNT)
	_clock.now += LATER_SECONDS
	_kill_by_consume()
	var items: Array[DroppedItem] = _spawner.get_items()
	assert_eq(items.size(), 2, "one item per death")
	if items.size() != 2:
		return
	assert_ne(items[0].uid, items[1].uid, "different uid")
	assert_eq(items[0].dropped_at_unix, START_TIME, "the first keeps its time")
	assert_eq(items[1].dropped_at_unix, START_TIME + LATER_SECONDS, "the second has its own")
	assert_eq(items[0].get_contents().count(IRON), IRON_AMOUNT, "the first is untouched")
	assert_eq(items[1].get_contents().count(IRON), CABLES_AMOUNT, "the second holds the new items")
	assert_eq(items[1].get_contents().count(SCRAP), 0, "and nothing of the first")


func test_r_008_34_controller_holds_no_player_state() -> void:
	var script: Script = _controller.get_script() as Script
	assert_not_null(script, "the controller has a script")
	if script == null:
		return
	var variables: PackedStringArray = PackedStringArray()
	for property: Dictionary in script.get_script_property_list():
		var usage: int = property["usage"]
		var property_name: String = property["name"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			variables.append(property_name)
	variables.sort()
	var expected: PackedStringArray = EXPECTED_VARIABLES.duplicate()
	expected.sort()
	assert_eq(variables, expected, "only the spawner and the ruleset")


func test_r_008_pending_impact_cancelled_at_death() -> void:
	_robot.melee.tick(0.0, true, false, false)
	assert_true(_robot.melee.is_impact_pending(), "mid-swing")
	_kill_by_consume()
	assert_false(_robot.melee.is_impact_pending(), "a dead robot does not hit")


func test_r_008_controller_without_ruleset_reports_error() -> void:
	_controller.ruleset = null
	_fill_inventory()
	watch_signals(EventBus)
	_kill_by_consume()
	assert_push_error("DeathController")
	assert_signal_not_emitted(EventBus, "player_died")
	assert_eq(_spawner.get_items().size(), 0, "nothing was dropped")


func test_r_009_52_base_death_counts_no_visit() -> void:
	var base: ZoneData = DataRegistry.get_base_zone()
	assert_not_null(base, "the catalog has a base")
	if base == null:
		return
	_spawner.bind_zone(base.zone_id, _zone_root)
	watch_signals(GameManager)
	_kill_by_consume()
	assert_eq(GameManager.get_visit_count(base.zone_id), ZonePopulation.FIRST_VISIT, "no visit")
	assert_signal_not_emitted(GameManager, "zone_visit_counted", "nothing to repopulate")


func test_r_009_52_unknown_zone_counts_nothing_and_reports() -> void:
	_spawner.bind_zone(OTHER_ZONE_ID, _zone_root)
	_kill_by_consume()
	assert_eq(GameManager.get_visit_count(OTHER_ZONE_ID), ZonePopulation.FIRST_VISIT, "no visit")
	assert_push_error("unknown zone")


# --- Pieces (spec 011) --------------------------------------------------------

func test_r_011_09_death_drops_and_recovers_piece() -> void:
	var piece: ItemStack = CraftingSystem.create_result(DataRegistry.get_item(&"basic_legs"))
	piece.durability = 65
	var offered: Array[ItemStack] = [piece]
	assert_true(_robot.inventory.add_stacks(offered).ok, "the robot carries the piece")
	_kill_by_consume()
	var items: Array[DroppedItem] = _spawner.get_items()
	assert_eq(items.size(), 1, "one dropped item")
	if items.size() != 1:
		return
	var fallen: Array[ItemStack] = items[0].get_contents().get_slots()
	assert_not_null(fallen[0], "the piece fell")
	if fallen[0] != null:
		assert_eq(fallen[0].durability, 65, "durability kept when it falls")
		assert_eq(fallen[0].uid, piece.uid, "uid kept when it falls")
	_controller.respawn(_robot, RESPAWN_POSITION)
	# Recovered as the container screen moves it (spec 015, R-015-46).
	var _taken: InventoryAddResult = _robot.inventory.take_from(items[0].get_contents(), [0])
	var recovered: ItemStack = _robot.inventory.get_slots()[0]
	assert_not_null(recovered, "the robot has it back")
	if recovered != null:
		assert_eq(recovered.durability, 65, "durability kept when recovered")
		assert_eq(recovered.uid, piece.uid, "uid kept when recovered")


func test_r_012_13_respawn_uses_new_maximum() -> void:
	var bonus: float = 20.0
	_robot.battery.set_maximum_bonus(bonus)
	var ruleset: RulesetData = DataRegistry.get_ruleset(&"normal")
	var maximum: float = _robot.stats.get_stat(StatIds.MAX_BATTERY)
	_kill_by_consume()
	_controller.respawn(_robot, RESPAWN_POSITION)
	var expected_maximum: float = maximum + bonus
	assert_eq(_robot.battery.get_maximum(), expected_maximum, "the maximum includes the bonus")
	assert_almost_eq(
		_robot.battery.get_current(),
		expected_maximum * ruleset.respawn_battery_ratio,
		0.001,
		"the respawn charge is a share of the new maximum"
	)


# --- Equipment at death (spec 015) --------------------------------------------


func test_r_015_25_arms_and_legs_fall_core_stays() -> void:
	var arms: ItemStack = _equip_new(&"basic_arms")
	_robot.receive_hit(0.0, null)
	var legs: ItemStack = _robot.equipment.get_piece(PieceData.SlotType.LEGS)
	var core: ItemStack = _robot.equipment.get_piece(PieceData.SlotType.CORE)
	_kill_by_consume()
	var items: Array[DroppedItem] = _spawner.get_items()
	assert_eq(items.size(), 1, "one dropped item")
	if items.size() != 1:
		return
	var fallen: Array[ItemStack] = items[0].get_contents().get_slots()
	var by_uid: Dictionary[String, ItemStack] = {}
	for stack: ItemStack in fallen:
		if stack != null:
			by_uid[stack.uid] = stack
	assert_true(by_uid.has(arms.uid), "the arms fell")
	assert_true(by_uid.has(legs.uid), "the legs fell")
	if by_uid.has(arms.uid):
		assert_eq(by_uid[arms.uid].durability, arms.durability - _wear(), "with their durability after one hit")
	if by_uid.has(legs.uid):
		assert_eq(by_uid[legs.uid].durability, legs.durability, "the legs with theirs")
	assert_false(by_uid.has(core.uid), "the Core did not fall")
	assert_eq(_robot.equipment.get_piece(PieceData.SlotType.CORE).uid, core.uid, "the Core stays equipped (keeps_core)")
	assert_null(_robot.equipment.get_piece(PieceData.SlotType.ARMS), "no arms")
	assert_null(_robot.equipment.get_piece(PieceData.SlotType.LEGS), "no legs")


func test_r_015_25_no_drop_created_pieces_stay_equipped() -> void:
	_spawner.unbind_zone()
	var legs: ItemStack = _robot.equipment.get_piece(PieceData.SlotType.LEGS)
	_kill_by_consume()
	assert_push_error("DroppedItemSpawner")
	assert_eq(_spawner.get_items().size(), 0, "no zone, no dropped item")
	assert_eq(_robot.equipment.get_piece(PieceData.SlotType.LEGS).uid, legs.uid, "nothing is lost: the legs stay")


func test_r_015_26_spare_core_in_inventory_falls() -> void:
	var spare: ItemStack = CraftingSystem.create_result(DataRegistry.get_item(&"basic_core"))
	var offered: Array[ItemStack] = [spare]
	assert_true(_robot.inventory.add_stacks(offered).ok, "a spare Core in the inventory")
	_kill_by_consume()
	var items: Array[DroppedItem] = _spawner.get_items()
	assert_eq(items.size(), 1, "one dropped item")
	if items.size() == 1:
		assert_true(_uids_in(items[0]).has(spare.uid), "the spare Core falls like any stack")
	assert_false(_robot.equipment.has_piece(spare.uid), "it is not the equipped one")
	assert_not_null(_robot.equipment.get_piece(PieceData.SlotType.CORE), "the equipped Core stays")


func test_r_015_27_ruleset_without_keeps_core_drops_core() -> void:
	_controller.ruleset = _ruleset(true, true, CUSTOM_RATIO)
	var core: ItemStack = _robot.equipment.get_piece(PieceData.SlotType.CORE)
	_kill_by_consume()
	var items: Array[DroppedItem] = _spawner.get_items()
	assert_eq(items.size(), 1, "one dropped item")
	if items.size() == 1:
		assert_true(_uids_in(items[0]).has(core.uid), "the Core falls too")
	assert_null(_robot.equipment.get_piece(PieceData.SlotType.CORE), "no Core left")


func test_r_015_28_respawn_with_remaining_stats() -> void:
	var _arms: ItemStack = _equip_new(&"basic_arms")
	var base: RobotBaseStatsData = _robot.stats.base_stats
	_kill_by_consume()
	_controller.respawn(_robot, RESPAWN_POSITION)
	assert_eq(_robot.melee.attack.damage, roundi(base.attack_damage), "one arm")
	assert_eq(_robot.stats.get_stat(StatIds.WALK_SPEED), base.walk_speed, "no legs")
	assert_false(_robot.stats.get_movement().can_run, "cannot run")
	var core: PieceData = DataRegistry.get_item(&"basic_core") as PieceData
	for modifier: StatModifier in core.modifiers:
		assert_eq(_robot.stats.get_stat(modifier.stat), modifier.value, "its Core: %s" % modifier.stat)


func test_r_015_47_one_slot_per_stack_at_death() -> void:
	var _arms: ItemStack = _equip_new(&"basic_arms")
	_robot.inventory.add(SCRAP, 3)
	_robot.inventory.add(IRON, 2)
	var used: int = InventoryRules.count_used_slots(_robot.inventory.get_slots())
	_kill_by_consume()
	var items: Array[DroppedItem] = _spawner.get_items()
	assert_eq(items.size(), 1, "one dropped item")
	if items.size() == 1:
		assert_eq(items[0].get_contents().get_slot_count(), used + 2, "the inventory stacks plus arms and legs")


func test_r_015_51_only_pieces_create_drop() -> void:
	assert_true(_robot.inventory.is_empty(), "an empty inventory")
	var legs: ItemStack = _robot.equipment.get_piece(PieceData.SlotType.LEGS)
	_kill_by_consume()
	var items: Array[DroppedItem] = _spawner.get_items()
	assert_eq(items.size(), 1, "the legs make a dropped item")
	if items.size() == 1:
		assert_eq(items[0].get_contents().get_slot_count(), 1, "one slot: the legs")
		assert_eq(_uids_in(items[0]), [legs.uid] as Array[String], "holding the legs")


func test_r_015_54_lethal_hit_wears_arms_not_core() -> void:
	var arms: ItemStack = _equip_new(&"basic_arms")
	var core: ItemStack = _robot.equipment.get_piece(PieceData.SlotType.CORE)
	_robot.battery.consume(_robot.battery.get_current() - 1.0)
	_robot.receive_hit(5.0, null)
	assert_true(_robot.battery.is_depleted(), "the hit killed the robot")
	assert_eq(_robot.equipment.get_piece(PieceData.SlotType.CORE).durability, core.durability, "the Core is not worn")
	var items: Array[DroppedItem] = _spawner.get_items()
	assert_eq(items.size(), 1, "one dropped item")
	if items.size() != 1:
		return
	for stack: ItemStack in items[0].get_contents().get_slots():
		if stack != null and stack.uid == arms.uid:
			assert_eq(stack.durability, arms.durability - _wear(), "the lethal hit wore the arms")


# --- Spec 017: memories at death -------------------------------------------------


func test_r_017_33_death_keeps_engrams_active() -> void:
	_robot.experience.add_xp(_robot.chassis_levels.get_xp_required(3))
	assert_true(_robot.install_engram(0, &"efficient_cell").ok, "installed")
	var learned: Array[EngramData] = _robot.engrams.get_learned()
	var drain: float = _robot.stats.get_stat(StatIds.PASSIVE_DRAIN)
	_fill_inventory()
	_kill_by_consume()
	assert_eq(_robot.engrams.get_learned(), learned, "the learned memories do not change")
	assert_eq(_robot.engrams.get_installed()[0].id, &"efficient_cell", "still installed")
	assert_eq(_robot.get_active_engram_slots(), 1, "the Normal ruleset keeps the Core: still active")
	assert_almost_eq(_robot.stats.get_stat(StatIds.PASSIVE_DRAIN), drain, 0.0001, "the memory still counts")
