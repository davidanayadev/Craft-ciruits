extends GutTest
## Texts of spec 020 (R-020-46, plan D21): every new button, label,
## confirmation, notice and tip is a translation key with ES and EN texts.

const SUPPORTED_LOCALES: PackedStringArray = ["en", "es"]
const KEYS: Array[StringName] = [
	&"MENU_CONTINUE", &"MENU_PLAY", &"MENU_WORLDS", &"MENU_OPTIONS", &"MENU_QUIT", &"WORLDS_TITLE",
	&"WORLDS_PLAY", &"WORLDS_DELETE", &"WORLDS_NEW", &"MSG_WORLD_LIMIT", &"WORLD_NAME_NUMBER",
	&"CONFIRM_DELETE_WORLD", &"CONFIRM_SET_ASIDE_WORLD", &"CONFIRM_YES", &"CONFIRM_NO",
	&"MSG_WORLD_SET_ASIDE", &"GAME_MENU_CONTINUE", &"GAME_MENU_SAVE", &"GAME_MENU_OPTIONS",
	&"GAME_MENU_EXIT", &"OPTIONS_TITLE", &"OPTIONS_VOLUME_MASTER", &"OPTIONS_VOLUME_MUSIC",
	&"OPTIONS_VOLUME_SFX", &"OPTIONS_QUALITY", &"OPTIONS_QUALITY_LOW", &"OPTIONS_QUALITY_MEDIUM",
	&"OPTIONS_QUALITY_HIGH", &"OPTIONS_SENSITIVITY", &"OPTIONS_PERCENT", &"MENU_BACK", &"MENU_BACKGROUND",
	&"LOADING_TIP_CHARGING", &"LOADING_TIP_RUN", &"LOADING_TIP_DROPPED", &"LOADING_TIP_SONAR",
	&"LOADING_TIP_REPAIR", &"LOADING_TIP_CORE", &"LOADING_TIP_LORE_EXPERIMENT", &"LOADING_TIP_LORE_HIVE",
	&"LOADING_TIP_LORE_REBEL_AI", &"LOADING_TIP_LORE_TRANSFER",
]
## Keys whose text takes one argument of this format.
const FORMATS: Dictionary[StringName, String] = {
	&"WORLD_NAME_NUMBER": "%d",
	&"CONFIRM_DELETE_WORLD": "%s",
	&"CONFIRM_SET_ASIDE_WORLD": "%s",
	&"OPTIONS_PERCENT": "%d",
}


func _text(key: StringName, locale: String) -> String:
	for translation: Translation in TranslationServer.find_translations(locale, true):
		var text: String = translation.get_message(key)
		if not text.is_empty():
			return text
	return ""


func test_r_020_46_keys_have_es_and_en() -> void:
	for key: StringName in KEYS:
		for locale: String in SUPPORTED_LOCALES:
			assert_ne(_text(key, locale), "", "%s has a %s text" % [key, locale])


func test_r_020_46_formats_take_their_argument() -> void:
	for key: StringName in FORMATS:
		for locale: String in SUPPORTED_LOCALES:
			assert_true(_text(key, locale).contains(FORMATS[key]), "%s (%s) has its %s" % [key, locale, FORMATS[key]])
