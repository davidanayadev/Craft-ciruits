class_name SettingsRules
extends RefCounted
## Pure rules of the device settings (spec 020 §3.4): the whitelist of
## settings.cfg (plan D11), percent validation, quality ids, bus volume and the
## joystick thresholds (plan D10).

const SECTION_AUDIO := "audio"
const SECTION_GRAPHICS := "graphics"
const SECTION_CONTROLS := "controls"
const _SECTION_LINES: PackedStringArray = ["[audio]", "[graphics]", "[controls]"]
## key=int or key="lowercase": the only values settings.cfg may hold. A
## ConfigFile value is one token and only an identifier builds an object;
## neither form is one (plan D11, verified in variant_parser.cpp 4.7.2).
const _ENTRY_PATTERN := "^[a-z_]+=(-?[0-9]+|\"[a-z]+\")$"
const _PERCENT := 100.0
const _QUALITY_IDS: Dictionary[OptionsConfigData.Quality, String] = {
	OptionsConfigData.Quality.LOW: "low",
	OptionsConfigData.Quality.MEDIUM: "medium",
	OptionsConfigData.Quality.HIGH: "high",
}

static var _entry_regex: RegEx = null


## Every line empty, a ";" comment, a known section or key=int /
## key="lowercase" (D11). False → the whole file is refused before ConfigFile
## sees it. "#" is not a comment for ConfigFile: such a line is the start of a
## key, whose value could build an object, so it refuses the file.
static func is_safe_settings_text(text: String) -> bool:
	for raw_line: String in text.split("\n"):
		var line: String = raw_line.strip_edges()
		if line.is_empty() or line.begins_with(";") or _SECTION_LINES.has(line):
			continue
		if _entry().search(line) == null:
			return false
	return true


## An int in [minimum, maximum] that lands on the step from minimum (R-020-37).
static func is_valid_percent(value: Variant, minimum: int, maximum: int, step: int) -> bool:
	if typeof(value) != TYPE_INT:
		return false
	var percent: int = value
	return percent >= minimum and percent <= maximum and (percent - minimum) % step == 0


## Clamped to [minimum, maximum] and to the nearest step from minimum.
static func snap_percent(percent: int, minimum: int, maximum: int, step: int) -> int:
	var steps: int = roundi(float(clampi(percent, minimum, maximum) - minimum) / float(step))
	return clampi(minimum + steps * step, minimum, maximum)


## "low", "medium", "high" → Quality; anything else → -1.
static func quality_from_id(value: Variant) -> int:
	if typeof(value) != TYPE_STRING:
		return -1
	var id: String = value
	for quality: OptionsConfigData.Quality in _QUALITY_IDS:
		if _QUALITY_IDS[quality] == id:
			return quality
	return -1


static func quality_id(quality: OptionsConfigData.Quality) -> String:
	return _QUALITY_IDS[quality]


## 0 → muted (R-020-38).
static func is_muted(percent: int) -> bool:
	return percent <= 0


## linear_to_db(percent / 100) (R-020-38).
static func volume_db(percent: int) -> float:
	return linear_to_db(percent / _PERCENT)


## The run threshold of controls.tres as a percent (plan D10): 80 by default.
static func default_run_percent(controls: ControlConfigData) -> int:
	return roundi(controls.joystick_run_ratio * _PERCENT)


## run = percent / 100; walk back = run - the margin of controls.tres, never
## under its dead zone (R-020-40, D10).
static func joystick_thresholds(run_percent: int, controls: ControlConfigData) -> JoystickLogic.Thresholds:
	var thresholds: JoystickLogic.Thresholds = JoystickLogic.Thresholds.from_config(controls)
	var margin: float = controls.joystick_run_ratio - controls.joystick_walk_back_ratio
	thresholds.run = run_percent / _PERCENT
	thresholds.walk_back = maxf(thresholds.run - margin, controls.joystick_dead_zone_ratio)
	return thresholds


static func _entry() -> RegEx:
	if _entry_regex == null:
		_entry_regex = RegEx.create_from_string(_ENTRY_PATTERN)
	return _entry_regex
