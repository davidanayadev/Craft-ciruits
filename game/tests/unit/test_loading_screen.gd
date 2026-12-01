extends GutTest
## LoadingScreen (spec 009, R-009-07): hidden until a travel starts, a title
## from a translation key in ES and EN, and it swallows touches while it shows.

const SCREEN_SCENE := preload("res://scenes/ui/loading_screen.tscn")
const TITLE_KEY := &"LOADING_TITLE"
const SUPPORTED_LOCALES: PackedStringArray = ["en", "es"]

var _screen: LoadingScreen


func before_each() -> void:
	_screen = SCREEN_SCENE.instantiate() as LoadingScreen
	add_child_autofree(_screen)


func test_r_009_07_hidden_until_shown() -> void:
	assert_false(_screen.is_showing(), "hidden at the start")
	_screen.show_loading()
	assert_true(_screen.visible, "shown")
	_screen.hide_loading()
	assert_false(_screen.is_showing(), "hidden again")


func test_r_009_07_texts_are_keys() -> void:
	var title: Label = _screen.get_node("%Title") as Label
	assert_eq(title.text, String(TITLE_KEY), "the title is a translation key")
	assert_ne(title.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "and it is translated")
	for locale: String in SUPPORTED_LOCALES:
		var text: String = ""
		for translation: Translation in TranslationServer.find_translations(locale, true):
			text = translation.get_message(TITLE_KEY)
			if not text.is_empty():
				break
		assert_ne(text, "", "'%s' has a text for %s" % [locale, TITLE_KEY])


func test_r_009_07_consumes_touches() -> void:
	assert_eq(_screen.mouse_filter, Control.MOUSE_FILTER_STOP, "touches stop at the screen")


## Spec 020 (R-020-42, R-020-43, R-020-45): a progress bar that never goes
## back and a tip that changes between shows.
func _seeded_screen(seed_value: int) -> LoadingScreen:
	LoadingScreen.reset_last_tip()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	_screen.rng = rng
	return _screen


func test_r_020_42_starts_at_zero() -> void:
	_screen.show_loading()
	_screen.set_progress(0.6)
	_screen.hide_loading()
	_screen.show_loading()
	assert_eq(_screen.get_progress(), 0.0, "every show starts at 0 %")


func test_r_020_42_progress_never_goes_back() -> void:
	_screen.show_loading()
	_screen.set_progress(0.5)
	_screen.set_progress(0.3)
	assert_eq(_screen.get_progress(), 0.5, "never goes back")
	_screen.set_progress(2.0)
	assert_eq(_screen.get_progress(), 1.0, "clamped to 100 %")
	var bar: ProgressBar = _screen.get_node("%ProgressBar") as ProgressBar
	assert_almost_eq(bar.value / bar.max_value, 1.0, 0.0001, "the bar shows it")


func test_r_020_43_tip_changes_between_shows() -> void:
	_seeded_screen(5)
	var last: StringName = &""
	for i: int in 20:
		_screen.show_loading()
		var tip: StringName = _screen.get_tip_key()
		assert_ne(tip, &"", "a tip shows")
		assert_ne(tip, last, "never the one shown last")
		assert_true(_screen.tips.tips.has(tip), "one of the data resource")
		var label: Label = _screen.get_node("%Tip") as Label
		assert_eq(label.text, String(tip), "the label holds the key, translated by the engine")
		last = tip
		_screen.hide_loading()
	LoadingScreen.reset_last_tip()


func test_r_020_43_last_tip_survives_a_new_screen() -> void:
	_seeded_screen(9)
	_screen.show_loading()
	var first: StringName = _screen.get_tip_key()
	var other: LoadingScreen = SCREEN_SCENE.instantiate() as LoadingScreen
	add_child_autofree(other)
	other.show_loading()
	assert_ne(other.get_tip_key(), first, "a new screen (after exit to menu) still avoids the last tip")
	LoadingScreen.reset_last_tip()


func test_r_020_45_back_does_not_close() -> void:
	_screen.show_loading()
	var event: InputEventAction = InputEventAction.new()
	event.action = &"pause"
	event.pressed = true
	Input.parse_input_event(event)
	await wait_process_frames(2)
	assert_true(_screen.is_showing(), "Escape does not close it")
