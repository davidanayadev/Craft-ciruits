extends GutTest
## EngramRules (spec 017, plan D8): pure rules of the Core slots. Active slots
## are the minimum of the open ones and the Core's (R-017-12), a memory installs
## only if learned, not installed and into an active slot (R-017-15, R-017-18),
## and only the memories of active slots change stats (R-017-21).

const CHASSIS_LEVELS_PATH := "res://resources/progression/chassis_levels.tres"


func _engram(id: StringName, stat: StringName = StatIds.PASSIVE_DRAIN, value: float = 0.5) -> EngramData:
	var engram: EngramData = EngramData.new()
	engram.id = id
	var modifier: StatModifier = StatModifier.new()
	modifier.stat = stat
	modifier.op = StatModifier.Op.MULTIPLY
	modifier.value = value
	engram.modifiers = [modifier]
	return engram


func _core(engram_slots: int) -> ItemStack:
	var piece: PieceData = PieceData.new()
	piece.id = &"test_core"
	piece.stack_max = 1
	piece.slot_type = PieceData.SlotType.CORE
	piece.engram_slots = engram_slots
	return ItemStack.new(piece, 1)


func _free_slots(count: int) -> Array[EngramData]:
	var installed: Array[EngramData] = []
	installed.resize(count)
	return installed


func test_r_017_12_active_is_min_of_open_and_core() -> void:
	assert_eq(EngramRules.active_slot_count(1, _core(3)), 1, "level opens 1 of the Core's 3")
	assert_eq(EngramRules.active_slot_count(3, _core(3)), 3, "all open, all supported")
	assert_eq(EngramRules.active_slot_count(3, _core(2)), 2, "a Core with fewer slots turns off the last ones")
	assert_eq(EngramRules.active_slot_count(0, _core(3)), 0, "no slot open yet")


func test_r_017_12_no_core_no_active_slots() -> void:
	assert_eq(EngramRules.active_slot_count(3, null), 0, "no Core, no active slot")


func test_r_017_12_active_limited_to_component_slots() -> void:
	var alpha: EngramData = _engram(&"alpha")
	var learned: Array[EngramData] = [alpha]
	var none: Array[EngramData] = []
	var result: ActionResult = EngramRules.check_install(learned, none, 0, alpha, 3)
	assert_false(result.ok, "no slot in the component, whatever the active count")
	assert_push_error("slot 0")
	var installed: Array[EngramData] = [alpha]
	assert_eq(EngramRules.active_modifiers(installed, 5).size(), 1, "5 active, but only 1 slot exists")


func test_r_017_15_install_in_free_active_slot() -> void:
	var alpha: EngramData = _engram(&"alpha")
	var learned: Array[EngramData] = [alpha]
	var result: ActionResult = EngramRules.check_install(learned, _free_slots(3), 0, alpha, 1)
	assert_true(result.ok, "learned, not installed, slot 0 active")
	var beta: EngramData = _engram(&"beta")
	var installed: Array[EngramData] = [beta, null, null]
	learned.append(beta)
	var replace: ActionResult = EngramRules.check_install(learned, installed, 0, alpha, 1)
	assert_true(replace.ok, "replacing the memory of an active slot is allowed (R-017-16)")


func test_r_017_18_refuses_not_learned() -> void:
	var alpha: EngramData = _engram(&"alpha")
	var learned: Array[EngramData] = []
	var result: ActionResult = EngramRules.check_install(learned, _free_slots(3), 0, alpha, 3)
	assert_false(result.ok, "alpha is not learned")
	assert_eq(result.error_key, EngramRules.ERR_ENGRAM_NOT_LEARNED)


func test_r_017_18_refuses_already_installed() -> void:
	var alpha: EngramData = _engram(&"alpha")
	var learned: Array[EngramData] = [alpha]
	var installed: Array[EngramData] = [alpha, null, null]
	var other_slot: ActionResult = EngramRules.check_install(learned, installed, 1, alpha, 3)
	assert_eq(other_slot.error_key, EngramRules.ERR_ENGRAM_ALREADY_INSTALLED, "installed in slot 0")
	var same_slot: ActionResult = EngramRules.check_install(learned, installed, 0, alpha, 3)
	assert_eq(same_slot.error_key, EngramRules.ERR_ENGRAM_ALREADY_INSTALLED, "also in the same slot")


func test_r_017_18_refuses_inactive_slot() -> void:
	var alpha: EngramData = _engram(&"alpha")
	var learned: Array[EngramData] = [alpha]
	var closed: ActionResult = EngramRules.check_install(learned, _free_slots(3), 1, alpha, 1)
	assert_eq(closed.error_key, EngramRules.ERR_ENGRAM_SLOT_NOT_ACTIVE, "slot 1 is not active at 1 active slot")
	var no_core: ActionResult = EngramRules.check_install(learned, _free_slots(3), 0, alpha, 0)
	assert_eq(no_core.error_key, EngramRules.ERR_ENGRAM_SLOT_NOT_ACTIVE, "no active slot without a Core")


func test_r_017_18_invalid_requests() -> void:
	var alpha: EngramData = _engram(&"alpha")
	var learned: Array[EngramData] = [alpha]
	var out_of_range: ActionResult = EngramRules.check_install(learned, _free_slots(3), 3, alpha, 3)
	assert_eq(out_of_range.error_key, ActionResult.ERR_INVALID_REQUEST, "slot 3 does not exist")
	assert_push_error("slot 3")
	var negative: ActionResult = EngramRules.check_install(learned, _free_slots(3), -1, alpha, 3)
	assert_eq(negative.error_key, ActionResult.ERR_INVALID_REQUEST, "slot -1 does not exist")
	assert_push_error("slot -1")
	var no_engram: ActionResult = EngramRules.check_install(learned, _free_slots(3), 0, null, 3)
	assert_eq(no_engram.error_key, ActionResult.ERR_INVALID_REQUEST, "no memory")
	assert_push_error("no memory to install")


func test_r_017_21_only_active_slots_count() -> void:
	var alpha: EngramData = _engram(&"alpha", StatIds.PASSIVE_DRAIN)
	var beta: EngramData = _engram(&"beta", StatIds.WALK_DRAIN)
	var installed: Array[EngramData] = [alpha, null, beta]
	var two_active: Array[StatModifier] = EngramRules.active_modifiers(installed, 2)
	assert_eq(two_active.size(), 1, "beta in slot 2 is not active")
	if two_active.size() == 1:
		assert_eq(two_active[0].stat, StatIds.PASSIVE_DRAIN, "alpha's modifier")
	var all_active: Array[StatModifier] = EngramRules.active_modifiers(installed, 3)
	assert_eq(all_active.size(), 2, "both active, the free slot gives nothing")
	if all_active.size() == 2:
		assert_eq(all_active[1].stat, StatIds.WALK_DRAIN, "slot order")
	assert_eq(EngramRules.active_modifiers(installed, 0).size(), 0, "no Core, no modifier")


func test_r_017_09_learned_up_to_level() -> void:
	var levels: ChassisLevelData = load(CHASSIS_LEVELS_PATH) as ChassisLevelData
	var catalog: DataCatalog = DataRegistry.get_catalog()
	var at_1: Array[EngramData] = EngramRules.learned_up_to(1, levels, catalog)
	assert_eq(at_1.size(), 1, "level 1 teaches one memory")
	if at_1.size() == 1:
		assert_eq(at_1[0].id, &"efficient_cell", "level 1 teaches efficient cell (ACTION_PLAN 3.4)")
	assert_eq(EngramRules.learned_up_to(2, levels, catalog).size(), 1, "level 2 opens a slot, teaches none")
	var at_5: Array[EngramData] = EngramRules.learned_up_to(5, levels, catalog)
	var ids: Array[StringName] = []
	for engram: EngramData in at_5:
		ids.append(engram.id)
	assert_eq(ids, [&"efficient_cell", &"agile_servos", &"reinforced_fist", &"economic_strike"], "level order")
	assert_eq(EngramRules.learned_up_to(10, levels, catalog).size(), 7, "every memory at level 10")


func test_r_017_09_learned_up_to_invalid_table() -> void:
	var levels: ChassisLevelData = ChassisLevelData.new()
	levels.xp_required = [0]
	levels.inventory_slots = [5]
	assert_eq(EngramRules.learned_up_to(1, levels, DataRegistry.get_catalog()).size(), 0, "a table with no rewards")
	assert_push_error("invalid")
	assert_eq(EngramRules.learned_up_to(1, null, DataRegistry.get_catalog()).size(), 0, "no table")
	assert_push_error("no chassis level table")
