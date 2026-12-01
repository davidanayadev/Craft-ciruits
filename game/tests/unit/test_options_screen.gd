extends GutTest
## OptionsScreen (spec 020, plan D19, D26): three volumes, quality and
## sensitivity with the ranges of options.tres; every change sets its value at
## once and closing writes settings.cfg. Covers R-020-33, R-020-34, R-020-35 and
## R-020-47 (closing).

const SCREEN_SCENE := preload("res://scenes/ui/options_screen.tscn")
const SCREENS_PATH := "res://resources/ui/screens.tres"
const Quality := OptionsConfigData.Quality

var _screen: OptionsScreen
var _settings: DeviceSettings
var _options: OptionsConfigData


func before_each() -> void:
	_settings = SettingsTestSupport.reset()
	_options = load(SettingsTestSupport.OPTIONS_PATH) as OptionsConfigData
	_screen = SCREEN_SCENE.instantiate() as OptionsScreen
	add_child_autofree(_screen)
	_screen.setup({OptionsScreen.CONTEXT_SETTINGS: _settings})


func after_each() -> void:
	SettingsTestSupport.reset()


func _slider(unique_name: String) -> HSlider:
	return _screen.get_node("%" + unique_name) as HSlider


func _quality() -> OptionButton:
	return _screen.get_node("%QualityOption") as OptionButton


func test_r_020_33_controls() -> void:
	for slider_name: String in ["MasterSlider", "MusicSlider", "SfxSlider"]:
		var slider: HSlider = _slider(slider_name)
		assert_eq(slider.min_value, float(_options.volume_min), "%s min" % slider_name)
		assert_eq(slider.max_value, float(_options.volume_max), "%s max" % slider_name)
		assert_eq(slider.step, float(_options.volume_step), "%s step" % slider_name)
		assert_eq(slider.value, float(_options.volume_default), "%s starts at the setting" % slider_name)
	var sensitivity: HSlider = _slider("SensitivitySlider")
	assert_eq(sensitivity.min_value, float(_options.run_percent_min), "sensitivity min")
	assert_eq(sensitivity.max_value, float(_options.run_percent_max), "sensitivity max")
	assert_eq(sensitivity.step, float(_options.run_percent_step), "sensitivity step")
	assert_eq(sensitivity.value, float(_settings.get_run_percent()), "starts at 80 %")
	assert_eq(_quality().item_count, 3, "Baja, Media, Alta")
	assert_eq(_quality().get_selected_id(), _settings.get_quality(), "the current quality is selected")


func test_r_020_33_quality_list_readable() -> void:
	var popup: PopupMenu = _quality().get_popup()
	var font_size: int = _quality().get_theme_font_size(&"font_size")
	assert_eq(popup.get_theme_font_size(&"font_size"), font_size, "the list uses the button's font")
	var line_height: int = ceili(popup.get_theme_font(&"font").get_height(font_size))
	var row_height: int = line_height + popup.get_theme_constant(&"v_separation")
	assert_gte(row_height, int(_quality().custom_minimum_size.y), "each row is as tall as the button")


func test_r_020_33_registered_in_game_screens() -> void:
	var catalog: UIScreenCatalog = load(SCREENS_PATH) as UIScreenCatalog
	assert_true(catalog.screens.has(OptionsScreen.SCREEN_ID), "the game menu can open it")


func test_r_020_34_change_applies_at_once() -> void:
	watch_signals(_settings)
	_slider("MusicSlider").value = 30.0
	assert_eq(_settings.get_volume_percent(DeviceSettings.BUS_MUSIC), 30, "music at once")
	assert_signal_emitted_with_parameters(_settings, "changed", [DeviceSettings.BUS_MUSIC])
	_slider("SensitivitySlider").value = 90.0
	assert_eq(_settings.get_run_percent(), 90, "sensitivity at once")
	_quality().select(_quality().get_item_index(Quality.HIGH))
	_quality().item_selected.emit(_quality().get_item_index(Quality.HIGH))
	assert_eq(_settings.get_quality(), Quality.HIGH, "quality at once")
	var music_value: Label = _screen.get_node("%MusicValue") as Label
	assert_eq(music_value.text, tr(&"OPTIONS_PERCENT") % 30, "the label follows")


func test_r_020_35_saves_on_close() -> void:
	_slider("SfxSlider").value = 20.0
	assert_false(FileAccess.file_exists(_settings.get_path()), "nothing written while open")
	_screen.on_closed()
	var loaded: DeviceSettings = DeviceSettings.new(
		_settings.get_path(), _options, load(SettingsTestSupport.CONTROLS_PATH) as ControlConfigData
	)
	loaded.load()
	assert_eq(loaded.get_volume_percent(DeviceSettings.BUS_SFX), 20, "written on close")


func test_r_020_47_back_button_and_outside_close() -> void:
	watch_signals(_screen)
	(_screen.get_node("%BackButton") as Button).pressed.emit()
	assert_signal_emitted(_screen, "close_requested", "Back closes it")
	assert_true(_screen.closes_on_outside_tap, "a tap outside too")
	assert_false(_screen.handle_back(), "Escape and back close it")


func test_r_020_35_missing_settings_reported() -> void:
	var other: OptionsScreen = SCREEN_SCENE.instantiate() as OptionsScreen
	add_child_autofree(other)
	other.setup({})
	assert_push_error("without DeviceSettings")
