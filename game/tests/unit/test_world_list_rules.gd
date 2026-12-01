extends GutTest
## WorldListRules (spec 020 §3.2): order of the list, latest playable World,
## next number, maximum by entitlement and the date shown. Covers R-020-02,
## R-020-11, R-020-13, R-020-14, R-020-15 and R-020-16 (the rules).


func test_r_020_11_newest_first() -> void:
	var older: WorldSummary = _world("a", 1, 100)
	var newer: WorldSummary = _world("b", 2, 300)
	var middle: WorldSummary = _world("c", 3, 200)
	var sorted: Array[WorldSummary] = WorldListRules.sort_newest_first([older, newer, middle])
	assert_eq(_ids(sorted), ["b", "c", "a"], "newest saved_at first")


func test_r_020_11_ties_sorted_by_id() -> void:
	var second: WorldSummary = _world("b", 1, 100)
	var first: WorldSummary = _world("a", 2, 100)
	var sorted: Array[WorldSummary] = WorldListRules.sort_newest_first([second, first])
	assert_eq(_ids(sorted), ["a", "b"], "a tie is ordered by world_id, so the order is stable")


func test_r_020_11_sort_leaves_input_unchanged() -> void:
	var worlds: Array[WorldSummary] = [_world("a", 1, 100), _world("b", 2, 300)]
	WorldListRules.sort_newest_first(worlds)
	assert_eq(_ids(worlds), ["a", "b"], "the caller's array keeps its order")


func test_r_020_11_format_saved_at() -> void:
	# 2026-11-29 10:05:00 UTC.
	var unix: int = 1795946700
	assert_eq(WorldListRules.format_saved_at(unix, 0), "2026-11-29 10:05", "UTC")
	assert_eq(WorldListRules.format_saved_at(unix, 60), "2026-11-29 11:05", "UTC+1")
	assert_eq(WorldListRules.format_saved_at(unix, -660), "2026-11-28 23:05", "a bias that crosses midnight")


func test_r_020_11_format_saved_at_calendar_edges() -> void:
	assert_eq(WorldListRules.format_saved_at(0, 0), "1970-01-01 00:00", "the epoch")
	# 2024-02-29 23:59 UTC, a leap day.
	assert_eq(WorldListRules.format_saved_at(1709251140, 0), "2024-02-29 23:59", "a leap day")
	# 2000-03-01 00:00 UTC, after the 400-year leap day.
	assert_eq(WorldListRules.format_saved_at(951868800, 0), "2000-03-01 00:00", "after 2000-02-29")
	assert_eq(WorldListRules.format_saved_at(-60, 0), "1969-12-31 23:59", "before the epoch")


func test_r_020_02_latest_playable() -> void:
	var old_playable: WorldSummary = _world("a", 1, 100)
	var newer_not_playable: WorldSummary = _world("b", 2, 500, false)
	var latest_playable: WorldSummary = _world("c", 3, 300)
	var found: WorldSummary = WorldListRules.latest_playable([old_playable, newer_not_playable, latest_playable])
	assert_not_null(found, "a playable World is found")
	if found != null:
		assert_eq(found.world_id, "c", "the playable World with the latest saved_at")


func test_r_020_02_latest_playable_none() -> void:
	assert_null(WorldListRules.latest_playable([]), "no Worlds → null")
	assert_null(WorldListRules.latest_playable([_world("a", 1, 100, false)]), "only not playable → null")


func test_r_020_14_next_number() -> void:
	assert_eq(WorldListRules.next_number([]), 1, "no Worlds → 1")
	assert_eq(WorldListRules.next_number([_world("a", 1, 0)]), 2, "after World 1 → 2")
	assert_eq(WorldListRules.next_number([_world("a", 3, 0), _world("b", 1, 0)]), 4, "the largest + 1")


func test_r_020_13_max_by_entitlement() -> void:
	var limits: WorldLimitData = WorldLimitData.new()
	limits.demo_max_worlds = 1
	limits.full_game_max_worlds = WorldLimitData.NO_LIMIT
	assert_eq(WorldListRules.max_worlds(false, limits), 1, "without the entitlement, the demo's")
	assert_eq(WorldListRules.max_worlds(true, limits), WorldLimitData.NO_LIMIT, "with it, the full game's")


func test_r_020_15_can_create_below_max_only() -> void:
	assert_true(WorldListRules.can_create(0, 1), "0 of 1")
	assert_false(WorldListRules.can_create(1, 1), "at the maximum")


func test_r_020_16_more_than_max_cannot_create() -> void:
	assert_false(WorldListRules.can_create(2, 1), "above the maximum, creating is blocked")


func test_r_020_13_no_limit_always_creates() -> void:
	assert_true(WorldListRules.can_create(50, WorldLimitData.NO_LIMIT), "no limit")


func _world(world_id: String, number: int, saved_at: int, playable: bool = true) -> WorldSummary:
	var summary: WorldSummary = WorldSummary.new()
	summary.world_id = world_id
	summary.number = number
	summary.saved_at_unix = saved_at
	summary.playable = playable
	return summary


func _ids(worlds: Array[WorldSummary]) -> Array[String]:
	var ids: Array[String] = []
	for world: WorldSummary in worlds:
		ids.append(world.world_id)
	return ids
