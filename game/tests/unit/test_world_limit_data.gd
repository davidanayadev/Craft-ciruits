extends GutTest
## WorldLimitData (spec 020, R-020-13): the maximum number of Worlds lives in a
## data resource listed in the catalog. The expected values mirror SPECS §23.1
## (demo: one World; the unlock: every World); update both together.

const WORLD_LIMITS_PATH := "res://resources/config/world_limits.tres"
const CATALOG_PATH := "res://resources/data_catalog.tres"
const EXPECTED_DEMO_MAX := 1
const EXPECTED_ENTITLEMENT := &"full_game"


func test_r_020_13_values_from_specs() -> void:
	var limits: WorldLimitData = load(WORLD_LIMITS_PATH) as WorldLimitData
	assert_not_null(limits, "world_limits.tres exists and is a WorldLimitData")
	if limits == null:
		return
	assert_eq(limits.demo_max_worlds, EXPECTED_DEMO_MAX, "the demo holds one World (SPECS §23.1)")
	assert_eq(limits.full_game_max_worlds, WorldLimitData.NO_LIMIT, "the full game has no limit (SPECS §23.1)")
	assert_eq(limits.full_game_entitlement, EXPECTED_ENTITLEMENT, "the entitlement of the full game")


func test_r_020_13_catalog_lists_world_limits() -> void:
	var catalog: DataCatalog = load(CATALOG_PATH) as DataCatalog
	assert_not_null(catalog, "the catalog loads")
	if catalog == null:
		return
	assert_not_null(catalog.world_limits, "the catalog lists the World limits")
	if catalog.world_limits != null:
		assert_eq(catalog.world_limits.resource_path, WORLD_LIMITS_PATH, "the shared resource")
