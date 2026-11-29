extends GutTest
## ToastConfigData and toasts.tres (spec 019): how many toasts show at once,
## their sizes and one style (duration, icon, accessibility name, accent) per
## severity that shows a toast. Covers R-019-04, R-019-05 and R-019-06 (data).

const TOASTS_PATH := "res://resources/ui/toasts.tres"
const ALERT_FILL_PATH := "res://resources/ui/alert_fill.tres"
const Severity := NoticeCatalogData.Severity


func _config() -> ToastConfigData:
	return load(TOASTS_PATH) as ToastConfigData


func test_r_019_06_sizes_are_set() -> void:
	var config: ToastConfigData = _config()
	assert_not_null(config, "toasts.tres loads as ToastConfigData")
	assert_gt(config.max_visible, 0, "max_visible")
	assert_gt(config.width, 0.0, "width")
	assert_gte(config.separation, 0, "separation")
	assert_gt(config.font_size, 0, "font_size")


func test_r_019_05_every_toast_severity_has_a_style() -> void:
	var config: ToastConfigData = _config()
	for severity: int in Severity.values():
		if not NoticeRules.shows_toast(severity, false):
			continue
		var style: ToastStyleData = config.get_style(severity)
		var label: String = Severity.keys()[severity]
		assert_not_null(style, "%s has a style" % label)
		if style == null:
			continue
		assert_gt(style.duration_s, 0.0, "%s duration" % label)
		assert_not_null(style.icon, "%s icon" % label)
		assert_ne(style.icon_accessibility_key, &"", "%s accessibility key" % label)
		assert_not_null(style.accent, "%s accent" % label)


func test_r_019_05_icons_and_accents_differ() -> void:
	var config: ToastConfigData = _config()
	var icons: Array[Texture2D] = []
	var accents: Array[StyleBox] = []
	for severity: int in [Severity.FEEDBACK, Severity.SUCCESS, Severity.WARNING]:
		var style: ToastStyleData = config.get_style(severity)
		assert_false(icons.has(style.icon), "icon of %d is its own" % severity)
		assert_false(accents.has(style.accent), "accent of %d is its own" % severity)
		icons.append(style.icon)
		accents.append(style.accent)


func test_r_019_05_warning_accent_is_the_alert_fill() -> void:
	var style: ToastStyleData = _config().get_style(Severity.WARNING)
	assert_eq(style.accent, load(ALERT_FILL_PATH) as StyleBox, "WARNING uses alert_fill.tres (plan D8)")


func test_r_019_05_missing_style_errors_and_is_null() -> void:
	var config: ToastConfigData = ToastConfigData.new()
	var style: ToastStyleData = config.get_style(Severity.WARNING)
	assert_push_error("no style")
	assert_null(style, "no style → null")
