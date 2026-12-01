class_name DeviceSettings
extends RefCounted
## Options of this device (spec 020 §3.4, architecture §10.2): bus volumes,
## graphics quality and joystick sensitivity, apart from the Profile and the
## Worlds (R-020-35, R-020-41). Validated key by key; it never builds an object
## from the file (R-020-37, plan D11). No contract: it never goes to a server
## (spec question 10). It touches the disk only in ensure_loaded, load and save.

## A value changed (state; also emitted for every value after a load).
signal changed(key: StringName)

const DEFAULT_PATH := "user://settings.cfg"
const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const KEY_QUALITY := &"quality"
const KEY_RUN_PERCENT := &"joystick_run_percent"
## Bus → its key in the [audio] section.
const _VOLUME_KEYS: Dictionary[StringName, String] = {
	BUS_MASTER: "master",
	BUS_MUSIC: "music",
	BUS_SFX: "sfx",
}

var _path: String
var _options: OptionsConfigData
var _controls: ControlConfigData
var _volumes: Dictionary[StringName, int] = {}
var _quality: OptionsConfigData.Quality = OptionsConfigData.Quality.MEDIUM
var _run_percent: int = 0
var _loaded: bool = false


## Starts at the defaults of options and controls (BALANCE §11).
func _init(path: String, options: OptionsConfigData, controls: ControlConfigData) -> void:
	_path = path
	_options = options
	_controls = controls
	_reset_to_defaults()


func get_path() -> String:
	return _path


## Ranges, steps and presets these settings validate with (BALANCE §11).
func get_options() -> OptionsConfigData:
	return _options


## Once per run: a second call does nothing (MainMenu calls it every time it shows).
func ensure_loaded() -> void:
	if not _loaded:
		# self: a bare load() is the global resource loader.
		self.load()


## Missing file → defaults (R-020-36). A file outside the whitelist → every
## default and push_warning (D11); a bad value → its default and push_warning,
## the others kept (R-020-37).
func load() -> void:
	_loaded = true
	_reset_to_defaults()
	if FileAccess.file_exists(_path):
		_read_file()
	for key: StringName in _all_keys():
		changed.emit(key)


## Writes every value with ConfigFile (R-020-35). A failure → push_error.
func save() -> ActionResult:
	var config: ConfigFile = ConfigFile.new()
	for bus: StringName in _VOLUME_KEYS:
		config.set_value(SettingsRules.SECTION_AUDIO, _VOLUME_KEYS[bus], _volumes[bus])
	config.set_value(SettingsRules.SECTION_GRAPHICS, String(KEY_QUALITY), SettingsRules.quality_id(_quality))
	config.set_value(SettingsRules.SECTION_CONTROLS, String(KEY_RUN_PERCENT), _run_percent)
	DirAccess.make_dir_recursive_absolute(_path.get_base_dir())
	var error: Error = config.save(_path)
	if error != OK:
		push_error("DeviceSettings: %s could not be written (%s); the options stay for this session." % [
			_path, error_string(error)
		])
		return ActionResult.failure(ISaveStore.ERR_SAVE_FAILED)
	return ActionResult.success()


func get_volume_percent(bus: StringName) -> int:
	return _volumes.get(bus, 0)


## Snapped to the step and clamped; unknown bus → push_error, no change.
func set_volume_percent(bus: StringName, percent: int) -> void:
	if not _VOLUME_KEYS.has(bus):
		push_error("DeviceSettings: unknown audio bus '%s'." % bus)
		return
	var snapped: int = SettingsRules.snap_percent(
		percent, _options.volume_min, _options.volume_max, _options.volume_step
	)
	if snapped != _volumes[bus]:
		_volumes[bus] = snapped
		changed.emit(bus)


func get_quality() -> OptionsConfigData.Quality:
	return _quality


func set_quality(quality: OptionsConfigData.Quality) -> void:
	if quality != _quality:
		_quality = quality
		changed.emit(KEY_QUALITY)


## The preset of the chosen quality (R-020-39).
func get_graphics_preset() -> GraphicsPresetData:
	return _options.get_preset(_quality)


func get_run_percent() -> int:
	return _run_percent


## Snapped to the step and clamped to the range of BALANCE §11.
func set_run_percent(percent: int) -> void:
	var snapped: int = SettingsRules.snap_percent(
		percent, _options.run_percent_min, _options.run_percent_max, _options.run_percent_step
	)
	if snapped != _run_percent:
		_run_percent = snapped
		changed.emit(KEY_RUN_PERCENT)


func get_joystick_thresholds() -> JoystickLogic.Thresholds:
	return SettingsRules.joystick_thresholds(_run_percent, _controls)


func _reset_to_defaults() -> void:
	for bus: StringName in _VOLUME_KEYS:
		_volumes[bus] = _options.volume_default
	_quality = _options.default_quality
	_run_percent = SettingsRules.default_run_percent(_controls)


## Only a text that passes the whitelist reaches ConfigFile.parse (D11).
func _read_file() -> void:
	var text: String = FileAccess.get_file_as_string(_path)
	if not SettingsRules.is_safe_settings_text(text):
		push_warning("DeviceSettings: %s holds something other than whole numbers and words; every option is back to its default." % _path)
		return
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.parse(text)
	if error != OK:
		push_warning("DeviceSettings: %s cannot be read (%s); every option is back to its default." % [_path, error_string(error)])
		return
	_read_volumes(config)
	_read_quality(config)
	_read_run_percent(config)


func _read_volumes(config: ConfigFile) -> void:
	for bus: StringName in _VOLUME_KEYS:
		var value: Variant = _value(config, SettingsRules.SECTION_AUDIO, _VOLUME_KEYS[bus])
		if SettingsRules.is_valid_percent(value, _options.volume_min, _options.volume_max, _options.volume_step):
			_volumes[bus] = value
		else:
			_warn_default(SettingsRules.SECTION_AUDIO, _VOLUME_KEYS[bus], value)


func _read_quality(config: ConfigFile) -> void:
	var value: Variant = _value(config, SettingsRules.SECTION_GRAPHICS, String(KEY_QUALITY))
	var quality: int = SettingsRules.quality_from_id(value)
	if quality < 0:
		_warn_default(SettingsRules.SECTION_GRAPHICS, String(KEY_QUALITY), value)
		return
	_quality = quality as OptionsConfigData.Quality


func _read_run_percent(config: ConfigFile) -> void:
	var value: Variant = _value(config, SettingsRules.SECTION_CONTROLS, String(KEY_RUN_PERCENT))
	if SettingsRules.is_valid_percent(
		value, _options.run_percent_min, _options.run_percent_max, _options.run_percent_step
	):
		_run_percent = value
	else:
		_warn_default(SettingsRules.SECTION_CONTROLS, String(KEY_RUN_PERCENT), value)


## null when the key is missing (ConfigFile.get_value errors on a null default).
static func _value(config: ConfigFile, section: String, key: String) -> Variant:
	return config.get_value(section, key) if config.has_section_key(section, key) else null


func _warn_default(section: String, key: String, value: Variant) -> void:
	push_warning("DeviceSettings: [%s] %s = %s is missing, of the wrong type or out of range; its default is used." % [
		section, key, value
	])


func _all_keys() -> Array[StringName]:
	var keys: Array[StringName] = []
	keys.assign(_VOLUME_KEYS.keys())
	keys.append_array([KEY_QUALITY, KEY_RUN_PERCENT])
	return keys
