extends GutTest
## SettingsRules (spec 020 §3.4, plan D10, D11): the whitelist of
## settings.cfg, percent validation and snapping, quality ids, bus volume and
## the joystick thresholds. Covers R-020-37, R-020-38 and R-020-40 (the rules).

const CONTROLS_PATH := "res://resources/config/controls.tres"
const Quality := OptionsConfigData.Quality

var _controls: ControlConfigData


func before_each() -> void:
	_controls = load(CONTROLS_PATH) as ControlConfigData


# --- whitelist (D11) ---


func test_r_020_37_whitelist_accepts_written_subset() -> void:
	var text: String = "; comment\n; other\n\n[audio]\nmaster=100\nmusic=0\nsfx=-10\n\n[graphics]\nquality=\"low\"\n\n[controls]\njoystick_run_percent=80\n"
	assert_true(SettingsRules.is_safe_settings_text(text), "ints, lowercase text, comments and known sections")


func test_r_020_37_whitelist_accepts_crlf_and_indent() -> void:
	assert_true(SettingsRules.is_safe_settings_text("[audio]\r\n  master=50  \r\n"), "spaces around a line are trimmed")


func test_r_020_37_whitelist_rejects_object_constructors() -> void:
	var cases: Array[String] = [
		"[audio]\nmaster=Object(\"Node\")\n",
		"[audio]\nmaster=Object (\"Node\")\n",
		"[audio]\nmaster=Object\t(\"Node\")\n",
		"[audio]\nmaster=Object;c\n(\"Node\")\n",
		"[audio]\nmaster=Resource(\"user://evil.tres\")\n",
		"[audio]\nmaster=ExtResource(\"1\")\n",
	]
	for text: String in cases:
		assert_false(SettingsRules.is_safe_settings_text(text), "refused: %s" % text.c_escape())


func test_r_020_37_whitelist_rejects_hash_lines() -> void:
	# ConfigFile reads "#" as part of a key, not as a comment (architecture review).
	assert_false(SettingsRules.is_safe_settings_text("[audio]\n#x=Resource(\"res://a.tres\")\nmaster=100\n"), "a hidden constructor")
	assert_false(SettingsRules.is_safe_settings_text("# note\n[audio]\nmaster=100\n"), "a # note")


func test_r_020_37_whitelist_rejects_other_shapes() -> void:
	var cases: Array[String] = [
		"[audio]\nmaster=1.5\n",
		"[audio]\nmaster = 50\n",
		"[graphics]\nquality=\"High\"\n",
		"[graphics]\nquality=\"hi gh\"\n",
		"[other]\nmaster=5\n",
		"[audio]\nMaster=5\n",
		"[audio]\nmaster=[1]\n",
		"[audio]\nmaster=true\n",
		"[audio]\nmaster\n",
	]
	for text: String in cases:
		assert_false(SettingsRules.is_safe_settings_text(text), "refused: %s" % text.c_escape())


# --- percents ---


func test_r_020_37_valid_percent() -> void:
	assert_true(SettingsRules.is_valid_percent(50, 0, 100, 10), "on the step")
	assert_true(SettingsRules.is_valid_percent(0, 0, 100, 10), "the minimum")
	assert_true(SettingsRules.is_valid_percent(95, 50, 95, 5), "the maximum")
	assert_false(SettingsRules.is_valid_percent(55, 0, 100, 10), "off the step")
	assert_false(SettingsRules.is_valid_percent(110, 0, 100, 10), "above the range")
	assert_false(SettingsRules.is_valid_percent(-10, 0, 100, 10), "below the range")
	assert_false(SettingsRules.is_valid_percent(45, 50, 95, 5), "below a range that starts at 50")
	assert_false(SettingsRules.is_valid_percent("50", 0, 100, 10), "text is the wrong type")
	assert_false(SettingsRules.is_valid_percent(50.0, 0, 100, 10), "a float is the wrong type")


func test_r_020_37_snap_percent() -> void:
	assert_eq(SettingsRules.snap_percent(54, 0, 100, 10), 50, "down to the step")
	assert_eq(SettingsRules.snap_percent(55, 0, 100, 10), 60, "half rounds up")
	assert_eq(SettingsRules.snap_percent(130, 0, 100, 10), 100, "clamped to the maximum")
	assert_eq(SettingsRules.snap_percent(42, 50, 95, 5), 50, "clamped to the minimum")
	assert_eq(SettingsRules.snap_percent(72, 50, 95, 5), 70, "steps counted from the minimum")


# --- quality ---


func test_r_020_37_quality_ids() -> void:
	assert_eq(SettingsRules.quality_from_id("low"), Quality.LOW)
	assert_eq(SettingsRules.quality_from_id("medium"), Quality.MEDIUM)
	assert_eq(SettingsRules.quality_from_id("high"), Quality.HIGH)
	assert_eq(SettingsRules.quality_from_id("ultra"), -1, "unknown id")
	assert_eq(SettingsRules.quality_from_id(2), -1, "wrong type")
	for quality: Quality in [Quality.LOW, Quality.MEDIUM, Quality.HIGH]:
		assert_eq(SettingsRules.quality_from_id(SettingsRules.quality_id(quality)), quality, "round trip")


# --- volume (R-020-38) ---


func test_r_020_38_volume_db_and_mute() -> void:
	assert_true(SettingsRules.is_muted(0), "0 mutes the bus")
	assert_false(SettingsRules.is_muted(10), "10 does not")
	assert_almost_eq(SettingsRules.volume_db(100), 0.0, 0.0001, "100 % is 0 dB")
	assert_almost_eq(SettingsRules.volume_db(50), linear_to_db(0.5), 0.0001, "50 % is half the amplitude")


# --- joystick (R-020-40, D10) ---


func test_r_020_40_default_run_percent_from_controls() -> void:
	assert_eq(SettingsRules.default_run_percent(_controls), roundi(_controls.joystick_run_ratio * 100.0), "derived")


func test_r_020_40_thresholds_from_controls() -> void:
	var thresholds: JoystickLogic.Thresholds = SettingsRules.joystick_thresholds(90, _controls)
	var margin: float = _controls.joystick_run_ratio - _controls.joystick_walk_back_ratio
	assert_almost_eq(thresholds.run, 0.9, 0.0001, "run at the chosen percent")
	assert_almost_eq(thresholds.walk_back, 0.9 - margin, 0.0001, "walk back the margin below")
	assert_almost_eq(thresholds.dead_zone, _controls.joystick_dead_zone_ratio, 0.0001, "dead zone unchanged")


func test_r_020_40_default_thresholds_equal_controls() -> void:
	var thresholds: JoystickLogic.Thresholds = SettingsRules.joystick_thresholds(
		SettingsRules.default_run_percent(_controls), _controls
	)
	var config: JoystickLogic.Thresholds = JoystickLogic.Thresholds.from_config(_controls)
	assert_almost_eq(thresholds.run, config.run, 0.0001, "same run as BALANCE §11")
	assert_almost_eq(thresholds.walk_back, config.walk_back, 0.0001, "same walk back")


func test_r_020_40_walk_back_never_under_dead_zone() -> void:
	var controls: ControlConfigData = _controls.duplicate() as ControlConfigData
	controls.joystick_dead_zone_ratio = 0.45
	var thresholds: JoystickLogic.Thresholds = SettingsRules.joystick_thresholds(50, controls)
	assert_almost_eq(thresholds.walk_back, 0.45, 0.0001, "clamped to the dead zone")
