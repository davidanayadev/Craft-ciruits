extends GutTest
## ToastView (spec 019): one toast of the HUD, its severity's accent and icon
## with its accessibility name, its translated text and the "×N" counter.
## Covers R-019-05, R-019-07 and R-019-12.

const VIEW_SCENE := preload("res://scenes/ui/toast_view.tscn")
const TOASTS_PATH := "res://resources/ui/toasts.tres"
const SUPPORTED_LOCALES: PackedStringArray = ["en", "es"]
const Severity := NoticeCatalogData.Severity

var _view: ToastView
var _config: ToastConfigData


func before_each() -> void:
	_view = VIEW_SCENE.instantiate() as ToastView
	add_child_autofree(_view)
	_config = load(TOASTS_PATH) as ToastConfigData


func _show(key: StringName, args: Array, severity: NoticeCatalogData.Severity, count: int = 1) -> ToastEntry:
	var style: ToastStyleData = _config.get_style(severity)
	var entry: ToastEntry = ToastEntry.new(key, args, severity, style.duration_s)
	entry.count = count
	_view.show_entry(entry, style)
	return entry


func _text() -> String:
	return (_view.get_node("%Text") as Label).text


func _count() -> Label:
	return _view.get_node("%Count") as Label


func _icon() -> TextureRect:
	return _view.get_node("%Icon") as TextureRect


func _accent() -> Panel:
	return _view.get_node("%Accent") as Panel


func test_r_019_05_icon_and_accent_per_severity() -> void:
	for severity: int in [Severity.FEEDBACK, Severity.SUCCESS, Severity.WARNING]:
		var style: ToastStyleData = _config.get_style(severity)
		_show(&"MSG_GAME_SAVED", [], severity)
		assert_eq(_icon().texture, style.icon, "%d: its icon" % severity)
		assert_eq(_accent().get_theme_stylebox(&"panel"), style.accent, "%d: its accent" % severity)
		assert_eq(
			_icon().accessibility_name, tr(style.icon_accessibility_key), "%d: icon named by its key" % severity
		)
	assert_true(_view.visible, "a shown toast is visible")


func test_r_019_04_text_is_translated_with_args() -> void:
	_show(&"MSG_GAME_SAVED", [], Severity.FEEDBACK)
	assert_eq(_text(), tr(&"MSG_GAME_SAVED"), "no args: the translation")
	_show(&"NOTICE_LEVEL_UP", [4], Severity.SUCCESS)
	assert_eq(_text(), tr(&"NOTICE_LEVEL_UP") % [4], "with args: formatted")


func test_r_019_07_counter_text() -> void:
	_show(&"MSG_INVENTORY_FULL", [], Severity.FEEDBACK)
	assert_false(_count().visible, "one arrival: no counter")
	_show(&"MSG_INVENTORY_FULL", [], Severity.FEEDBACK, 3)
	assert_true(_count().visible, "repeated: counter")
	assert_eq(_count().text, tr(ToastView.TOAST_REPEAT) % 3, "×3")


func test_r_019_06_font_size_applies_to_text_and_counter() -> void:
	_view.set_font_size(52)
	assert_eq((_view.get_node("%Text") as Label).get_theme_font_size(&"font_size"), 52, "text")
	assert_eq(_count().get_theme_font_size(&"font_size"), 52, "counter")


func test_r_019_12_translates_again_on_locale_change() -> void:
	var previous: String = TranslationServer.get_locale()
	_show(&"MSG_PIECE_BROKEN", ["X"], Severity.WARNING, 2)
	var style: ToastStyleData = _config.get_style(Severity.WARNING)
	for locale: String in SUPPORTED_LOCALES:
		TranslationServer.set_locale(locale)
		await wait_process_frames(1)
		assert_eq(_text(), tr(&"MSG_PIECE_BROKEN") % ["X"], "%s: text" % locale)
		assert_eq(_count().text, tr(ToastView.TOAST_REPEAT) % 2, "%s: counter" % locale)
		assert_eq(_icon().accessibility_name, tr(style.icon_accessibility_key), "%s: icon name" % locale)
	TranslationServer.set_locale(previous)
