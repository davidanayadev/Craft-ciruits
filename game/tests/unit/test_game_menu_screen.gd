extends GutTest
## GameMenuScreen (spec 018): the game menu lists the notices of the session,
## newest first, with their translated text (R-018-24); opening it reads them
## all and a notice that arrives while it is open arrives read (R-018-25). It
## closes with a tap outside its panel, like the other UIManager screens (R-018-23).

const SCREEN_SCENE := preload("res://scenes/ui/game_menu_screen.tscn")
const SCREENS_PATH := "res://resources/ui/screens.tres"

var _screen: GameMenuScreen
var _notices: NoticeLog


func before_each() -> void:
	_screen = SCREEN_SCENE.instantiate() as GameMenuScreen
	add_child_autofree(_screen)
	_notices = NoticeLog.new(20)


func _open() -> void:
	_screen.setup({GameMenuScreen.CONTEXT_NOTICES: _notices})


func test_r_018_23_registered_and_closes_on_outside_tap() -> void:
	var catalog: UIScreenCatalog = load(SCREENS_PATH) as UIScreenCatalog
	assert_true(catalog.screens.has(GameMenuScreen.SCREEN_ID), "registered in screens.tres")
	assert_true(_screen.closes_on_outside_tap, "a tap outside its panel closes it")


func test_r_018_24_lists_translated_notices() -> void:
	_notices.add(Hud.NOTICE_BATTERY_LOW)
	_notices.add(Hud.NOTICE_LEVEL_UP, [4])
	_open()
	var expected: PackedStringArray = [tr(Hud.NOTICE_LEVEL_UP) % [4], tr(Hud.NOTICE_BATTERY_LOW)]
	assert_eq(_screen.get_lines(), expected, "newest first, translated")
	assert_false((_screen.get_node("%EmptyLabel") as Label).visible, "no empty text")


func test_r_018_24_empty_list_says_so() -> void:
	_open()
	assert_eq(_screen.get_lines().size(), 0, "no rows")
	assert_true((_screen.get_node("%EmptyLabel") as Label).visible, "the empty text")


func test_r_018_25_open_marks_read_and_arrivals_read() -> void:
	_notices.add(Hud.NOTICE_BATTERY_LOW)
	_open()
	assert_eq(_notices.get_unread_count(), 0, "opening reads them all")
	_notices.add(Hud.NOTICE_CORE_SLOT_OPENED)
	assert_eq(_notices.get_unread_count(), 0, "one arriving while open is read")
	assert_eq(_screen.get_lines()[0], tr(Hud.NOTICE_CORE_SLOT_OPENED), "and shows at the top")
	_screen.on_closed()
	_notices.add(Hud.NOTICE_BATTERY_LOW)
	assert_eq(_notices.get_unread_count(), 1, "after closing, new ones are unread")


func test_r_018_25_missing_context_reports_error() -> void:
	_screen.setup({})
	assert_push_error("NoticeLog")
	_screen.on_closed()
	assert_true(true, "closing without a list does nothing")


## Spec 020 (R-020-22): "Continuar", "Guardar", "Opciones" and "Salir al menú"
## above the notice list, over a dark overlay; each button only emits.
const PAUSE_BUTTONS: Dictionary[String, StringName] = {
	"ContinueButton": &"GAME_MENU_CONTINUE",
	"SaveButton": &"GAME_MENU_SAVE",
	"OptionsButton": &"GAME_MENU_OPTIONS",
	"ExitButton": &"GAME_MENU_EXIT",
}


func test_r_020_22_buttons_above_list_and_overlay() -> void:
	_open()
	# Containers sort their children on the next frames.
	await wait_process_frames(2)
	var list_top: float = (_screen.get_node("%NoticeList") as Control).get_global_rect().position.y
	var previous_top: float = -INF
	for button_name: String in PAUSE_BUTTONS:
		var button: Button = _screen.get_node("%" + button_name) as Button
		assert_not_null(button, "%s exists" % button_name)
		if button == null:
			continue
		assert_eq(button.text, String(PAUSE_BUTTONS[button_name]), "%s text is a key" % button_name)
		var top: float = button.get_global_rect().position.y
		assert_lt(top, list_top, "%s is above the notice list" % button_name)
		assert_gt(top, previous_top, "%s keeps the order" % button_name)
		previous_top = top
	var overlay: ColorRect = _screen.get_node("%Overlay") as ColorRect
	assert_not_null(overlay, "a dark overlay")
	if overlay != null:
		assert_eq(overlay.anchor_right, 1.0, "it covers the width")
		assert_eq(overlay.anchor_bottom, 1.0, "and the height")
		assert_gt(overlay.color.a, 0.5, "dark enough to cover the game")
		assert_eq(overlay.mouse_filter, Control.MOUSE_FILTER_IGNORE, "a tap on it still reaches the screen: outside")


func test_r_020_22_buttons_emit() -> void:
	_open()
	watch_signals(_screen)
	var signals: Dictionary[String, String] = {
		"ContinueButton": "continue_pressed",
		"SaveButton": "save_pressed",
		"OptionsButton": "options_pressed",
		"ExitButton": "exit_to_menu_pressed",
	}
	for button_name: String in signals:
		(_screen.get_node("%" + button_name) as Button).pressed.emit()
		assert_signal_emitted(_screen, signals[button_name], "%s emits" % button_name)
	assert_signal_not_emitted(_screen, "close_requested", "the flow decides, not the screen")
