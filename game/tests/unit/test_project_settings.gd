extends GutTest
## Guards the project settings fixed by spec 001 (R-001-14) and the autoloads
## of spec 004: changing one of them from the editor must turn the suite red.
## Spec 007 adds the EventBus autoload, loaded first, and the hurtbox layer.

const RENDERER_COMPATIBILITY: String = "gl_compatibility"
## Values of the "Ignore,Warn,Error" hint of every debug/gdscript/warnings/* setting.
const WARNING_LEVEL_ERROR: int = 2
## Values of the "Exclude,Include" hint of debug/gdscript/warnings/directory_rules.
const DIRECTORY_RULE_EXCLUDE: int = 0
const DIRECTORY_RULE_INCLUDE: int = 1
const ADDONS_DIR: String = "res://addons"
const SUPPORTED_LOCALES: PackedStringArray = ["en", "es"]
const UNSUPPORTED_LOCALE: String = "fr"
const SAMPLE_KEY: StringName = &"APP_TITLE"
const TYPING_WARNINGS: PackedStringArray = [
	"untyped_declaration",
	"unsafe_property_access",
	"unsafe_method_access",
	"unsafe_call_argument",
]


func test_r_001_01_project_name() -> void:
	assert_eq(_get_string("application/config/name"), "CyberScrap")


func test_r_001_01_main_scene_exists() -> void:
	# Without a main scene neither the desktop run nor the exported APK starts.
	var main_scene: String = _get_string("application/run/main_scene")
	assert_ne(main_scene, "", "a main scene is set")
	assert_true(ResourceLoader.exists(main_scene), "the main scene exists")


func test_r_001_02_compatibility_renderer() -> void:
	assert_eq(
		_get_string("rendering/renderer/rendering_method"),
		RENDERER_COMPATIBILITY,
		"desktop renderer",
	)
	assert_eq(
		_get_string("rendering/renderer/rendering_method.mobile"),
		RENDERER_COMPATIBILITY,
		"mobile override",
	)


func test_r_001_03_landscape_1920x1080_expand() -> void:
	# Landscape since 2026-11-14 (decision after the first F0 device test).
	assert_eq(_get_int("display/window/size/viewport_width"), 1920)
	assert_eq(_get_int("display/window/size/viewport_height"), 1080)
	assert_eq(
		_get_int("display/window/handheld/orientation"), DisplayServer.SCREEN_SENSOR_LANDSCAPE
	)
	assert_eq(_get_string("display/window/stretch/mode"), "canvas_items")
	assert_eq(_get_string("display/window/stretch/aspect"), "expand")


func test_r_001_06_typing_warnings_are_errors() -> void:
	for warning: String in TYPING_WARNINGS:
		assert_eq(
			_get_int("debug/gdscript/warnings/" + warning),
			WARNING_LEVEL_ERROR,
			warning,
		)


func test_r_001_06_only_addons_are_excluded_from_warnings() -> void:
	# An exclusion outside addons/ would silently switch the typing errors off for
	# game code. Not an exact match: GUT adds its own rules under addons/ at runtime.
	var rules: Dictionary = ProjectSettings.get_setting("debug/gdscript/warnings/directory_rules")
	assert_eq(_get_rule(rules, ADDONS_DIR), DIRECTORY_RULE_EXCLUDE, "addons/ must stay excluded")
	for path: String in rules:
		if _get_rule(rules, path) == DIRECTORY_RULE_EXCLUDE:
			assert_true(path == ADDONS_DIR or path.begins_with(ADDONS_DIR + "/"), path)


func test_r_001_07_translations_es_en() -> void:
	for locale: String in SUPPORTED_LOCALES:
		# Exact match, and read from the translation itself: tr() would hide a
		# missing language behind the fallback.
		var translations: Array[Translation] = TranslationServer.find_translations(locale, true)
		assert_eq(translations.size(), 1, "translation files loaded for '%s'" % locale)
		if translations.size() == 1:
			var text: String = translations[0].get_message(SAMPLE_KEY)
			assert_ne(text, "", "'%s' has a text for %s" % [locale, SAMPLE_KEY])


func test_r_001_07_unsupported_locale_falls_back_to_english() -> void:
	assert_eq(_get_string("internationalization/locale/fallback"), "en")
	var original_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale(UNSUPPORTED_LOCALE)
	var text: String = tr(SAMPLE_KEY)
	TranslationServer.set_locale(original_locale)
	assert_ne(text, String(SAMPLE_KEY), "tr() returns a text, not the key")


func test_r_004_08_19_autoloads_registered() -> void:
	# "*" marks the autoload as enabled (a singleton node under /root).
	assert_eq(_get_string("autoload/GameManager"), "*res://scripts/autoload/game_manager.gd")
	assert_eq(_get_string("autoload/DataRegistry"), "*res://scripts/autoload/data_registry.gd")


## Spec 010: SaveManager reads the World into GameManager, so it loads after it.
func test_r_010_02_save_manager_autoload_after_game_manager() -> void:
	assert_eq(_get_string("autoload/SaveManager"), "*res://scripts/autoload/save_manager.gd")
	var root: Window = get_tree().root
	var game_manager: Node = root.get_node_or_null("GameManager")
	var save_manager: Node = root.get_node_or_null("SaveManager")
	assert_not_null(save_manager, "SaveManager is a node under /root")
	if game_manager == null or save_manager == null:
		return
	assert_gt(save_manager.get_index(), game_manager.get_index(), "after GameManager")


## Spec 023: AudioManager only plays what it is asked to; it loads after SaveManager.
func test_r_023_01_audio_manager_autoload() -> void:
	assert_eq(_get_string("autoload/AudioManager"), "*res://scripts/autoload/audio_manager.gd")
	var root: Window = get_tree().root
	var save_manager: Node = root.get_node_or_null("SaveManager")
	var audio_manager: Node = root.get_node_or_null("AudioManager")
	assert_not_null(audio_manager, "AudioManager is a node under /root")
	if save_manager == null or audio_manager == null:
		return
	assert_gt(audio_manager.get_index(), save_manager.get_index(), "after SaveManager")


func test_r_004_12_interaction_physics_layer_named() -> void:
	# The name is what the editor shows; the number lives in the component.
	var setting: String = "layer_names/3d_physics/layer_%d" % InteractableComponent.PHYSICS_LAYER
	assert_eq(_get_string(setting), "interaction")


func test_r_007_17_event_bus_autoload_first() -> void:
	assert_eq(_get_string("autoload/EventBus"), "*res://scripts/autoload/event_bus.gd")
	# Loaded first, so every other autoload can connect to it in its _ready.
	var bus: Node = get_tree().root.get_node_or_null("EventBus")
	assert_not_null(bus, "EventBus is a node under /root")
	if bus != null:
		assert_eq(bus.get_index(), 0, "and the first autoload")


func test_r_007_12_hurtbox_physics_layer_named() -> void:
	# The name is what the editor shows; the number lives in the component.
	var setting: String = "layer_names/3d_physics/layer_%d" % HurtboxComponent.PHYSICS_LAYER
	assert_eq(_get_string(setting), "hurtbox")


func test_r_005_33_back_does_not_quit() -> void:
	# With a screen open, back closes it (R-005-28); without one it must not
	# close the game, so the engine's own "quit on back" stays off.
	var quit_on_go_back: bool = ProjectSettings.get_setting("application/config/quit_on_go_back")
	assert_false(quit_on_go_back, "the Android back action does not quit the game")


func test_r_010_64_setting_off_by_default() -> void:
	# Plain JSON saves are a debug-only opt-in (spec 010, R-010-64).
	var setting: String = "cyberscrap/save/plain_json_in_debug"
	assert_true(ProjectSettings.has_setting(setting), "the setting exists")
	var plain_json: bool = ProjectSettings.get_setting(setting, true)
	assert_false(plain_json, "off by default")


func _get_rule(rules: Dictionary, path: String) -> int:
	var decision: int = rules.get(path, DIRECTORY_RULE_INCLUDE)
	return decision


# get_setting() returns a Variant, and unsafe_call_argument (an error in this
# project) rejects passing one straight to GUT's asserts.
func _get_string(setting: String) -> String:
	var value: String = ProjectSettings.get_setting(setting)
	return value


func _get_int(setting: String) -> int:
	var value: int = ProjectSettings.get_setting(setting)
	return value


## Spec 020 (R-020-38, plan D13): the bus layout loads by itself with Master,
## Music and SFX, and Music and SFX send to Master.
func test_r_020_38_bus_layout() -> void:
	var layout_path: String = ProjectSettings.get_setting("audio/buses/default_bus_layout", "")
	assert_eq(layout_path, "res://default_bus_layout.tres", "the default layout path")
	assert_true(ResourceLoader.exists(layout_path), "the layout file exists")
	assert_eq(AudioServer.bus_count, 3, "three buses")
	for bus: StringName in [DeviceSettings.BUS_MASTER, DeviceSettings.BUS_MUSIC, DeviceSettings.BUS_SFX]:
		assert_ne(AudioServer.get_bus_index(bus), -1, "%s exists" % bus)
	for bus: StringName in [DeviceSettings.BUS_MUSIC, DeviceSettings.BUS_SFX]:
		var index: int = AudioServer.get_bus_index(bus)
		assert_eq(AudioServer.get_bus_send(index), DeviceSettings.BUS_MASTER, "%s sends to Master" % bus)


## Spec 020 (R-020-01, plan D1): the game opens on the main menu.
func test_r_020_01_main_scene_is_main_menu() -> void:
	assert_eq(_get_string("application/run/main_scene"), "res://scenes/menu/main_menu.tscn", "the main menu first")
