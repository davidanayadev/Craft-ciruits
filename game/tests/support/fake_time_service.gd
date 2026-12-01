class_name FakeTimeService
extends ITimeService
## Clock the tests set by hand, so none of them waits for real time.

var now: int = 0
var offset_minutes: int = 0


func now_unix() -> int:
	return now


func utc_offset_minutes() -> int:
	return offset_minutes
