class_name ToastQueue
extends RefCounted
## Shown toasts and the waiting queue (spec 019, R-019-06, R-019-07). Pure:
## time comes through advance(). Rules in plan 019 D4.

## The shown or the waiting list changed (a toast in, out, merged or cleared).
signal changed

var _max_visible: int = 1
## Top to bottom, arrival order on screen.
var _shown: Array[ToastEntry] = []
## In the order they will be shown.
var _waiting: Array[ToastEntry] = []


## max_visible < 1 → push_error and 1.
func _init(max_visible: int) -> void:
	if max_visible < 1:
		push_error("ToastQueue: max_visible must be >= 1 (got %d); it shows 1." % max_visible)
		return
	_max_visible = max_visible


## Merges with a shown or waiting toast of the same key and args; else shows it
## if there is room; else queues it, a WARNING before every waiting
## non-WARNING. duration_s <= 0 → push_error, ignored.
func push(key: StringName, args: Array, severity: NoticeCatalogData.Severity, duration_s: float) -> void:
	if duration_s <= 0.0:
		push_error("ToastQueue: duration_s must be > 0 (got %f) for '%s'; ignored." % [duration_s, key])
		return
	if not _merge(key, args):
		var entry: ToastEntry = ToastEntry.new(key, args, severity, duration_s)
		if _shown.size() < _max_visible:
			_shown.append(entry)
		else:
			_waiting.insert(_waiting_index(severity), entry)
	changed.emit()


## Takes delta from every shown toast; the expired leave and the first waiting
## ones take their place with their full time. delta < 0 → push_error.
func advance(delta: float) -> void:
	if delta < 0.0:
		push_error("ToastQueue: delta must be >= 0 (got %f); ignored." % delta)
		return
	var still_shown: Array[ToastEntry] = []
	for entry: ToastEntry in _shown:
		entry.time_left_s -= delta
		if entry.time_left_s > 0.0:
			still_shown.append(entry)
	if still_shown.size() == _shown.size():
		return
	_shown = still_shown
	while _shown.size() < _max_visible and not _waiting.is_empty():
		var promoted: ToastEntry = _waiting.pop_front()
		promoted.time_left_s = promoted.duration_s
		_shown.append(promoted)
	changed.emit()


func clear() -> void:
	if is_empty():
		return
	_shown.clear()
	_waiting.clear()
	changed.emit()


## Top to bottom: arrival order on screen.
func get_shown() -> Array[ToastEntry]:
	return _shown.duplicate()


## In the order they will be shown.
func get_waiting() -> Array[ToastEntry]:
	return _waiting.duplicate()


func is_empty() -> bool:
	return _shown.is_empty() and _waiting.is_empty()


## A shown match restarts its time; a waiting one has no time to restart yet.
func _merge(key: StringName, args: Array) -> bool:
	for entry: ToastEntry in _shown:
		if entry.matches(key, args):
			entry.count += 1
			entry.time_left_s = entry.duration_s
			return true
	for entry: ToastEntry in _waiting:
		if entry.matches(key, args):
			entry.count += 1
			return true
	return false


## After the last waiting WARNING for a WARNING; at the end for the rest.
func _waiting_index(severity: NoticeCatalogData.Severity) -> int:
	if severity != NoticeCatalogData.Severity.WARNING:
		return _waiting.size()
	var index: int = 0
	for i: int in _waiting.size():
		if _waiting[i].severity == NoticeCatalogData.Severity.WARNING:
			index = i + 1
	return index
