extends GutTest
## NoticeCatalogData and notices.tres (spec 019): the severity of every notice
## the game raises comes from data, keyed by its translation key.
## Covers R-019-01 and R-019-02; spec 020 adds MSG_WORLD_SET_ASIDE (plan D25)
## and MSG_WORLD_LIMIT (D23), both FEEDBACK.

const NOTICES_PATH := "res://resources/ui/notices.tres"
const Severity := NoticeCatalogData.Severity

## The table of plan 019 §4: each key through the constant that raises it.
var _spec_table: Dictionary[StringName, NoticeCatalogData.Severity] = {
	InventoryComponent.MSG_INVENTORY_FULL: Severity.FEEDBACK,
	ConsumableRules.ERR_BATTERY_FULL: Severity.FEEDBACK,
	ConsumableRules.ERR_NO_PORTABLE_BATTERY: Severity.FEEDBACK,
	WindGeneratorComponent.MSG_GENERATOR_EMPTY: Severity.FEEDBACK,
	Hud.MSG_GAME_SAVED: Severity.FEEDBACK,
	SaveManager.ERR_SAVE_FAILED: Severity.FEEDBACK,
	SaveManager.MSG_WORLD_DAMAGED: Severity.FEEDBACK,
	SaveManager.MSG_PROFILE_DAMAGED: Severity.FEEDBACK,
	SaveManager.MSG_WORLD_SET_ASIDE: Severity.FEEDBACK,
	SaveManager.MSG_WORLD_LIMIT: Severity.FEEDBACK,
	Hud.NOTICE_ENGRAM_LEARNED: Severity.INFO,
	Hud.NOTICE_CORE_SLOT_OPENED: Severity.INFO,
	Hud.NOTICE_LEVEL_UP: Severity.SUCCESS,
	Hud.NOTICE_BATTERY_LOW: Severity.WARNING,
	Hud.MSG_PIECE_BROKEN: Severity.WARNING,
}


func _catalog() -> NoticeCatalogData:
	return load(NOTICES_PATH) as NoticeCatalogData


func test_r_019_01_every_source_key_has_a_severity() -> void:
	var catalog: NoticeCatalogData = _catalog()
	assert_not_null(catalog, "notices.tres loads as NoticeCatalogData")
	for key: StringName in _spec_table:
		assert_true(catalog.severities.has(key), "%s has a row" % key)


func test_r_019_02_severities_match_spec_table() -> void:
	var catalog: NoticeCatalogData = _catalog()
	for key: StringName in _spec_table:
		var expected: int = _spec_table[key]
		var actual: int = catalog.get_severity(key)
		assert_eq(actual, expected, "%s severity" % key)
	assert_eq(catalog.severities.size(), _spec_table.size(), "no rows beyond the spec table")


func test_r_019_02_unknown_key_errors_and_is_feedback() -> void:
	var catalog: NoticeCatalogData = _catalog()
	var severity: int = catalog.get_severity(&"NOT_A_NOTICE")
	assert_push_error("NOT_A_NOTICE")
	assert_eq(severity, Severity.FEEDBACK, "an unknown key is shown, never listed")
