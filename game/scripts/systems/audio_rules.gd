class_name AudioRules
extends RefCounted
## Pure audio rules (spec 023): which pool voice plays a one-shot and how long a
## zombie waits before its next groan. Everything comes by parameter (P3, P13).

const NO_VOICE := -1


## The first voice that is not busy; with every voice busy, the one that started
## first (smallest stamp, ties to the lowest index) is reused (R-023-06). An empty
## pool → NO_VOICE. busy and started_at must have the same size.
static func pick_voice(busy: Array[bool], started_at: Array[int]) -> int:
	if busy.size() != started_at.size():
		push_error(
			"AudioRules.pick_voice(): busy (%d) and started_at (%d) differ in size." % [busy.size(), started_at.size()]
		)
		return NO_VOICE
	var oldest: int = NO_VOICE
	for index: int in busy.size():
		if not busy[index]:
			return index
		if oldest == NO_VOICE or started_at[index] < started_at[oldest]:
			oldest = index
	return oldest


## Seconds until the next groan, drawn from the caller's seeded RNG, never the
## global one (R-023-28, P9). min_s > max_s → push_error and min_s.
static func next_groan_interval_s(rng: RandomNumberGenerator, min_s: float, max_s: float) -> float:
	if min_s > max_s:
		push_error("AudioRules.next_groan_interval_s(): min_s %f is above max_s %f." % [min_s, max_s])
		return min_s
	return rng.randf_range(min_s, max_s)
