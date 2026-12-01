class_name LocalTimeService
extends ITimeService
## The device clock, in whole seconds. The player can change it: nothing that
## must resist cheating may trust it (ONLINE.md).


func now_unix() -> int:
	return int(Time.get_unix_time_from_system())


func utc_offset_minutes() -> int:
	var zone: Dictionary = Time.get_time_zone_from_system()
	var bias: int = zone.get("bias", 0)
	return bias
