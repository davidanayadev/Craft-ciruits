extends GutTest
## LoadingTipsData and loading_tips.tres (spec 020, R-020-44, plan D16): the
## tips are translation keys in a data resource, each with ES and EN texts.

const TIPS_PATH := "res://resources/ui/loading_tips.tres"
const EXPECTED_TIPS: Array[StringName] = [
	&"LOADING_TIP_CHARGING", &"LOADING_TIP_RUN", &"LOADING_TIP_DROPPED", &"LOADING_TIP_SONAR",
	&"LOADING_TIP_REPAIR", &"LOADING_TIP_CORE", &"LOADING_TIP_LORE_EXPERIMENT", &"LOADING_TIP_LORE_HIVE",
	&"LOADING_TIP_LORE_REBEL_AI", &"LOADING_TIP_LORE_TRANSFER",
]
const SUPPORTED_LOCALES: PackedStringArray = ["en", "es"]


func test_r_020_44_tips_are_translated_keys() -> void:
	var data: LoadingTipsData = load(TIPS_PATH) as LoadingTipsData
	assert_not_null(data, "loading_tips.tres loads as LoadingTipsData")
	if data == null:
		return
	assert_eq(data.tips, EXPECTED_TIPS, "the ten tips of plan D16, in order")
	for key: StringName in data.tips:
		for locale: String in SUPPORTED_LOCALES:
			assert_ne(_text(key, locale), "", "%s has a %s text" % [key, locale])


func test_r_020_44_no_digits_in_tips() -> void:
	var data: LoadingTipsData = load(TIPS_PATH) as LoadingTipsData
	if data == null:
		fail_test("loading_tips.tres does not load")
		return
	var digits: RegEx = RegEx.create_from_string("[0-9]")
	for key: StringName in data.tips:
		for locale: String in SUPPORTED_LOCALES:
			assert_null(digits.search(_text(key, locale)), "%s (%s) names no BALANCE number" % [key, locale])


func _text(key: StringName, locale: String) -> String:
	for translation: Translation in TranslationServer.find_translations(locale, true):
		var text: String = translation.get_message(key)
		if not text.is_empty():
			return text
	return ""
