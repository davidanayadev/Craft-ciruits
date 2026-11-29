extends GutTest
## ToastQueue (spec 019): the toasts of the HUD. At most max_visible shown, the
## rest waiting (warnings ahead of the rest), equal notices merged with a
## count. Pure: time comes through advance(). Covers R-019-06 and R-019-07.

const SHORT_S: float = 1.5
const LONG_S: float = 4.0


func _keys(entries: Array[ToastEntry]) -> Array[StringName]:
	var keys: Array[StringName] = []
	for entry: ToastEntry in entries:
		keys.append(entry.key)
	return keys


func _fill(queue: ToastQueue, keys: Array[StringName], severity: NoticeCatalogData.Severity) -> void:
	for key: StringName in keys:
		queue.push(key, [], severity, LONG_S)


func test_r_019_06_at_most_max_visible() -> void:
	var queue: ToastQueue = ToastQueue.new(2)
	_fill(queue, [&"A", &"B", &"C", &"D"], NoticeCatalogData.Severity.INFO)
	assert_eq(queue.get_shown().size(), 2, "only two shown")
	assert_eq(_keys(queue.get_shown()), [&"A", &"B"] as Array[StringName], "first two arrivals shown")
	assert_eq(queue.get_waiting().size(), 2, "the rest waits")


func test_r_019_06_waiting_in_arrival_order() -> void:
	var queue: ToastQueue = ToastQueue.new(1)
	_fill(queue, [&"A", &"B", &"C", &"D"], NoticeCatalogData.Severity.INFO)
	assert_eq(_keys(queue.get_waiting()), [&"B", &"C", &"D"] as Array[StringName], "arrival order")
	queue.advance(LONG_S)
	assert_eq(_keys(queue.get_shown()), [&"B"] as Array[StringName], "B is promoted first")
	assert_eq(_keys(queue.get_waiting()), [&"C", &"D"] as Array[StringName], "the rest keeps its order")


func test_r_019_06_warning_goes_ahead_of_non_warnings() -> void:
	var queue: ToastQueue = ToastQueue.new(1)
	queue.push(&"SHOWN", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.push(&"INFO1", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.push(&"INFO2", [], NoticeCatalogData.Severity.SUCCESS, LONG_S)
	queue.push(&"WARN", [], NoticeCatalogData.Severity.WARNING, LONG_S)
	assert_eq(_keys(queue.get_shown()), [&"SHOWN"] as Array[StringName], "a warning never evicts a shown toast")
	assert_eq(
		_keys(queue.get_waiting()),
		[&"WARN", &"INFO1", &"INFO2"] as Array[StringName],
		"the warning is ahead of every non-warning"
	)


func test_r_019_06_warnings_keep_their_order() -> void:
	var queue: ToastQueue = ToastQueue.new(1)
	queue.push(&"SHOWN", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.push(&"INFO1", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.push(&"WARN1", [], NoticeCatalogData.Severity.WARNING, LONG_S)
	queue.push(&"INFO2", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.push(&"WARN2", [], NoticeCatalogData.Severity.WARNING, LONG_S)
	assert_eq(
		_keys(queue.get_waiting()),
		[&"WARN1", &"WARN2", &"INFO1", &"INFO2"] as Array[StringName],
		"warnings in arrival order, then the rest in arrival order"
	)


func test_r_019_06_promoted_gets_full_duration() -> void:
	var queue: ToastQueue = ToastQueue.new(1)
	queue.push(&"A", [], NoticeCatalogData.Severity.INFO, SHORT_S)
	queue.push(&"B", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.advance(SHORT_S)
	var shown: Array[ToastEntry] = queue.get_shown()
	assert_eq(_keys(shown), [&"B"] as Array[StringName], "B took the place of A")
	assert_almost_eq(shown[0].time_left_s, LONG_S, 0.0001, "full duration on promotion")
	queue.advance(1.0)
	assert_almost_eq(queue.get_shown()[0].time_left_s, LONG_S - 1.0, 0.0001, "then it counts down")


func test_r_019_06_expiry_order_with_several_shown() -> void:
	var queue: ToastQueue = ToastQueue.new(3)
	queue.push(&"LONG", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.push(&"SHORT", [], NoticeCatalogData.Severity.INFO, SHORT_S)
	queue.push(&"MID", [], NoticeCatalogData.Severity.INFO, 3.0)
	queue.advance(SHORT_S)
	assert_eq(_keys(queue.get_shown()), [&"LONG", &"MID"] as Array[StringName], "the shortest left, order kept")
	queue.advance(1.5)
	assert_eq(_keys(queue.get_shown()), [&"LONG"] as Array[StringName], "MID left next")
	queue.advance(1.0)
	assert_true(queue.is_empty(), "LONG left last")


func test_r_019_06_freed_place_goes_to_the_bottom() -> void:
	var queue: ToastQueue = ToastQueue.new(2)
	queue.push(&"A", [], NoticeCatalogData.Severity.INFO, SHORT_S)
	queue.push(&"B", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.push(&"C", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.advance(SHORT_S)
	assert_eq(_keys(queue.get_shown()), [&"B", &"C"] as Array[StringName], "promoted one is appended at the bottom")
	assert_eq(queue.get_waiting().size(), 0, "nothing left waiting")


func test_r_019_07_same_key_and_args_merge_and_restart() -> void:
	var queue: ToastQueue = ToastQueue.new(2)
	queue.push(&"K", [3], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.advance(3.0)
	queue.push(&"K", [3], NoticeCatalogData.Severity.INFO, LONG_S)
	var shown: Array[ToastEntry] = queue.get_shown()
	assert_eq(shown.size(), 1, "merged, not a second toast")
	assert_eq(shown[0].count, 2, "count goes up")
	assert_almost_eq(shown[0].time_left_s, LONG_S, 0.0001, "time restarts")


func test_r_019_07_different_args_do_not_merge() -> void:
	var queue: ToastQueue = ToastQueue.new(3)
	queue.push(&"K", [1], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.push(&"K", [2], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.push(&"OTHER", [1], NoticeCatalogData.Severity.INFO, LONG_S)
	var shown: Array[ToastEntry] = queue.get_shown()
	assert_eq(shown.size(), 3, "three separate toasts")
	for entry: ToastEntry in shown:
		assert_eq(entry.count, 1, "each counts once")


func test_r_019_07_merges_with_waiting() -> void:
	var queue: ToastQueue = ToastQueue.new(1)
	queue.push(&"SHOWN", [], NoticeCatalogData.Severity.INFO, SHORT_S)
	queue.push(&"W", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.push(&"W", [], NoticeCatalogData.Severity.INFO, LONG_S)
	assert_eq(queue.get_waiting().size(), 1, "merged into the waiting one")
	assert_eq(queue.get_waiting()[0].count, 2, "counts while waiting")
	queue.advance(SHORT_S)
	var shown: Array[ToastEntry] = queue.get_shown()
	assert_eq(_keys(shown), [&"W"] as Array[StringName], "promoted")
	assert_eq(shown[0].count, 2, "keeps its count")
	assert_almost_eq(shown[0].time_left_s, LONG_S, 0.0001, "full duration")


func test_r_019_07_merge_with_shown_leaves_waiting_untouched() -> void:
	var queue: ToastQueue = ToastQueue.new(1)
	queue.push(&"A", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.push(&"B", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.push(&"A", [], NoticeCatalogData.Severity.INFO, LONG_S)
	assert_eq(queue.get_shown()[0].count, 2, "A merged")
	assert_eq(_keys(queue.get_waiting()), [&"B"] as Array[StringName], "B still waits")
	assert_eq(queue.get_waiting()[0].count, 1, "B counted once")


func test_r_019_06_invalid_max_visible_keeps_one() -> void:
	var queue: ToastQueue = ToastQueue.new(0)
	assert_push_error("max_visible")
	_fill(queue, [&"A", &"B"], NoticeCatalogData.Severity.INFO)
	assert_eq(queue.get_shown().size(), 1, "at least one shown")
	assert_eq(queue.get_waiting().size(), 1, "the other waits")


func test_r_019_06_invalid_duration_is_ignored() -> void:
	var queue: ToastQueue = ToastQueue.new(2)
	queue.push(&"A", [], NoticeCatalogData.Severity.INFO, 0.0)
	assert_push_error("duration_s")
	queue.push(&"B", [], NoticeCatalogData.Severity.INFO, -1.0)
	assert_push_error("duration_s")
	assert_true(queue.is_empty(), "nothing was added")


func test_r_019_06_negative_delta_is_ignored() -> void:
	var queue: ToastQueue = ToastQueue.new(1)
	queue.push(&"A", [], NoticeCatalogData.Severity.INFO, LONG_S)
	queue.advance(-1.0)
	assert_push_error("delta")
	assert_almost_eq(queue.get_shown()[0].time_left_s, LONG_S, 0.0001, "time did not change")


func test_r_019_06_clear_empties_and_is_empty() -> void:
	var queue: ToastQueue = ToastQueue.new(1)
	assert_true(queue.is_empty(), "empty at start")
	_fill(queue, [&"A", &"B"], NoticeCatalogData.Severity.INFO)
	assert_false(queue.is_empty(), "not empty with toasts")
	queue.clear()
	assert_true(queue.is_empty(), "empty after clear")
	assert_eq(queue.get_shown().size(), 0, "no shown")
	assert_eq(queue.get_waiting().size(), 0, "no waiting")


func test_r_019_06_changed_on_push() -> void:
	var queue: ToastQueue = ToastQueue.new(1)
	watch_signals(queue)
	queue.push(&"A", [], NoticeCatalogData.Severity.INFO, LONG_S)
	assert_signal_emitted(queue, "changed", "a shown toast came in")
	queue.push(&"B", [], NoticeCatalogData.Severity.INFO, LONG_S)
	assert_signal_emit_count(queue, "changed", 2, "a waiting toast came in")
	queue.push(&"B", [], NoticeCatalogData.Severity.INFO, LONG_S)
	assert_signal_emit_count(queue, "changed", 3, "a merge changes the count")


func test_r_019_06_changed_on_expiry() -> void:
	var queue: ToastQueue = ToastQueue.new(1)
	queue.push(&"A", [], NoticeCatalogData.Severity.INFO, SHORT_S)
	watch_signals(queue)
	queue.advance(SHORT_S)
	assert_signal_emitted(queue, "changed", "a toast left")


func test_r_019_06_changed_on_clear() -> void:
	var queue: ToastQueue = ToastQueue.new(1)
	queue.push(&"A", [], NoticeCatalogData.Severity.INFO, SHORT_S)
	watch_signals(queue)
	queue.clear()
	assert_signal_emitted(queue, "changed", "the lists were emptied")
