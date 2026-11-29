extends GutTest
## ToastStack (spec 019): the toasts of the HUD, painted from its ToastQueue
## into views made once, timed only while it has toasts, and never taking a
## touch. Covers R-019-04, R-019-06 and R-019-08.

const STACK_SCENE := preload("res://scenes/ui/toast_stack.tscn")
const TOASTS_PATH := "res://resources/ui/toasts.tres"
const Severity := NoticeCatalogData.Severity

var _stack: ToastStack
var _config: ToastConfigData


func before_each() -> void:
	_stack = STACK_SCENE.instantiate() as ToastStack
	_config = load(TOASTS_PATH) as ToastConfigData
	_stack.config = _config
	add_child_autofree(_stack)


func _views() -> Array[ToastView]:
	var views: Array[ToastView] = []
	for child: Node in _stack.get_children():
		if child is ToastView:
			views.append(child as ToastView)
	return views


func _visible_texts() -> Array[String]:
	var texts: Array[String] = []
	for view: ToastView in _views():
		if view.visible:
			texts.append((view.get_node("%Text") as Label).text)
	return texts


func _duration(severity: NoticeCatalogData.Severity) -> float:
	return _config.get_style(severity).duration_s


func test_r_019_06_views_follow_config() -> void:
	assert_eq(_views().size(), _config.max_visible, "one view per visible toast, made once")
	for view: ToastView in _views():
		assert_false(view.visible, "hidden while there is nothing to show")
	assert_eq(_stack.custom_minimum_size.x, _config.width, "width from config")
	assert_eq(_stack.get_theme_constant(&"separation"), _config.separation, "separation from config")
	var text: Label = _views()[0].get_node("%Text") as Label
	assert_eq(text.get_theme_font_size(&"font_size"), _config.font_size, "font size from config")


func test_r_019_06_paints_shown_toasts_top_to_bottom() -> void:
	for key: StringName in [&"MSG_GAME_SAVED", &"MSG_INVENTORY_FULL", &"ERR_BATTERY_FULL", &"ERR_SAVE_FAILED"]:
		_stack.show_toast(key, [], Severity.FEEDBACK)
	var expected: Array[String] = []
	for key: StringName in [&"MSG_GAME_SAVED", &"MSG_INVENTORY_FULL", &"ERR_BATTERY_FULL"]:
		expected.append(tr(key))
	assert_eq(_visible_texts(), expected, "the first max_visible, in arrival order; the fourth waits")
	assert_eq(_stack.get_shown().size(), _config.max_visible, "shown entries")
	_stack.advance(_duration(Severity.FEEDBACK))
	assert_eq(_visible_texts(), [tr(&"ERR_SAVE_FAILED")] as Array[String], "the waiting one took a view")


func test_r_019_04_lasts_its_severity_duration() -> void:
	for severity: int in [Severity.FEEDBACK, Severity.SUCCESS, Severity.WARNING]:
		_stack.show_toast(&"MSG_GAME_SAVED", [], severity)
		_stack.advance(_duration(severity) - 0.05)
		assert_eq(_visible_texts().size(), 1, "%d: still shown just before its time" % severity)
		_stack.advance(0.1)
		assert_eq(_visible_texts().size(), 0, "%d: gone after its time" % severity)


func test_r_019_04_processes_only_with_toasts() -> void:
	assert_false(_stack.is_processing(), "idle at start")
	_stack.show_toast(&"MSG_GAME_SAVED", [], Severity.FEEDBACK)
	assert_true(_stack.is_processing(), "a toast: it counts time")
	_stack.advance(_duration(Severity.FEEDBACK))
	assert_false(_stack.is_processing(), "the last one left: idle again")
	_stack.show_toast(&"MSG_GAME_SAVED", [], Severity.FEEDBACK)
	_stack.clear()
	assert_false(_stack.is_processing(), "cleared: idle")
	assert_eq(_visible_texts().size(), 0, "cleared: nothing shown")


## The frame hook is wired to advance; no real clock (P13).
func test_r_019_04_process_advances_the_time() -> void:
	_stack.show_toast(&"MSG_GAME_SAVED", [], Severity.FEEDBACK)
	_stack._process(_duration(Severity.FEEDBACK))
	assert_eq(_visible_texts().size(), 0, "_process expired it")


func test_r_019_04_info_has_no_style_and_shows_nothing() -> void:
	_stack.show_toast(&"NOTICE_ENGRAM_LEARNED", ["X"], Severity.INFO)
	assert_push_error("no style")
	assert_eq(_visible_texts().size(), 0, "nothing shown")
	assert_false(_stack.is_processing(), "still idle")


func test_r_019_08_ignores_input_everywhere() -> void:
	_stack.show_toast(&"MSG_GAME_SAVED", [], Severity.WARNING)
	var pending: Array[Node] = [_stack]
	var controls: int = 0
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		pending.append_array(node.get_children())
		if node is Control:
			controls += 1
			assert_eq((node as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores input" % node.name)
	assert_gt(controls, _config.max_visible, "the stack, its views and their children were checked")
