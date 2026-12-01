extends GutTest
## ConfirmScreen (spec 020, plan D7, D26): a yes/no question with arguments
## that answers once. "No", back and a tap outside are a "no". Covers R-020-17
## (the question) and R-020-47 (closing paths).

const SCREEN_SCENE := preload("res://scenes/ui/confirm_screen.tscn")
const SUPPORTED_LOCALES: PackedStringArray = ["en", "es"]
const KEYS: Array[StringName] = [
	&"CONFIRM_DELETE_WORLD", &"CONFIRM_SET_ASIDE_WORLD", &"CONFIRM_YES", &"CONFIRM_NO",
]

var _screen: ConfirmScreen


func before_each() -> void:
	_screen = SCREEN_SCENE.instantiate() as ConfirmScreen
	add_child_autofree(_screen)
	watch_signals(_screen)


func _button(unique_name: String) -> Button:
	return _screen.get_node("%" + unique_name) as Button


func test_r_020_17_message_names_the_world() -> void:
	_screen.setup({
		ConfirmScreen.CONTEXT_MESSAGE: &"CONFIRM_DELETE_WORLD",
		ConfirmScreen.CONTEXT_ARGS: ["World 3"],
	})
	var message: Label = _screen.get_node("%Message") as Label
	assert_eq(message.text, tr(&"CONFIRM_DELETE_WORLD") % ["World 3"], "the question with the name")
	assert_true(message.text.contains("World 3"), "names that World")
	assert_eq(message.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "translated once, with its arguments")


func test_r_020_17_yes_answers_true_once_and_closes() -> void:
	_button("YesButton").pressed.emit()
	_button("YesButton").pressed.emit()
	assert_signal_emit_count(_screen, "answered", 1, "answers once")
	assert_signal_emitted_with_parameters(_screen, "answered", [true])
	assert_signal_emitted(_screen, "close_requested", "then asks to close")
	_screen.on_closed()
	assert_signal_emit_count(_screen, "answered", 1, "closing after an answer adds nothing")


func test_r_020_17_no_answers_false() -> void:
	_button("NoButton").pressed.emit()
	assert_signal_emitted_with_parameters(_screen, "answered", [false])
	assert_signal_emitted(_screen, "close_requested")


func test_r_020_47_back_or_outside_is_no() -> void:
	assert_false(_screen.handle_back(), "back lets UIManager close it")
	_screen.on_closed()
	assert_signal_emit_count(_screen, "answered", 1, "closing unanswered answers once")
	assert_signal_emitted_with_parameters(_screen, "answered", [false])
	assert_true(_screen.closes_on_outside_tap, "a tap outside closes it as back")


func test_r_020_17_missing_key_is_reported() -> void:
	_screen.setup({})
	assert_push_error("without a message key")


func test_r_020_46_keys_have_es_and_en() -> void:
	for key: StringName in KEYS:
		for locale: String in SUPPORTED_LOCALES:
			var text: String = ""
			for translation: Translation in TranslationServer.find_translations(locale, true):
				text = translation.get_message(key)
				if not text.is_empty():
					break
			assert_ne(text, "", "%s has a %s text" % [key, locale])
