class_name OptionsScreen
extends UIScreen
## The options of this device (spec 020 §3.4), the same screen from the main
## menu and from the game menu (R-020-33). Each control sets its value at once
## (R-020-34: SettingsApplier follows DeviceSettings.changed); closing by any
## path writes settings.cfg (R-020-35). "Back", Escape, back and a tap outside
## close it (plan D26).

const SCREEN_ID := &"options"
## A DeviceSettings.
const CONTEXT_SETTINGS := &"settings"
const _PERCENT_KEY := &"OPTIONS_PERCENT"
const _QUALITY_KEYS: Dictionary[OptionsConfigData.Quality, StringName] = {
	OptionsConfigData.Quality.LOW: &"OPTIONS_QUALITY_LOW",
	OptionsConfigData.Quality.MEDIUM: &"OPTIONS_QUALITY_MEDIUM",
	OptionsConfigData.Quality.HIGH: &"OPTIONS_QUALITY_HIGH",
}

var _settings: DeviceSettings = null

@onready var _volume_sliders: Dictionary[StringName, HSlider] = {
	DeviceSettings.BUS_MASTER: %MasterSlider,
	DeviceSettings.BUS_MUSIC: %MusicSlider,
	DeviceSettings.BUS_SFX: %SfxSlider,
}
@onready var _volume_labels: Dictionary[StringName, Label] = {
	DeviceSettings.BUS_MASTER: %MasterValue,
	DeviceSettings.BUS_MUSIC: %MusicValue,
	DeviceSettings.BUS_SFX: %SfxValue,
}
@onready var _quality_option: OptionButton = %QualityOption
@onready var _sensitivity_slider: HSlider = %SensitivitySlider
@onready var _sensitivity_label: Label = %SensitivityValue
@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_back_button.pressed.connect(close_requested.emit)
	for quality: OptionsConfigData.Quality in _QUALITY_KEYS:
		_quality_option.add_item(String(_QUALITY_KEYS[quality]), quality)
	_size_quality_list()


func setup(context: Dictionary) -> void:
	_settings = context.get(CONTEXT_SETTINGS) as DeviceSettings
	if _settings == null:
		push_error("OptionsScreen '%s': opened without DeviceSettings." % name)
		return
	# The ranges the settings themselves validate with: one source (P2).
	var options: OptionsConfigData = _settings.get_options()
	for bus: StringName in _volume_sliders:
		_setup_slider(_volume_sliders[bus], options.volume_min, options.volume_max, options.volume_step,
			_settings.get_volume_percent(bus))
		_volume_sliders[bus].value_changed.connect(_on_volume_changed.bind(bus))
		_show_percent(_volume_labels[bus], _settings.get_volume_percent(bus))
	_setup_slider(_sensitivity_slider, options.run_percent_min, options.run_percent_max,
		options.run_percent_step, _settings.get_run_percent())
	_sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
	_show_percent(_sensitivity_label, _settings.get_run_percent())
	_quality_option.select(_quality_option.get_item_index(_settings.get_quality()))
	_quality_option.item_selected.connect(_on_quality_selected)


## The list is a Window of its own and does not take the button's overrides:
## it gets the button's font, and rows as tall as the button so each one is a
## touch target.
func _size_quality_list() -> void:
	var popup: PopupMenu = _quality_option.get_popup()
	var font_size: int = _quality_option.get_theme_font_size(&"font_size")
	popup.add_theme_font_size_override(&"font_size", font_size)
	var line_height: int = ceili(popup.get_theme_font(&"font").get_height(font_size))
	var row_height: int = int(_quality_option.custom_minimum_size.y)
	popup.add_theme_constant_override(&"v_separation", maxi(0, row_height - line_height))


## Every closing path writes settings.cfg; a failure is reported by save()
## and the values stay applied for this session (plan D19).
func on_closed() -> void:
	if _settings != null:
		_settings.save()


static func _setup_slider(slider: HSlider, minimum: int, maximum: int, step: int, value: int) -> void:
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.set_value_no_signal(value)


func _show_percent(label: Label, percent: int) -> void:
	label.text = tr(_PERCENT_KEY) % percent


func _on_volume_changed(value: float, bus: StringName) -> void:
	_settings.set_volume_percent(bus, roundi(value))
	_show_percent(_volume_labels[bus], _settings.get_volume_percent(bus))


func _on_sensitivity_changed(value: float) -> void:
	_settings.set_run_percent(roundi(value))
	_show_percent(_sensitivity_label, _settings.get_run_percent())


func _on_quality_selected(index: int) -> void:
	_settings.set_quality(_quality_option.get_item_id(index) as OptionsConfigData.Quality)
