class_name WorldListRules
extends RefCounted
## Pure rules of the world list (spec 020 §3.2): order, the World "Continue"
## starts, the number of a new World, the maximum and the date shown.

const _SECONDS_PER_MINUTE := 60
const _SECONDS_PER_HOUR := 3600
const _SECONDS_PER_DAY := 86400


## Newest saved_at first; ties by world_id, so the order is stable (R-020-11).
## Returns a new array; the given one keeps its order.
static func sort_newest_first(worlds: Array[WorldSummary]) -> Array[WorldSummary]:
	var sorted: Array[WorldSummary] = worlds.duplicate()
	sorted.sort_custom(_is_newer)
	return sorted


## The playable World with the latest saved_at; null when none (R-020-02).
static func latest_playable(worlds: Array[WorldSummary]) -> WorldSummary:
	for world: WorldSummary in sort_newest_first(worlds):
		if world.playable:
			return world
	return null


## 1 + the largest number left; 1 when none (spec question 15).
static func next_number(worlds: Array[WorldSummary]) -> int:
	var largest: int = 0
	for world: WorldSummary in worlds:
		largest = maxi(largest, world.number)
	return largest + 1


## demo_max_worlds without the entitlement, full_game_max_worlds with it (R-020-13).
static func max_worlds(has_full_game: bool, limits: WorldLimitData) -> int:
	return limits.full_game_max_worlds if has_full_game else limits.demo_max_worlds


## count < max, or max is NO_LIMIT (R-020-15, R-020-16).
static func can_create(count: int, max_worlds: int) -> bool:
	return max_worlds == WorldLimitData.NO_LIMIT or count < max_worlds


## "YYYY-MM-DD HH:MM" in local time (R-020-11); the offset from UTC in minutes
## comes from ITimeService.utc_offset_minutes(). The same format in every
## language. Plain arithmetic: only LocalTimeService may touch Time (R-012-19).
static func format_saved_at(saved_at_unix: int, bias_minutes: int) -> String:
	var local_unix: int = saved_at_unix + bias_minutes * _SECONDS_PER_MINUTE
	var seconds_of_day: int = posmod(local_unix, _SECONDS_PER_DAY)
	@warning_ignore("integer_division")
	var date: Vector3i = _civil_from_days((local_unix - seconds_of_day) / _SECONDS_PER_DAY)
	@warning_ignore("integer_division")
	var hour: int = seconds_of_day / _SECONDS_PER_HOUR
	@warning_ignore("integer_division")
	var minute: int = (seconds_of_day % _SECONDS_PER_HOUR) / _SECONDS_PER_MINUTE
	return "%04d-%02d-%02d %02d:%02d" % [date.x, date.y, date.z, hour, minute]


## (year, month, day) of a count of days since 1970-01-01 in the proleptic
## Gregorian calendar (H. Hinnant's civil_from_days). Integer division on purpose.
@warning_ignore("integer_division")
static func _civil_from_days(days: int) -> Vector3i:
	var shifted: int = days + 719468
	var era: int = (shifted if shifted >= 0 else shifted - 146096) / 146097
	var day_of_era: int = shifted - era * 146097
	var year_of_era: int = (day_of_era - day_of_era / 1460 + day_of_era / 36524 - day_of_era / 146096) / 365
	var day_of_year: int = day_of_era - (365 * year_of_era + year_of_era / 4 - year_of_era / 100)
	var month_index: int = (5 * day_of_year + 2) / 153
	var day: int = day_of_year - (153 * month_index + 2) / 5 + 1
	var month: int = month_index + 3 if month_index < 10 else month_index - 9
	var year: int = year_of_era + era * 400 + (1 if month <= 2 else 0)
	return Vector3i(year, month, day)


static func _is_newer(a: WorldSummary, b: WorldSummary) -> bool:
	if a.saved_at_unix != b.saved_at_unix:
		return a.saved_at_unix > b.saved_at_unix
	return a.world_id < b.world_id
