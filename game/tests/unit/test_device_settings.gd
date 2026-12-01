extends GutTest
## DeviceSettings (spec 020 §3.4, plan D11, D20): the options of this device in
## user://settings.cfg, validated key by key, never building an object. Covers
## R-020-35, R-020-36, R-020-37 and R-020-41. Every test uses a file under
## user://tests/, never the real settings.

const PATH := "user://tests/device_settings_test.cfg"
const OPTIONS_PATH := "res://resources/config/options.tres"
const CONTROLS_PATH := "res://resources/config/controls.tres"
const Quality := OptionsConfigData.Quality

var _options: OptionsConfigData
var _controls: ControlConfigData


func before_each() -> void:
	_options = load(OPTIONS_PATH) as OptionsConfigData
	_controls = load(CONTROLS_PATH) as ControlConfigData
	_delete_file()


func after_each() -> void:
	_delete_file()
	SaveTestSupport.reset()


func _delete_file() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)


func _new_settings() -> DeviceSettings:
	return DeviceSettings.new(PATH, _options, _controls)


func _write_file(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(PATH.get_base_dir())
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _assert_defaults(settings: DeviceSettings, label: String) -> void:
	for bus: StringName in [DeviceSettings.BUS_MASTER, DeviceSettings.BUS_MUSIC, DeviceSettings.BUS_SFX]:
		assert_eq(settings.get_volume_percent(bus), _options.volume_default, "%s: %s volume" % [label, bus])
	assert_eq(settings.get_quality(), _options.default_quality, "%s: quality" % label)
	assert_eq(settings.get_run_percent(), SettingsRules.default_run_percent(_controls), "%s: sensitivity" % label)


func test_r_020_36_missing_file_defaults() -> void:
	var settings: DeviceSettings = _new_settings()
	settings.load()
	_assert_defaults(settings, "no file")
	assert_false(FileAccess.file_exists(PATH), "loading writes nothing")


func test_r_020_36_defaults_before_loading() -> void:
	_write_file("[audio]\nmaster=10\n")
	var settings: DeviceSettings = _new_settings()
	_assert_defaults(settings, "not loaded yet")


func test_r_020_35_save_and_load_round_trip() -> void:
	var settings: DeviceSettings = _new_settings()
	settings.set_volume_percent(DeviceSettings.BUS_MASTER, 70)
	settings.set_volume_percent(DeviceSettings.BUS_MUSIC, 0)
	settings.set_volume_percent(DeviceSettings.BUS_SFX, 40)
	settings.set_quality(Quality.HIGH)
	settings.set_run_percent(95)
	assert_true(settings.save().ok, "saved")
	var loaded: DeviceSettings = _new_settings()
	loaded.load()
	assert_eq(loaded.get_volume_percent(DeviceSettings.BUS_MASTER), 70)
	assert_eq(loaded.get_volume_percent(DeviceSettings.BUS_MUSIC), 0)
	assert_eq(loaded.get_volume_percent(DeviceSettings.BUS_SFX), 40)
	assert_eq(loaded.get_quality(), Quality.HIGH)
	assert_eq(loaded.get_run_percent(), 95)


func test_r_020_35_saved_text_passes_whitelist() -> void:
	var settings: DeviceSettings = _new_settings()
	settings.set_quality(Quality.LOW)
	settings.save()
	var text: String = FileAccess.get_file_as_string(PATH)
	assert_ne(text, "", "a file was written")
	assert_true(SettingsRules.is_safe_settings_text(text), "what save() writes passes the whitelist:\n%s" % text)


func test_r_020_35_not_in_profile_or_world() -> void:
	var store: MemorySaveStore = SaveTestSupport.start_world()
	var settings: DeviceSettings = _new_settings()
	settings.set_volume_percent(DeviceSettings.BUS_MUSIC, 30)
	settings.save()
	SaveManager.save_game(SaveManager.REASON_MANUAL)
	SaveManager.save_profile()
	var world_text: String = store.get_bytes("world_" + GameManager.get_world_id(), ISaveStore.Copy.MAIN).get_string_from_utf8()
	var profile_text: String = store.get_bytes("profile", ISaveStore.Copy.MAIN).get_string_from_utf8()
	for key: String in ["joystick_run_percent", "\"quality\"", "\"music\"", "\"sfx\""]:
		assert_false(world_text.contains(key), "the World holds no %s" % key)
		assert_false(profile_text.contains(key), "the Profile holds no %s" % key)
	assert_false(PATH.begins_with(LocalSaveStore.DEFAULT_ROOT), "settings live apart from the saves")


func test_r_020_41_default_path_is_settings_cfg() -> void:
	assert_eq(DeviceSettings.DEFAULT_PATH, "user://settings.cfg", "architecture §10.2")


func test_r_020_37_bad_value_defaults_and_warns() -> void:
	_write_file("[audio]\nmaster=55\nmusic=\"loud\"\nsfx=200\n[graphics]\nquality=\"ultra\"\n[controls]\njoystick_run_percent=97\n")
	var settings: DeviceSettings = _new_settings()
	settings.load()
	_assert_defaults(settings, "every value bad")


func test_r_020_37_bad_value_keeps_the_others() -> void:
	_write_file("[audio]\nmaster=60\nmusic=-10\n[graphics]\nquality=\"low\"\n[controls]\njoystick_run_percent=90\n")
	var settings: DeviceSettings = _new_settings()
	settings.load()
	assert_eq(settings.get_volume_percent(DeviceSettings.BUS_MASTER), 60, "a good value stays")
	assert_eq(settings.get_volume_percent(DeviceSettings.BUS_MUSIC), _options.volume_default, "a bad one is its default")
	assert_eq(settings.get_volume_percent(DeviceSettings.BUS_SFX), _options.volume_default, "a missing one too")
	assert_eq(settings.get_quality(), Quality.LOW)
	assert_eq(settings.get_run_percent(), 90)


func test_r_020_37_object_constructor_rejects_file() -> void:
	var forms: Array[String] = [
		"Object(\"Node\",\"script\":null)",
		"Object (\"Node\",\"script\":null)",
		"Object\t(\"Node\",\"script\":null)",
		"Resource(\"user://tests/evil.tres\")",
	]
	for form: String in forms:
		_write_file("[audio]\nmaster=40\nsfx=%s\n" % form)
		var settings: DeviceSettings = _new_settings()
		settings.load()
		_assert_defaults(settings, "refused file: %s" % form)
	_write_file("[audio]\n#x=Resource(\"user://tests/evil.tres\")\nmaster=40\n")
	var hashed: DeviceSettings = _new_settings()
	hashed.load()
	_assert_defaults(hashed, "a constructor behind a # line")
	_write_file("[audio]\nmaster=40\nsfx=Object;comment\n(\"Node\")\n")
	var interleaved: DeviceSettings = _new_settings()
	interleaved.load()
	_assert_defaults(interleaved, "a comment between the name and the bracket")


func test_r_020_37_ensure_loaded_reads_once() -> void:
	_write_file("[audio]\nmaster=20\n")
	var settings: DeviceSettings = _new_settings()
	settings.ensure_loaded()
	assert_eq(settings.get_volume_percent(DeviceSettings.BUS_MASTER), 20, "read")
	_write_file("[audio]\nmaster=90\n")
	settings.ensure_loaded()
	assert_eq(settings.get_volume_percent(DeviceSettings.BUS_MASTER), 20, "a second call reads nothing")


func test_r_020_34_setters_snap_and_emit() -> void:
	var settings: DeviceSettings = _new_settings()
	watch_signals(settings)
	settings.set_volume_percent(DeviceSettings.BUS_SFX, 44)
	assert_eq(settings.get_volume_percent(DeviceSettings.BUS_SFX), 40, "snapped to the step")
	assert_signal_emitted_with_parameters(settings, "changed", [DeviceSettings.BUS_SFX])
	settings.set_run_percent(120)
	assert_eq(settings.get_run_percent(), _options.run_percent_max, "clamped")
	assert_signal_emitted_with_parameters(settings, "changed", [DeviceSettings.KEY_RUN_PERCENT])
	settings.set_quality(Quality.LOW)
	assert_signal_emitted_with_parameters(settings, "changed", [DeviceSettings.KEY_QUALITY])
	assert_false(FileAccess.file_exists(PATH), "setting writes nothing until save")


func test_r_020_34_unknown_bus_errors() -> void:
	var settings: DeviceSettings = _new_settings()
	watch_signals(settings)
	settings.set_volume_percent(&"Voice", 10)
	assert_push_error("Voice")
	assert_signal_not_emitted(settings, "changed", "nothing changed")


func test_r_020_40_thresholds_follow_sensitivity() -> void:
	var settings: DeviceSettings = _new_settings()
	settings.set_run_percent(90)
	var thresholds: JoystickLogic.Thresholds = settings.get_joystick_thresholds()
	assert_almost_eq(thresholds.run, 0.9, 0.0001, "the chosen run threshold")


func test_r_020_41_game_manager_gives_the_test_settings() -> void:
	var settings: DeviceSettings = GameManager.get_settings()
	assert_not_null(settings, "GameManager gives access to the settings")
	var replaced: DeviceSettings = _new_settings()
	GameManager.use_settings(replaced)
	assert_same(GameManager.get_settings(), replaced, "tests can replace them")
	var reset: DeviceSettings = SettingsTestSupport.reset()
	assert_same(GameManager.get_settings(), reset, "reset installs fresh ones")
	assert_eq(reset.get_path(), SettingsTestSupport.TEST_PATH, "on the test file, never user://settings.cfg")
