extends GutTest
## XP sources that are not kills (spec 017): crafting a piece and repairing at
## the bench (R-017-34, R-017-35) and taking looted stacks (R-017-36 to
## R-017-39), all through ExperienceComponent.add_xp (R-017-40). Values come
## from the real xp_rewards.tres (BALANCE §6.2).

const ROBOT_SCENE := preload("res://scenes/entities/robot.tscn")
const BENCH_SCENE := preload("res://scenes/base/repair_bench.tscn")
const XP_REWARDS_PATH := "res://resources/progression/xp_rewards.tres"
const FAR := Vector3(60.0, 0.0, 60.0)

var _robot: Robot
var _bench: RepairBench
var _rewards: XpRewardData


func before_each() -> void:
	_rewards = load(XP_REWARDS_PATH) as XpRewardData
	_robot = ROBOT_SCENE.instantiate() as Robot
	add_child_autofree(_robot)
	_robot.global_position = FAR
	_robot.set_physics_process(false)
	_bench = BENCH_SCENE.instantiate() as RepairBench
	add_child_autofree(_bench)


func _give_cost(recipe: RecipeData) -> void:
	var cost: Dictionary[StringName, int] = CraftingSystem.cost_of(recipe)
	for item_id: StringName in cost:
		_robot.inventory.add(item_id, cost[item_id])


## A crafted piece at durability in the inventory, with what its repair costs.
func _give_damaged(piece_id: StringName, durability: int) -> ItemStack:
	var piece: ItemStack = CraftingSystem.create_result(DataRegistry.get_item(piece_id))
	piece.durability = durability
	var offered: Array[ItemStack] = [piece]
	assert_true(_robot.inventory.add_stacks(offered).ok, "test setup: the piece fits")
	_give_repair_cost(piece)
	return piece


func _give_repair_cost(piece: ItemStack) -> void:
	var cost: Dictionary[StringName, int] = CraftingSystem.repair_cost(piece, DataRegistry.get_catalog().repair_costs)
	for item_id: StringName in cost:
		_robot.inventory.add(item_id, cost[item_id])


func test_r_017_34_bench_craft_gives_xp() -> void:
	var recipe: RecipeData = DataRegistry.get_recipe(&"basic_arms")
	_give_cost(recipe)
	assert_true(_bench.craft(_robot, recipe).ok, "crafted")
	assert_eq(_robot.experience.get_total(), _rewards.craft_piece, "crafting a piece (BALANCE §6.2)")


func test_r_017_34_structure_craft_gives_none() -> void:
	EventBus.item_crafted.emit(&"charging_station", _robot.player_uid)
	assert_eq(_robot.experience.get_total(), 0, "building a structure gives no XP")


func test_r_017_35_repair_equipped_and_inventory() -> void:
	var piece: ItemStack = _give_damaged(&"basic_arms", 50)
	assert_true(_bench.repair(_robot, piece.uid).ok, "inventory piece repaired")
	assert_eq(_robot.experience.get_total(), _rewards.repair_piece, "repairing a piece (BALANCE §6.2)")
	_robot.receive_hit(0.0, null)
	var legs: ItemStack = _robot.equipment.get_piece(PieceData.SlotType.LEGS)
	_give_repair_cost(legs)
	assert_true(_bench.repair(_robot, legs.uid).ok, "equipped legs repaired")
	assert_eq(_robot.experience.get_total(), 2 * _rewards.repair_piece, "an equipped piece gives it too")


func test_r_017_40_sources_use_add_xp() -> void:
	watch_signals(_robot.experience)
	watch_signals(_robot.engrams)
	var missing: int = _robot.chassis_levels.get_xp_required(3) - _rewards.repair_piece
	_robot.experience.add_xp(missing)
	assert_signal_emit_count(_robot.experience, "level_up", 1, "level 2")
	var piece: ItemStack = _give_damaged(&"basic_arms", 50)
	assert_true(_bench.repair(_robot, piece.uid).ok, "repaired")
	assert_eq(_robot.experience.get_level(), 3, "the repair XP crosses into level 3")
	assert_signal_emit_count(_robot.experience, "xp_changed", 2, "xp_changed per gain")
	assert_signal_emit_count(_robot.experience, "level_changed", 2, "level_changed per level-up")
	assert_signal_emit_count(_robot.experience, "level_up", 2, "level_up")
	assert_signal_emitted_with_parameters(_robot.engrams, "engram_learned", [DataRegistry.get_engram(&"agile_servos")])


func test_r_017_40_other_player_events_give_nothing() -> void:
	var other: String = "ffffffffffffffffffffffffffffffff"
	EventBus.item_crafted.emit(&"basic_arms", other)
	EventBus.piece_repaired.emit("some-piece", other)
	assert_eq(_robot.experience.get_total(), 0, "another player's facts give this one nothing")


# --- Loot (R-017-36 to R-017-39) ------------------------------------------------

const BASIC_BOX_PATH := "res://resources/loot/basic_box.tres"
const HOSTILE_DROP_PATH := "res://resources/loot/hostile_robot_drop.tres"
const HOSTILE_PIECE_DROP_PATH := "res://resources/piece_drops/hostile_robot_piece_drop.tres"
const DROPPED_ITEM_SCENE := preload("res://scenes/entities/dropped_item.tscn")
const CONTAINER_SCREEN_SCENE := preload("res://scenes/ui/container_screen.tscn")
const DROPPED_CONFIG_PATH := "res://resources/config/dropped_items.tres"
const FARM_ZONE := Vector2i(0, 0)


## A container holding the stacks of a roll, as a loot box keeps them.
func _box_with(stacks: Array[ItemStack]) -> InventoryComponent:
	var box: InventoryComponent = InventoryComponent.new()
	add_child_autofree(box)
	box.set_slot_count(stacks.size())
	assert_true(box.add_stacks(stacks).ok, "test setup: the roll is in the box")
	return box


func _rolled(table_path: String, roll_seed: int) -> Array[ItemStack]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = roll_seed
	return LootSystem.roll(load(table_path) as LootTableData, rng)


func _all_slots(inventory: InventoryComponent) -> Array[int]:
	var slots: Array[int] = []
	slots.assign(range(inventory.get_slot_count()))
	return slots


func _spawner() -> DroppedItemSpawner:
	var pool: ObjectPool = ObjectPool.new()
	pool.scene = DROPPED_ITEM_SCENE
	add_child_autofree(pool)
	var spawner: DroppedItemSpawner = DroppedItemSpawner.new()
	spawner.pool = pool
	spawner.config = load(DROPPED_CONFIG_PATH) as DroppedItemConfigData
	spawner.time_service = FakeTimeService.new()
	add_child_autofree(spawner)
	var root: Node3D = Node3D.new()
	add_child_autofree(root)
	spawner.bind_zone(FARM_ZONE, root)
	return spawner


func test_r_017_36_box_stacks_give_one_xp_each() -> void:
	var stacks: Array[ItemStack] = _rolled(BASIC_BOX_PATH, 7)
	assert_gt(stacks.size(), 1, "test setup: a roll of several stacks")
	var box: InventoryComponent = _box_with(stacks)
	watch_signals(EventBus)
	assert_true(_robot.inventory.take_from(box, _all_slots(box)).ok, "everything taken")
	assert_eq(_robot.experience.get_total(), stacks.size() * _rewards.loot_stack, "one XP per stack (BALANCE §6.2)")
	assert_signal_emit_count(EventBus, "loot_claimed", stacks.size(), "one fact per stack")
	assert_signal_emitted_with_parameters(EventBus, "loot_claimed", [stacks.back().item.id, _robot.player_uid])


func test_r_017_36_part_of_a_stack_gives_its_xp() -> void:
	var scrap: ItemStack = ItemStack.new(DataRegistry.get_item(&"scrap"), 6)
	scrap.unclaimed_loot = true
	var box: InventoryComponent = _box_with([scrap])
	assert_true(box.transfer_to(_robot.inventory, 0, 2).ok, "2 of 6")
	assert_eq(_robot.experience.get_total(), _rewards.loot_stack, "a part gives the stack's XP")
	assert_true(box.transfer_to(_robot.inventory, 0, 4).ok, "the rest")
	assert_eq(_robot.experience.get_total(), _rewards.loot_stack, "once per stack")


func test_r_017_36_enemy_drop_gives_xp() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var piece_drop: PieceDropData = (load(HOSTILE_PIECE_DROP_PATH) as PieceDropData).duplicate() as PieceDropData
	piece_drop.chance_percent = 100
	var stacks: Array[ItemStack] = LootSystem.roll_enemy_drop(load(HOSTILE_DROP_PATH) as LootTableData, piece_drop, rng)
	var item: DroppedItem = _spawner().drop_stacks(stacks, Vector3.ZERO)
	_robot.inventory.set_slot_count(8)
	assert_true(_robot.inventory.take_from(item.get_contents(), _all_slots(item.get_contents())).ok, "taken")
	assert_eq(_robot.experience.get_total(), stacks.size() * _rewards.loot_stack, "materials and the piece")


func test_r_017_37_put_back_and_take_gives_nothing() -> void:
	var box: InventoryComponent = _box_with(_rolled(BASIC_BOX_PATH, 7))
	box.set_slot_count(box.get_slot_count() + 1)
	_robot.inventory.take_from(box, _all_slots(box))
	var earned: int = _robot.experience.get_total()
	assert_true(_robot.inventory.transfer_to(box, 0, _robot.inventory.get_slots()[0].quantity).ok, "left in the box")
	_robot.inventory.take_from(box, _all_slots(box))
	assert_eq(_robot.experience.get_total(), earned, "taking it again gives nothing")


func test_r_017_37_own_death_drop_gives_nothing() -> void:
	var box: InventoryComponent = _box_with(_rolled(BASIC_BOX_PATH, 7))
	_robot.inventory.take_from(box, _all_slots(box))
	var earned: int = _robot.experience.get_total()
	var spawner: DroppedItemSpawner = _spawner()
	var dead: DroppedItem = spawner.drop_inventory(_robot.inventory, Vector3.ZERO)
	_robot.inventory.take_from(dead.get_contents(), _all_slots(dead.get_contents()))
	assert_eq(_robot.experience.get_total(), earned, "picking up the own death drop gives nothing")


func test_r_017_37_thrown_stack_gives_nothing() -> void:
	_robot.inventory.add(&"scrap", 5)
	var spawner: DroppedItemSpawner = _spawner()
	assert_true(spawner.drop_from_slot(_robot.inventory, 0, 3, Vector3.ZERO).ok, "thrown")
	var thrown: DroppedItem = spawner.get_items().back()
	_robot.inventory.take_from(thrown.get_contents(), _all_slots(thrown.get_contents()))
	assert_eq(_robot.experience.get_total(), 0, "a thrown stack is not loot")


func test_r_017_36_level_up_with_container_screen_open() -> void:
	var stacks: Array[ItemStack] = _rolled(BASIC_BOX_PATH, 7)
	var box: InventoryComponent = _box_with(stacks)
	_robot.experience.add_xp(_robot.chassis_levels.get_xp_required(5) - 1)
	assert_eq(_robot.inventory.get_slot_count(), 5, "level 4: 5 slots")
	var screen: ContainerScreen = CONTAINER_SCREEN_SCENE.instantiate() as ContainerScreen
	add_child_autofree(screen)
	screen.setup({
		ContainerScreen.CONTEXT_CONTAINER: box,
		ContainerScreen.CONTEXT_INVENTORY: _robot.inventory,
		ContainerScreen.CONTEXT_KIND: ContainerScreen.Kind.LOOT_BOX,
	})
	(screen.get_node("%TakeAllButton") as Button).pressed.emit()
	await wait_process_frames(2)
	assert_eq(_robot.experience.get_level(), 5, "the loot XP raised the level with the screen open")
	assert_eq(_robot.inventory.get_slot_count(), 6, "the inventory grew")
	var grid: InventoryGrid = screen.get_node("%PlayerGrid") as InventoryGrid
	var cells: int = 0
	for child: Node in grid.get_children():
		if child is InventorySlotView and not child.is_queued_for_deletion():
			cells += 1
	assert_eq(cells, 6, "the open screen shows the new slot")
