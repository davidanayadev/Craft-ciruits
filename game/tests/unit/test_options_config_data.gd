extends GutTest
## OptionsConfigData and options.tres (spec 020, R-020-38, R-020-39, R-020-40):
## the ranges, steps, defaults and quality presets of the options screen. The
## expected values mirror BALANCE.md §11 "Opciones"; update both together.

const OPTIONS_PATH := "res://resources/config/options.tres"
const Quality := OptionsConfigData.Quality


func _options() -> OptionsConfigData:
	return load(OPTIONS_PATH) as OptionsConfigData


func test_r_020_38_volume_range_matches_balance() -> void:
	var options: OptionsConfigData = _options()
	assert_not_null(options, "options.tres loads as OptionsConfigData")
	if options == null:
		return
	assert_eq(options.volume_min, 0, "0 %")
	assert_eq(options.volume_max, 100, "100 %")
	assert_eq(options.volume_step, 10, "steps of 10")
	assert_eq(options.volume_default, 100, "100 % by default")


func test_r_020_40_run_range_matches_balance() -> void:
	var options: OptionsConfigData = _options()
	if options == null:
		fail_test("options.tres does not load")
		return
	assert_eq(options.run_percent_min, 50, "50 %")
	assert_eq(options.run_percent_max, 95, "95 %")
	assert_eq(options.run_percent_step, 5, "steps of 5")


func test_r_020_39_presets_match_balance() -> void:
	var options: OptionsConfigData = _options()
	if options == null:
		fail_test("options.tres does not load")
		return
	assert_eq(options.default_quality, Quality.MEDIUM, "Media by default")
	_assert_preset(options.get_preset(Quality.LOW), false, 0, Viewport.MSAA_DISABLED, 0.75, "Baja")
	_assert_preset(options.get_preset(Quality.MEDIUM), true, 2048, Viewport.MSAA_DISABLED, 1.0, "Media")
	_assert_preset(options.get_preset(Quality.HIGH), true, 4096, Viewport.MSAA_2X, 1.0, "Alta")


func test_r_020_39_unknown_preset_errors() -> void:
	var options: OptionsConfigData = OptionsConfigData.new()
	assert_null(options.get_preset(Quality.HIGH), "no preset")
	assert_push_error("preset")


func _assert_preset(
	preset: GraphicsPresetData, shadows: bool, atlas: int, msaa: Viewport.MSAA, scale: float, label: String
) -> void:
	assert_not_null(preset, "%s exists" % label)
	if preset == null:
		return
	assert_eq(preset.shadows_enabled, shadows, "%s shadows" % label)
	assert_eq(preset.shadow_atlas_size, atlas, "%s shadow atlas" % label)
	assert_eq(preset.msaa_3d, msaa, "%s MSAA" % label)
	assert_almost_eq(preset.scaling_3d_scale, scale, 0.0001, "%s 3D scale" % label)
