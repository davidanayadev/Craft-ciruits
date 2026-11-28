extends GutTest
## ChassisLevelData (R-005-02): the chassis table of BALANCE §6.1 lives in one
## .tres, the only source of the inventory slot count. Spec 014: 10 levels
## (R-014-01), first threshold 0 and slots that never decrease (R-014-02).
## The expected values mirror BALANCE.md §6.1; update both together.

const CHASSIS_LEVELS_PATH := "res://resources/progression/chassis_levels.tres"
const EXPECTED_XP: Array[int] = [0, 50, 150, 300, 500, 750, 1000, 1300, 1650, 2000]
const EXPECTED_SLOTS: Array[int] = [5, 5, 5, 5, 6, 7, 8, 8, 8, 8]


func _new_levels(xp_required: Array[int], inventory_slots: Array[int]) -> ChassisLevelData:
	var levels: ChassisLevelData = ChassisLevelData.new()
	levels.xp_required = xp_required
	levels.inventory_slots = inventory_slots
	return levels


func test_r_005_02_levels_match_balance() -> void:
	var levels: ChassisLevelData = load(CHASSIS_LEVELS_PATH) as ChassisLevelData
	assert_not_null(levels, "chassis_levels.tres exists and is a ChassisLevelData")
	if levels == null:
		return
	assert_eq(levels.xp_required, EXPECTED_XP, "total XP per level (BALANCE §6.1)")
	assert_eq(levels.inventory_slots, EXPECTED_SLOTS, "inventory slots per level (BALANCE §6.1)")
	assert_eq(levels.get_level_count(), EXPECTED_SLOTS.size(), "one entry per level")
	assert_eq(levels.validate().size(), 0, "the table is valid: %s" % levels.validate())
	for index: int in EXPECTED_SLOTS.size():
		var level: int = ChassisLevelData.FIRST_LEVEL + index
		assert_eq(levels.get_inventory_slots(level), EXPECTED_SLOTS[index], "slots at level %d" % level)
		assert_eq(levels.get_xp_required(level), EXPECTED_XP[index], "XP to reach level %d" % level)


func test_r_005_02_validate_rejects_bad_tables() -> void:
	assert_eq(_new_levels([0, 10], [5, 7]).validate().size(), 0, "a valid table has no problems")
	assert_gt(_new_levels([], []).validate().size(), 0, "no levels")
	assert_gt(_new_levels([0, 10], [5]).validate().size(), 0, "arrays of different size")
	assert_gt(_new_levels([0, 0], [5, 7]).validate().size(), 0, "XP that does not increase")
	assert_gt(_new_levels([0, 10], [7, 5]).validate().size(), 0, "slots that decrease")


func test_r_005_02_level_out_of_range_reports_error() -> void:
	var levels: ChassisLevelData = _new_levels([0, 10], [5, 7])
	assert_eq(levels.get_inventory_slots(0), 0, "below the first level")
	assert_push_error("level 0")
	assert_eq(levels.get_inventory_slots(3), 0, "above the last level")
	assert_push_error("level 3")
	assert_eq(levels.get_xp_required(0), 0, "XP below the first level")
	assert_push_error("level 0")
	assert_eq(levels.get_xp_required(3), 0, "XP above the last level")
	assert_push_error("level 3")


func test_r_014_02_first_threshold_must_be_zero() -> void:
	var problems: PackedStringArray = _new_levels([10, 20], [5, 6]).validate()
	assert_gt(problems.size(), 0, "a first threshold above 0 leaves XP without a level")
	assert_gt(_new_levels([-5, 20], [5, 6]).validate().size(), 0, "a negative first threshold")
	assert_eq(_new_levels([0], [5]).validate().size(), 0, "one level at 0 XP is valid")


func test_r_014_02_equal_slots_are_valid() -> void:
	var problems: PackedStringArray = _new_levels([0, 10, 20], [5, 5, 6]).validate()
	assert_eq(problems.size(), 0, "slots may repeat between levels: %s" % problems)


# --- Rewards per level (spec 017) ---------------------------------------------

## Memory id per level, &"" where the level opens a Core slot (BALANCE §6.1).
const EXPECTED_ENGRAMS: Array[StringName] = [
	&"efficient_cell", &"", &"agile_servos", &"reinforced_fist", &"economic_strike",
	&"", &"extended_battery", &"efficient_stride", &"reinforced_chassis", &"",
]
## Core slots open at each level (BALANCE §6.1, §6.3: levels 2, 6 and 10).
const EXPECTED_OPEN_SLOTS: Array[int] = [0, 1, 1, 1, 1, 2, 2, 2, 2, 3]


func _new_engram(id: StringName) -> EngramData:
	var engram: EngramData = EngramData.new()
	engram.id = id
	return engram


## Two-level table: level 1 teaches alpha, level 2 opens a slot; catalog with alpha.
func _rewarded_levels() -> Array:
	var alpha: EngramData = _new_engram(&"alpha")
	var catalog: DataCatalog = DataCatalog.new()
	catalog.engrams = [alpha]
	var levels: ChassisLevelData = _new_levels([0, 10], [5, 5])
	levels.level_engrams = [alpha, null]
	levels.opens_core_slot = [false, true]
	return [levels, catalog, alpha]


func test_r_017_03_rewards_match_balance() -> void:
	var levels: ChassisLevelData = load(CHASSIS_LEVELS_PATH) as ChassisLevelData
	for index: int in EXPECTED_ENGRAMS.size():
		var level: int = ChassisLevelData.FIRST_LEVEL + index
		var engram: EngramData = levels.get_engram(level)
		var expected: StringName = EXPECTED_ENGRAMS[index]
		if expected.is_empty():
			assert_null(engram, "level %d teaches no memory" % level)
			assert_true(levels.opens_core_slot[index], "level %d opens a Core slot" % level)
		else:
			assert_not_null(engram, "level %d teaches a memory" % level)
			if engram != null:
				assert_eq(engram.id, expected, "memory of level %d" % level)
			assert_false(levels.opens_core_slot[index], "level %d opens no slot" % level)
			assert_eq(levels.get_engram_level(expected), level, "level that teaches %s" % expected)
	assert_eq(levels.get_engram_level(&"unknown"), 0, "no level teaches an unknown memory")


func test_r_017_03_table_rewards_valid() -> void:
	var levels: ChassisLevelData = load(CHASSIS_LEVELS_PATH) as ChassisLevelData
	var problems: PackedStringArray = levels.validate_rewards(DataRegistry.get_catalog())
	assert_eq(problems.size(), 0, "the rewards of the table are valid: %s" % problems)


func test_r_017_04_valid_hand_made_rewards() -> void:
	var setup: Array = _rewarded_levels()
	var levels: ChassisLevelData = setup[0]
	var catalog: DataCatalog = setup[1]
	assert_eq(levels.validate_rewards(catalog).size(), 0, "one memory and one slot are valid")


func test_r_017_04_rejects_level_without_reward() -> void:
	var setup: Array = _rewarded_levels()
	var levels: ChassisLevelData = setup[0]
	levels.opens_core_slot = [false, false]
	assert_gt(levels.validate_rewards(setup[1] as DataCatalog).size(), 0, "level 2 rewards nothing")


func test_r_017_04_rejects_level_with_two_rewards() -> void:
	var setup: Array = _rewarded_levels()
	var levels: ChassisLevelData = setup[0]
	levels.opens_core_slot = [true, true]
	assert_gt(levels.validate_rewards(setup[1] as DataCatalog).size(), 0, "level 1 teaches and opens")


func test_r_017_04_rejects_repeated_engram() -> void:
	var setup: Array = _rewarded_levels()
	var levels: ChassisLevelData = setup[0]
	var alpha: EngramData = setup[2]
	levels.level_engrams = [alpha, alpha]
	levels.opens_core_slot = [false, false]
	assert_gt(levels.validate_rewards(setup[1] as DataCatalog).size(), 0, "alpha is taught twice")


func test_r_017_04_rejects_engram_not_in_catalog() -> void:
	var setup: Array = _rewarded_levels()
	var levels: ChassisLevelData = setup[0]
	levels.level_engrams = [_new_engram(&"beta"), null]
	assert_gt(levels.validate_rewards(setup[1] as DataCatalog).size(), 0, "beta is not in the catalog")
	assert_gt(levels.validate_rewards(null).size(), 0, "no catalog")


func test_r_017_04_rejects_size_mismatch() -> void:
	var setup: Array = _rewarded_levels()
	var levels: ChassisLevelData = setup[0]
	levels.opens_core_slot = [false]
	assert_gt(levels.validate_rewards(setup[1] as DataCatalog).size(), 0, "opens_core_slot is shorter")
	var other: Array = _rewarded_levels()
	var shorter: ChassisLevelData = other[0]
	shorter.level_engrams = [other[2]]
	assert_gt(shorter.validate_rewards(other[1] as DataCatalog).size(), 0, "level_engrams is shorter")
	assert_eq(shorter.validate().size(), 0, "validate() of spec 014 does not look at the rewards")


func test_r_017_05_open_core_slots_per_level() -> void:
	var levels: ChassisLevelData = load(CHASSIS_LEVELS_PATH) as ChassisLevelData
	for index: int in EXPECTED_OPEN_SLOTS.size():
		var level: int = ChassisLevelData.FIRST_LEVEL + index
		assert_eq(levels.get_open_core_slots(level), EXPECTED_OPEN_SLOTS[index], "slots open at level %d" % level)
	assert_eq(levels.get_core_slot_count(), 3, "the table opens 3 slots")
	assert_eq(levels.get_open_core_slots(0), 0, "below the first level")
	assert_push_error("level 0")


func test_r_017_05_core_slot_levels() -> void:
	var levels: ChassisLevelData = load(CHASSIS_LEVELS_PATH) as ChassisLevelData
	assert_eq(levels.get_core_slot_level(0), 2, "slot 1 opens at level 2")
	assert_eq(levels.get_core_slot_level(1), 6, "slot 2 opens at level 6")
	assert_eq(levels.get_core_slot_level(2), 10, "slot 3 opens at level 10")
	assert_eq(levels.get_core_slot_level(3), 0, "there is no slot 4")
	assert_push_error("slot 3")
	assert_null(levels.get_engram(11), "no level 11")
	assert_push_error("level 11")


func test_r_018_30_core_slots_opened() -> void:
	var levels: ChassisLevelData = load(CHASSIS_LEVELS_PATH) as ChassisLevelData
	assert_eq(levels.get_core_slots_opened(1, 2), 1, "level 2 opens a slot (BALANCE §6.1)")
	assert_eq(levels.get_core_slots_opened(2, 3), 0, "level 3 teaches a memory")
	assert_eq(levels.get_core_slots_opened(1, 10), 3, "crossing every level")
	assert_eq(levels.get_core_slots_opened(5, 7), 1, "level 6 opens one")
	assert_eq(levels.get_core_slots_opened(4, 4), 0, "no gain")
	assert_eq(levels.get_core_slots_opened(6, 3), 0, "never negative")


func test_r_018_30_core_slots_opened_from_a_hand_made_table() -> void:
	var levels: ChassisLevelData = _new_levels([0, 10, 30], [5, 6, 7])
	levels.opens_core_slot = [false, false, true]
	assert_eq(levels.get_core_slots_opened(1, 2), 0, "level 2 opens none here")
	assert_eq(levels.get_core_slots_opened(2, 3), 1, "level 3 opens one here")
