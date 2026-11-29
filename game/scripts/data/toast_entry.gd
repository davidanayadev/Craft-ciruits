class_name ToastEntry
extends RefCounted
## One toast of the HUD (spec 019): a translation key, its arguments already
## translated (plan 012 D18), its severity, how many times it arrived
## (R-019-07) and its time on screen.

var key: StringName
var args: Array
var severity: NoticeCatalogData.Severity
## Times it arrived (R-019-07).
var count: int = 1
var duration_s: float
## Counts down only while shown; a waiting toast keeps its full time.
var time_left_s: float


func _init(
	entry_key: StringName,
	entry_args: Array,
	entry_severity: NoticeCatalogData.Severity,
	entry_duration_s: float
) -> void:
	key = entry_key
	args = entry_args
	severity = entry_severity
	duration_s = entry_duration_s
	time_left_s = entry_duration_s


## Same key and same args, compared by value (R-019-07).
func matches(other_key: StringName, other_args: Array) -> bool:
	return key == other_key and args == other_args
