extends GutTest
## Memory data (spec 017): one EngramData .tres per memory of BALANCE §6.3, all
## in the catalog (R-017-01), with modifiers that reproduce their effect
## (R-017-02), a translated name (R-017-08) and the combined results of BALANCE
## §6.3 (R-017-22). The expected values mirror BALANCE.md §6.3; update both together.

const ENGRAMS_DIR := "res://resources/engrams"
const CATALOG_PATH := "res://resources/data_catalog.tres"
const BASE_STATS_PATH := "res://resources/robot/robot_base_stats.tres"
const PIECES_DIR := "res://resources/pieces"
const SUPPORTED_LOCALES: PackedStringArray = ["en", "es"]
const MUL := StatModifier.Op.MULTIPLY
const ADD := StatModifier.Op.ADD
## id → name_key (BALANCE §6.3, plan 017 §4).
const EXPECTED_NAMES: Dictionary[StringName, StringName] = {
	&"efficient_cell": &"ENGRAM_EFFICIENT_CELL",
	&"agile_servos": &"ENGRAM_AGILE_SERVOS",
	&"reinforced_fist": &"ENGRAM_REINFORCED_FIST",
	&"economic_strike": &"ENGRAM_ECONOMIC_STRIKE",
	&"extended_battery": &"ENGRAM_EXTENDED_BATTERY",
	&"efficient_stride": &"ENGRAM_EFFICIENT_STRIDE",
	&"reinforced_chassis": &"ENGRAM_REINFORCED_CHASSIS",
}
## id → [[stat, op, value], …] (BALANCE §6.3: a percentage is a MULTIPLY of 1 + p).
const EXPECTED_MODIFIERS: Dictionary[StringName, Array] = {
	&"efficient_cell": [[&"passive_drain", MUL, 0.8]],
	&"agile_servos": [
		[&"walk_speed", MUL, 1.1], [&"run_speed", MUL, 1.1],
		[&"walk_drain", MUL, 1.1], [&"run_drain", MUL, 1.1],
	],
	&"reinforced_fist": [[&"attack_damage", MUL, 1.5], [&"battery_per_swing", MUL, 1.2]],
	&"economic_strike": [[&"battery_per_swing", MUL, 0.5]],
	&"extended_battery": [[&"max_battery", ADD, 15.0]],
	&"efficient_stride": [[&"walk_drain", MUL, 0.7], [&"run_drain", MUL, 0.7]],
	&"reinforced_chassis": [[&"durability_per_hit", ADD, -1.0]],
}


func _load_catalog() -> DataCatalog:
	return load(CATALOG_PATH) as DataCatalog


func _engram(id: StringName) -> EngramData:
	return load("%s/%s.tres" % [ENGRAMS_DIR, id]) as EngramData


func _base_stats() -> Dictionary[StringName, float]:
	var base: RobotBaseStatsData = load(BASE_STATS_PATH) as RobotBaseStatsData
	return base.to_stats()


func _piece_modifiers(piece_id: StringName) -> Array[StatModifier]:
	var piece: PieceData = load("%s/%s.tres" % [PIECES_DIR, piece_id]) as PieceData
	return piece.modifiers.duplicate()


## Stats of the base with the given pieces and memories, pieces first (plan 017 D12).
func _stats_with(piece_ids: Array[StringName], engram_ids: Array[StringName]) -> Dictionary[StringName, float]:
	var modifiers: Array[StatModifier] = []
	for piece_id: StringName in piece_ids:
		modifiers.append_array(_piece_modifiers(piece_id))
	for engram_id: StringName in engram_ids:
		modifiers.append_array(_engram(engram_id).modifiers)
	return StatsCalculator.compute(_base_stats(), modifiers)


func test_r_017_01_seven_engrams_in_catalog() -> void:
	var catalog: DataCatalog = _load_catalog()
	assert_eq(catalog.engrams.size(), EXPECTED_NAMES.size(), "the catalog lists the 7 memories of BALANCE §6.3")
	for id: StringName in EXPECTED_NAMES:
		assert_true(catalog.has_engram(id), "'%s' is a catalog memory" % id)
		if catalog.has_engram(id):
			assert_eq(catalog.get_engram(id).name_key, EXPECTED_NAMES[id], "name key of %s" % id)


func test_r_017_01_every_engram_file_in_catalog() -> void:
	var catalog: DataCatalog = _load_catalog()
	var checked: int = 0
	for file: String in DirAccess.get_files_at(ENGRAMS_DIR):
		if not file.ends_with(".tres"):
			continue
		checked += 1
		var engram: EngramData = load(ENGRAMS_DIR.path_join(file)) as EngramData
		assert_not_null(engram, "%s is an EngramData" % file)
		assert_true(catalog.engrams.has(engram), "%s is listed in the catalog" % file)
		if engram != null:
			assert_eq(file, "%s.tres" % engram.id, "the file is named after its id")
	assert_eq(checked, EXPECTED_NAMES.size(), "one file per memory")


func test_r_017_01_unique_ids() -> void:
	var catalog: DataCatalog = _load_catalog()
	var problems: PackedStringArray = catalog.build_index()
	assert_eq(problems.size(), 0, "catalog problems: %s" % problems)
	var repeated: DataCatalog = DataCatalog.new()
	var first: EngramData = EngramData.new()
	first.id = &"alpha"
	var second: EngramData = EngramData.new()
	second.id = &"alpha"
	repeated.engrams = [first, second]
	var repeated_problems: PackedStringArray = repeated.build_index()
	assert_eq(repeated_problems.size(), 1, "a repeated memory id is reported")
	if repeated_problems.size() == 1:
		assert_eq(repeated_problems[0], "engrams[1] repeats the id 'alpha'")


func test_r_017_02_modifiers_match_balance() -> void:
	for id: StringName in EXPECTED_MODIFIERS:
		var engram: EngramData = _engram(id)
		assert_not_null(engram, "%s.tres exists" % id)
		if engram == null:
			continue
		var expected: Array = EXPECTED_MODIFIERS[id]
		assert_eq(engram.modifiers.size(), expected.size(), "modifier count of %s" % id)
		if engram.modifiers.size() != expected.size():
			continue
		for i: int in expected.size():
			var row: Array = expected[i]
			var modifier: StatModifier = engram.modifiers[i]
			var stat: StringName = row[0]
			var op: StatModifier.Op = row[1]
			var value: float = row[2]
			assert_eq(modifier.stat, stat, "%s modifier %d stat" % [id, i])
			assert_eq(modifier.op, op, "%s modifier %d op" % [id, i])
			assert_almost_eq(modifier.value, value, 0.0001, "%s modifier %d value" % [id, i])


func test_r_017_02_every_modifier_names_a_base_stat() -> void:
	var base: Dictionary[StringName, float] = _base_stats()
	for engram: EngramData in _load_catalog().engrams:
		for modifier: StatModifier in engram.modifiers:
			assert_true(base.has(modifier.stat), "%s: '%s' is a RobotBaseStatsData stat" % [engram.id, modifier.stat])


func test_r_017_02_no_set_modifiers() -> void:
	for engram: EngramData in _load_catalog().engrams:
		assert_false(engram.modifiers.is_empty(), "%s changes some stat" % engram.id)
		for modifier: StatModifier in engram.modifiers:
			assert_ne(modifier.op, StatModifier.Op.SET, "%s never overrides a piece with SET (plan 017 D2)" % engram.id)


func test_r_017_08_engram_names_translated_es_en() -> void:
	for locale: String in SUPPORTED_LOCALES:
		var translations: Array[Translation] = TranslationServer.find_translations(locale, true)
		assert_eq(translations.size(), 1, "translation file loaded for '%s'" % locale)
		if translations.size() != 1:
			continue
		for engram: EngramData in _load_catalog().engrams:
			var text: String = translations[0].get_message(engram.name_key)
			assert_false(text.is_empty(), "%s has a '%s' text" % [engram.name_key, locale])


func test_r_017_08_every_stat_has_a_name_key() -> void:
	for locale: String in SUPPORTED_LOCALES:
		var translations: Array[Translation] = TranslationServer.find_translations(locale, true)
		if translations.size() != 1:
			fail_test("translation file missing for '%s'" % locale)
			continue
		for stat: StringName in StatIds.ALL:
			var key: String = "STAT_NAME_%s" % String(stat).to_upper()
			var text: String = translations[0].get_message(key)
			assert_false(text.is_empty(), "%s has a '%s' text" % [key, locale])


func test_r_017_22_fist_and_strike_give_0_6() -> void:
	var one_arm: Dictionary[StringName, float] = _stats_with([], [&"reinforced_fist", &"economic_strike"])
	assert_almost_eq(one_arm[StatIds.BATTERY_PER_SWING], 0.6, 0.0001, "one arm: 1 × 1.2 × 0.5 (BALANCE §6.3)")
	var reversed: Dictionary[StringName, float] = _stats_with([&"basic_arms"], [&"economic_strike", &"reinforced_fist"])
	assert_almost_eq(reversed[StatIds.BATTERY_PER_SWING], 0.6, 0.0001, "basic arms, any install order")


func test_r_017_22_servos_and_stride_give_0_77() -> void:
	var stats: Dictionary[StringName, float] = _stats_with([&"basic_legs"], [&"agile_servos", &"efficient_stride"])
	assert_almost_eq(stats[StatIds.WALK_DRAIN], 0.0385, 0.00001, "walking drain 0.05 × 0.77 (BALANCE §6.3)")
	assert_almost_eq(stats[StatIds.RUN_DRAIN], 0.1155, 0.00001, "running drain 0.15 × 0.77 (BALANCE §6.3)")
	assert_almost_eq(stats[StatIds.WALK_SPEED], 3.3, 0.0001, "walking speed 3 × 1.1 (BALANCE §6.3)")


func test_r_017_22_one_arm_fist_damage_8() -> void:
	var stats: Dictionary[StringName, float] = _stats_with([], [&"reinforced_fist"])
	assert_almost_eq(stats[StatIds.ATTACK_DAMAGE], 7.5, 0.0001, "one arm 5 × 1.5")
	assert_eq(roundi(stats[StatIds.ATTACK_DAMAGE]), 8, "applied as 8 (BALANCE §6.3, StatsComponent.get_attack)")


func test_r_017_22_other_results_of_balance() -> void:
	var cell: Dictionary[StringName, float] = _stats_with([&"basic_core"], [&"efficient_cell"])
	assert_almost_eq(cell[StatIds.PASSIVE_DRAIN], 0.08, 0.00001, "efficient cell with the basic Core")
	var battery: Dictionary[StringName, float] = _stats_with([&"basic_core"], [&"extended_battery"])
	assert_almost_eq(battery[StatIds.MAX_BATTERY], 115.0, 0.0001, "extended battery with the basic Core")
	var chassis: Dictionary[StringName, float] = _stats_with([], [&"reinforced_chassis"])
	assert_almost_eq(chassis[StatIds.DURABILITY_PER_HIT], 4.0, 0.0001, "reinforced chassis: 5 → 4 (BALANCE §4.1)")
