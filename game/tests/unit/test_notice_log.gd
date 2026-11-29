extends GutTest
## NoticeLog (spec 018): the session's notice list of the game menu. Newest
## first, capped, with an unread count that opening the menu clears.
## Covers R-018-24, R-018-25, R-018-32 (it is a plain object nobody saves) and
## R-019-09 (whether the list is on screen).


func test_r_018_24_newest_first_and_cap() -> void:
	var notices: NoticeLog = NoticeLog.new(3)
	for key: StringName in [&"A", &"B", &"C", &"D"]:
		notices.add(key)
	var keys: Array[StringName] = []
	for entry: NoticeEntry in notices.get_entries():
		keys.append(entry.key)
	assert_eq(keys, [&"D", &"C", &"B"] as Array[StringName], "newest first; the oldest left")


func test_r_018_24_keeps_args() -> void:
	var notices: NoticeLog = NoticeLog.new(5)
	notices.add(&"NOTICE_LEVEL_UP", [4])
	var entry: NoticeEntry = notices.get_entries()[0]
	assert_eq(entry.key, &"NOTICE_LEVEL_UP", "key")
	assert_eq(entry.args, [4], "args")


func test_r_018_24_invalid_max_keeps_one() -> void:
	var notices: NoticeLog = NoticeLog.new(0)
	assert_push_error("max_entries")
	notices.add(&"A")
	notices.add(&"B")
	assert_eq(notices.get_entries().size(), 1, "at least one entry")


func test_r_018_25_unread_count_and_mark_all_read() -> void:
	var notices: NoticeLog = NoticeLog.new(5)
	assert_eq(notices.get_unread_count(), 0, "empty at start (R-018-32)")
	notices.add(&"A")
	notices.add(&"B")
	assert_eq(notices.get_unread_count(), 2, "two unread")
	notices.mark_all_read()
	assert_eq(notices.get_unread_count(), 0, "all read")
	for entry: NoticeEntry in notices.get_entries():
		assert_true(entry.read, "%s is read" % entry.key)


func test_r_018_25_arrivals_while_reading_are_read() -> void:
	var notices: NoticeLog = NoticeLog.new(5)
	notices.set_reading(true)
	notices.add(&"A")
	assert_eq(notices.get_unread_count(), 0, "arrived while reading: already read")
	assert_true(notices.get_entries()[0].read, "entry marked read")
	notices.set_reading(false)
	notices.add(&"B")
	assert_eq(notices.get_unread_count(), 1, "after reading, new ones are unread")


func test_r_018_25_unread_count_drops_with_the_oldest() -> void:
	var notices: NoticeLog = NoticeLog.new(2)
	notices.add(&"A")
	notices.add(&"B")
	notices.add(&"C")
	assert_eq(notices.get_unread_count(), 2, "only the kept entries count")


func test_r_018_25_changed_on_every_change() -> void:
	var notices: NoticeLog = NoticeLog.new(5)
	watch_signals(notices)
	notices.add(&"A")
	notices.mark_all_read()
	assert_signal_emit_count(notices, "changed", 2, "add and mark_all_read")
	notices.mark_all_read()
	assert_signal_emit_count(notices, "changed", 2, "nothing unread: no change")


func test_r_018_32_is_not_persistent() -> void:
	var notices: NoticeLog = NoticeLog.new(5)
	assert_false(notices.has_method(&"to_save_data"), "nobody saves the notice list")


func test_r_019_09_is_reading() -> void:
	var notices: NoticeLog = NoticeLog.new(5)
	assert_false(notices.is_reading(), "not read at start")
	notices.set_reading(true)
	assert_true(notices.is_reading(), "the game menu shows it")
	notices.set_reading(false)
	assert_false(notices.is_reading(), "closed again")
