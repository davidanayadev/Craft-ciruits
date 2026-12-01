class_name SettingsTestSupport
extends RefCounted
## Device settings for tests (spec 020, plan D20): GameManager gets a
## DeviceSettings on a file under user://tests/, so no test ever touches
## user://settings.cfg.

const TEST_PATH := "user://tests/settings.cfg"
const OPTIONS_PATH := "res://resources/config/options.tres"
const CONTROLS_PATH := "res://resources/config/controls.tres"


## Deletes the test file and installs fresh settings on it. Returns them.
static func reset() -> DeviceSettings:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(TEST_PATH)
	var settings: DeviceSettings = DeviceSettings.new(
		TEST_PATH, load(OPTIONS_PATH) as OptionsConfigData, load(CONTROLS_PATH) as ControlConfigData
	)
	GameManager.use_settings(settings)
	return settings
