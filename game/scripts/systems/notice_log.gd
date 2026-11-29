class_name NoticeLog
extends RefCounted
## The notices of the session for the game menu (spec 018): newest first, at
## most max_entries, with an unread count (R-018-24, R-018-25). It lives in
## memory only: nobody saves it and every start begins empty (R-018-32).

## The list or its read marks changed.
signal changed

var _max_entries: int = 1
## Oldest first; get_entries() reverses it.
var _entries: Array[NoticeEntry] = []
var _reading: bool = false


## max_entries < 1 → push_error and 1.
func _init(max_entries: int) -> void:
	if max_entries < 1:
		push_error("NoticeLog: max_entries must be >= 1 (got %d); it keeps 1." % max_entries)
		_max_entries = 1
		return
	_max_entries = max_entries


## Adds a notice; with the list full the oldest leaves. While the list is being
## read it arrives already read.
func add(key: StringName, args: Array = []) -> void:
	_entries.append(NoticeEntry.new(key, args, _reading))
	while _entries.size() > _max_entries:
		_entries.pop_front()
	changed.emit()


func mark_all_read() -> void:
	if get_unread_count() == 0:
		return
	for entry: NoticeEntry in _entries:
		entry.read = true
	changed.emit()


## True while the game menu shows the list (R-018-25).
func set_reading(reading: bool) -> void:
	_reading = reading


## True while the game menu shows the list (R-018-25); the HUD then shows no
## toast for a fact (R-019-09).
func is_reading() -> bool:
	return _reading


## Newest first.
func get_entries() -> Array[NoticeEntry]:
	var entries: Array[NoticeEntry] = _entries.duplicate()
	entries.reverse()
	return entries


func get_unread_count() -> int:
	var count: int = 0
	for entry: NoticeEntry in _entries:
		if not entry.read:
			count += 1
	return count
