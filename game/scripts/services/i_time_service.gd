class_name ITimeService
extends RefCounted
## Contract of the clock (spec 008, architecture §10.1). The game reads the
## time only through it, so a server clock can replace the device's later and
## tests use a fake one. GDScript has no interfaces: implementations extend
## this class.


## Seconds since the Unix epoch, UTC.
func now_unix() -> int:
	push_error("ITimeService: now_unix() is not implemented.")
	return 0


## Minutes to add to UTC for the device's local time (spec 020, R-020-11): only
## to show a date to the player, never to decide anything.
func utc_offset_minutes() -> int:
	push_error("ITimeService: utc_offset_minutes() is not implemented.")
	return 0
